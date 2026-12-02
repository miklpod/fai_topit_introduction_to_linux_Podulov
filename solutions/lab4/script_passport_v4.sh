#!/bin/bash

cleanup() {
    find PASSPORT -type f -name  "*.tmp" -delete
}

die() {
    echo "ОШИБКА: $1" >&2
    cleanup
    exit 1
}

usage() {
    echo "Использование: $0 [-o ФАЙЛ] [-h]
  -o ФАЙЛ  файл отчёта (по умолчанию PASSPORT/inventory.txt)
  -h       эта справка
Нужны права root или пользователь из группы sudo с рабочим sudo."
}

check_privileges() {
    if [ "$EUID" -ne 0 ]; then
    die "Скрипт должен быть запущен от имени root"
    fi
}

check_tool() {
    if ! PATH="$PATH:/usr/sbin:/sbin" command -v $1 > /dev/null; then
    die "Программа $1 не установлена."
    fi
}


log_run() {
    cur_date=$(date)
    echo "Скрипт был запущен: "$cur_date >> PASSPORT/log/report_v4.log
}

REPORT="PASSPORT/inventory.txt"

while getopts "ho:" opt; do
    case $opt in
        o) REPORT="$OPTARG" ;;
        h) usage; exit 0 ;;
        *) die "Неверный флаг" ;;
    esac
done

write_section() {
    {
        echo "=== $1 ==="
        cat "$2"
        echo
    } >> "$REPORT"
}

check_privileges
trap 'die "Скрипт прерван пользователем!"' SIGINT
mkdir -p PASSPORT/tmp PASSPORT/log
echo $(date) >> PASSPORT/tmp/host.tmp

echo $(hostname) >> PASSPORT/tmp/host.tmp
echo $(whoami) >> PASSPORT/tmp/user.tmp
echo $(who) >> PASSPORT/tmp/user.tmp
echo $(pwd) >> PASSPORT/tmp/geo.tmp
echo $(ls) >> PASSPORT/tmp/geo.tmp

# Лабораторная 2
uname -srm >> PASSPORT/tmp/core_info.tmp

grep -E '^(NAME|VERSION)=' /etc/os-release >> PASSPORT/tmp/os.tmp

check_tool lscpu
lscpu | grep "Model name" >> PASSPORT/tmp/cpu.tmp
grep "cpu MHz" /proc/cpuinfo >> PASSPORT/tmp/cpu.tmp

nproc >> PASSPORT/tmp/logic_cores.tmp

lscpu | grep "cache" >> PASSPORT/tmp/cache.tmp

grep MemTotal /proc/meminfo >> PASSPORT/tmp/ram.tmp
check_tool dmidecode
sudo dmidecode -t baseboard | grep 'Product Name' >> PASSPORT/tmp/motherboard.tmp

{
sudo dmidecode -s bios-version
sudo dmidecode -s bios-release-date
} >> PASSPORT/tmp/bios.tmp
check_tool lspci
lspci >> PASSPORT/tmp/pci.tmp

#Лабораторная 3

{
    users_data=$(getent passwd | awk -F: '$3 == 0 || $3 >= 1000 {print $1":"$3}')
    while IFS=: read -r user uid; do
    echo "$user (UID: $uid)"
    id -nG $user
    chage -l $user | grep "Last password change"
    lastlog2 | grep $uid
    done <<< "$users_data"
} >> PASSPORT/tmp/users.tmp


{
/usr/sbin/sshd -T | grep -iE '^(PermitRootLogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication)'
} >> PASSPORT/tmp/sshd.tmp


ps -eo pid,ppid,user,%mem,cmd --sort=-%mem | head -n 6 >> PASSPORT/tmp/top_processes.tmp

{
    if [ -z $(awk -F: '($2 == "" ) {print $1}' /etc/shadow) ]; then
        echo "Пользователей с пустым паролем нет"
    else
        echo $(awk -F: '($2 == "" ) {print $1}' /etc/shadow)
    fi

    if [ -z $(awk -F: '($3 == 0 && $1 != "root") {print $1}' /etc/passwd) ]; then
        echo "Других пользователей кроме root с UID 0 не найдено"
    else
        echo $(awk -F: '($3 == 0 && $1 != "root") {print $1}' /etc/passwd)
    fi
} >> PASSPORT/tmp/susp_logs.tmp

find  /usr/bin /usr/sbin -perm -4000 -type f >> PASSPORT/tmp/suid.tmp


# Лабораторная 4
{
disks_data=$(LC_ALL=C lsblk -dn -e7 -o NAME,TYPE | awk '$2 == "disk" {print $1}')
while read -r name type; do
    [[ -z "$name" ]] && continue
    dev="/dev/$name"
    size=$(LC_ALL=C lsblk -dn -o SIZE "$dev" 2>/dev/null)
    ss=$(blockdev --getss "$dev" 2>/dev/null)
    sz=$(blockdev --getsz "$dev" 2>/dev/null)
    model=$(LC_ALL=C lsblk -dn -o MODEL "$dev" 2>/dev/null)
    echo "$dev | Объём: ${size:-—} | Размер сектора: ${ss:-—} Б | Секторов: ${sz:-—} | Модель: ${model:-—}"
done <<< "$disks_data"
} >> PASSPORT/tmp/disks.tmp

