# Основы ОС Linux

## Отчет по лабораторной работе №4

## Подсистема хранения Linux: диски, файловые системы, LVM

**Подготовил:** Подулов Михаил Дмитриевич

**Группа:** К3121 

**Проверил:** Береснев А.Д.

<div align="center">

# Артефакты
</div>

### **Часть 1. Подключение диска и монтирование файловой системы**

Сделал снапшот виртуальной работы перед началом работы, затем добавил новый диск на 2 Гб,
создал таблицу GPT, [отформатировал](https://github.com/miklpod/fai_topit_introduction_to_linux_Podulov/blob/7578ce477b841fa3083b63b425d72cbe5477a2a4/solutions/lab4/part1) в ext4, cмонтировал в /mnt/disk1.
```text
'lsblk после добавления диска'
NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda      8:0    0   20G  0 disk 
├─sda1   8:1    0 18.9G  0 part /
├─sda2   8:2    0    1K  0 part 
└─sda5   8:5    0  1.1G  0 part [SWAP]
sdb      8:16   0    2G  0 disk 
sr0     11:0    1 50.6M  1 rom  

'sudo blockdev --getss /dev/sdb (размер сектора)'
512

'sudo blockdev --getsz /dev/sdb (количество секторов)'
4194304

 
'sudo fdisk -l /dev/sdb (после создания таблицы gpt)'
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK   
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: 9C68B967-E085-405D-8468-49A0C20E54B4

Device     Start     End Sectors Size Type
/dev/sdb1   2048 2099199 2097152   1G Linux filesystem

'lsblk (после создания таблицы gpt)'
NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda      8:0    0   20G  0 disk 
├─sda1   8:1    0 18.9G  0 part /
├─sda2   8:2    0    1K  0 part 
└─sda5   8:5    0  1.1G  0 part [SWAP]
sdb      8:16   0    2G  0 disk 
└─sdb1   8:17   0    1G  0 part 
sr0     11:0    1 50.6M  1 rom 

'sudo blkid /dev/sdb1 (после форматирования в ext4)'
/dev/sdb1: UUID="bb33fa91-a0e0-42dc-9e54-ea9981b6150c" BLOCK_SIZE="4096" TYPE="ext4" PARTUUID="b205e990-3a2d-42cb-8530-157bcbd2a9aa"

'df -h'
Filesystem      Size  Used Avail Use% Mounted on
udev            951M     0  951M   0% /dev
tmpfs           198M  1.1M  197M   1% /run
/dev/sda1        19G   14G  3.7G  80% /
tmpfs           987M   12K  987M   1% /dev/shm
tmpfs           5.0M     0  5.0M   0% /run/lock
tmpfs           1.0M     0  1.0M   0% /run/credentials/systemd-journald.service
tmpfs           987M  8.0K  987M   1% /tmp
tmpfs           198M   72K  198M   1% /run/user/110
tmpfs           198M   64K  198M   1% /run/user/1001
/dev/sdb1       974M  284K  906M   1% /mnt/disk1
```

### **Часть 2. Получение информации и изменение параметров файловой системы**

Нашел, где находится корневая ФС(findmnt -no SOURCE /), с помощью tune2fs -l определил свойства ФС на этом устройстве.
Потом я проверил информацию об inode и свободном месте для корневого раздела, сохранил текущую долю резервируемых блоков и
изменил ее на 1%.
```bash
sudo tune2fs -m 1 /dev/sdb1
```
```text
Корневое устройство: /dev/sda1

"sudo tune2fs -l /dev/sdb1 | grep -E "Filesystem magic number|Filesystem state|Inode count|Block count|Reserved block count|Free blocks|Free inodes|Last write time|Mount count|Block size" | tee -a ~/part2.txt"
Filesystem magic number:  0xEF53
Filesystem state:         clean
Inode count:              65536
Block count:              262144
Reserved block count:     13107
Free blocks:              249125
Free inodes:              65524
Block size:               4096
Last write time:          Tue Dec  1 23:21:49 2026
Mount count:              1

"df -i"
Filesystem      Inodes  IUsed   IFree IUse% Mounted on
udev            243331    434  242897    1% /dev
tmpfs           252627    743  251884    1% /run
/dev/sda1      1240320 201968 1038352   17% /
tmpfs           252627      4  252623    1% /dev/shm
tmpfs           252627      2  252625    1% /run/lock
tmpfs          1048576     32 1048544    1% /tmp
tmpfs            50525     90   50435    1% /run/user/110
tmpfs            50525     82   50443    1% /run/user/1001
/dev/sdb1        65536     13   65523    1% /mnt/disk1
tmpfs             1024      1    1023    1% /run/credentials/systemd-journald.service

"df -h"
Filesystem      Size  Used Avail Use% Mounted on
udev            951M     0  951M   0% /dev
tmpfs           198M  1.1M  197M   1% /run
/dev/sda1        19G   14G  3.7G  80% /
tmpfs           987M   12K  987M   1% /dev/shm
tmpfs           5.0M     0  5.0M   0% /run/lock
tmpfs           987M  8.0K  987M   1% /tmp
tmpfs           198M   72K  198M   1% /run/user/110
tmpfs           198M   64K  198M   1% /run/user/1001
/dev/sdb1       974M  284K  906M   1% /mnt/disk1
tmpfs           1.0M     0  1.0M   0% /run/credentials/systemd-journald.service

"sudo tune2fs -l /dev/sdb1 | grep -E "Block count|Reserved block count|Free blocks|Block size" (до изменений)
Block count:              262144
Reserved block count:     13107
Free blocks:              249125
Block size:               4096

Поставил долю резервируемых блоков на 1 процент:
Block count:              262144
Reserved block count:     2621
Free blocks:              249125
Block size:               4096

/dev/sdb1       974M  284K  947M   1% /mnt/disk1 (available выросло)
```

### **Часть 3. Изменение размера раздела и файловой системы**

После сохранения данных о диске я размонтировал ФС нового диска с помощью umount,