{
partitions_data=$(LC_ALL=C lsblk -ln -e7 -o NAME,TYPE | awk '$2 == "part" {print $1}')
while read -r name type; do
    [[ -z "$name" ]] && continue
    dev="/dev/$name"
    parent=$(LC_ALL=C lsblk -dn -o PKNAME "$dev" 2>/dev/null)
    size=$(LC_ALL=C lsblk -dn -o SIZE "$dev" 2>/dev/null)
    pttype=$(LC_ALL=C lsblk -dn -o PTTYPE "$dev" 2>/dev/null)
    partuuid=$(LC_ALL=C blkid -s PARTUUID -o value "$dev" 2>/dev/null)
    echo "$dev | Родительский диск: /dev/${parent:-—} | Объём: ${size:-—} | Тип таблицы разделов: ${pttype:-—} | PARTUUID: ${partuuid:-—}"
done <<< "$partitions_data"
} >> PASSPORT/tmp/partitions.tmp

{
file_systems_data=$(LC_ALL=C lsblk -lnp -e7 -o NAME,FSTYPE | awk '$2 != "" {print $1}')
while read -r dev; do
    [[ -z "$dev" ]] && continue
    fstype=$(LC_ALL=C blkid -s TYPE -o value "$dev" 2>/dev/null)
    size=$(LC_ALL=C lsblk -dn -o SIZE "$dev" 2>/dev/null)
    uuid=$(LC_ALL=C blkid -s UUID -o value "$dev" 2>/dev/null)
    label=$(LC_ALL=C blkid -s LABEL -o value "$dev" 2>/dev/null)

    # проверяем только для смонтированных файловых систем
    mnt=$(LC_ALL=C findmnt -no TARGET "$dev" 2>/dev/null)
    if [[ -n "$mnt" ]]; then
        used=$(LC_ALL=C df -h --output=used "$mnt" 2>/dev/null | awk 'NR==2 {print $1}')
        usep=$(LC_ALL=C df -h --output=pcent "$mnt" 2>/dev/null | awk 'NR==2 {print $1}')
    else
        used=""
        usep=""
    fi
    echo "$dev | Тип: ${fstype:-—} | UUID: ${uuid:-—} | Метка: ${label:-—} | Размер: ${size:-—} | Занято: ${used:-—} (${usep:-—})"
done <<< "$file_systems_data"
} >> PASSPORT/tmp/file_systems.tmp

{
mount_data=$(LC_ALL=C findmnt -rn -o SOURCE,TARGET,FSTYPE,OPTIONS)
while read -r source target fstype options; do
    [[ -z "$source" ]] && continue
    echo "$source | Точка монтирования: ${target:-—} | Тип файловой системы: ${fstype:-—} | Опции монтирования: ${options:-—}"
done <<< "$mount_data"

# сверка с /etc/fstab
while read -r dev mnt fstype rest; do
    # Пропускаем пустые строки, комментарии и swap
    [[ -z "$dev" || "$dev" == \#* || "$fstype" == "swap" ]] && continue
    if ! findmnt -M "$mnt" >/dev/null 2>&1; then
        echo "НЕ СМОНТИРОВАНО: $dev -> $mnt"
    fi
done < /etc/fstab
} >> PASSPORT/tmp/mount.tmp

{
if ! command -v pvs >/dev/null 2>&1 || ! command -v vgs >/dev/null 2>&1 || ! command -v lvs >/dev/null 2>&1; then
    echo "LVM не используется"
elif [[ -z "$(LC_ALL=C pvs --noheadings 2>/dev/null)" ]]; then
    echo "LVM не используется"
else
    echo "Физические тома (PV)"
    LC_ALL=C pvs --separator ' | ' -o pv_name,vg_name,pv_size,pv_free
    echo "Группы томов (VG)"
    LC_ALL=C vgs --separator ' | ' -o vg_name,pv_count,lv_count,vg_size,vg_free
    echo "Логические тома (LV)"
    LC_ALL=C lvs -a --separator ' | ' -o lv_name,vg_name,lv_size,segtype,devices
fi
} >> PASSPORT/tmp/lvm.tmp

{
write_section "Информация о хосте" PASSPORT/tmp/host.tmp
write_section "Информация о пользователе" PASSPORT/tmp/user.tmp
write_section "Информация о текущем подкаталоге и файлах" PASSPORT/tmp/geo.tmp
write_section "Название и версия ядра, разрядность системы" PASSPORT/tmp/core_info.tmp
write_section "Версия операционной системы" PASSPORT/tmp/os.tmp
write_section "Модель процессора и его частота" PASSPORT/tmp/cpu.tmp
write_section "Количество логических ядер" PASSPORT/tmp/logic_cores.tmp
write_section "Размеры кэша процессора всех уровней" PASSPORT/tmp/cache.tmp
write_section "Объём физической памяти" PASSPORT/tmp/ram.tmp
write_section "Название модели материнской платы" PASSPORT/tmp/motherboard.tmp
write_section "Версию и дату выпуска BIOS" PASSPORT/tmp/bios.tmp
write_section "Перечень всех устройств, подключённых к шине PCI" PASSPORT/tmp/pci.tmp

write_section "Пользователи" PASSPORT/tmp/users.tmp
write_section "Параметры sshd" PASSPORT/tmp/sshd.tmp
write_section "Топ-5 процессов" PASSPORT/tmp/top_processes.tmp
write_section "Подозрительные учётные записи" PASSPORT/tmp/susp_logs.tmp
write_section "Файлы с suid" PASSPORT/tmp/suid.tmp

write_section "Диски" PASSPORT/tmp/disks.tmp
write_section "Разделы" PASSPORT/tmp/partitions.tmp
write_section "Файловые системы" PASSPORT/tmp/file_systems.tmp
write_section "Точки монтирования" PASSPORT/tmp/mount.tmp
write_section "LVM" PASSPORT/tmp/lvm.tmp
} > $REPORT


log_run
cleanup
