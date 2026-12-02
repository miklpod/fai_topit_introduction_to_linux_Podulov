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
создал таблицу GPT, отформатировал в ext4, cмонтировал в /mnt/disk1.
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
затем удалил раздел и создал заново с тем же начальным сектором и до конца диска.
После этого я увеличил ФС до максимально доступного размера(2 Гб), смонтировал обратно в /mnt/disk1 и убедился, что тестовый файл сохранился.

```text
"ДО расширения: df -h"
Filesystem      Size  Used Avail Use% Mounted on
/dev/sdb1       974M  284K  947M   1% /mnt/disk1

"ДО расширения: fdisk -l /dev/sdb"
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK   
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: 9C68B967-E085-405D-8468-49A0C20E54B4

Device     Start     End Sectors Size Type
/dev/sdb1   2048 2099199 2097152   1G Linux filesystem

"ПОСЛЕ расширения раздела: fdisk -l /dev/sdb"
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK   
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: 9C68B967-E085-405D-8468-49A0C20E54B4

Device     Start     End Sectors Size Type
/dev/sdb1   2048 4192255 4190208   2G Linux filesystem

"resize2fs /dev/sdb1"
Resizing the filesystem on /dev/sdb1 to 523776 (4k) blocks.
The filesystem on /dev/sdb1 is now 523776 (4k) blocks long.

"ПОСЛЕ расширения раздела: df -h"
/dev/sdb1       2.0G  284K  1.9G   1% /mnt/disk1


"ПОСЛЕ расширения раздела: fdisk -l /dev/sdb"
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK   
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: 9C68B967-E085-405D-8468-49A0C20E54B4

Device     Start     End Sectors Size Type
/dev/sdb1   2048 4192255 4190208   2G Linux filesystem
```

### **Часть 4. Логические тома LVM**

По заданию я добавил 7 дисков с типом Linux LVM и инициализировал их разделы как физические тома.
После этого я распределил 6 дисков по 2 в 3 группы с линейным, чередующимся и зеркальным томами.
Затем я на ходу без umount добавил седьмой диск в первую группу и увеличил размер ФС в этой группе на 1 Гб командой `lvextend -r -L +1G /dev/gr01/lv_linear`.

```text
"lsblk"
NAME                        MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda                           8:0    0   20G  0 disk 
├─sda1                        8:1    0 18.9G  0 part /
├─sda2                        8:2    0    1K  0 part 
└─sda5                        8:5    0  1.1G  0 part [SWAP]
sdb                           8:16   0    2G  0 disk 
└─sdb1                        8:17   0    2G  0 part 
sdc                           8:32   0    2G  0 disk 
└─sdc1                        8:33   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sdd                           8:48   0    2G  0 disk 
└─sdd1                        8:49   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sde                           8:64   0    2G  0 disk 
└─sde1                        8:65   0    2G  0 part 
sdf                           8:80   0    2G  0 disk 
└─sdf1                        8:81   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdg                           8:96   0    2G  0 disk 
└─sdg1                        8:97   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdh                           8:112  0    2G  0 disk 
└─sdh1                        8:113  0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_0  254:2    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_0 254:3    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sdi                           8:128  0    2G  0 disk 
└─sdi1                        8:129  0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_1  254:4    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_1 254:5    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sr0                          11:0    1 50.6M  1 rom  

"vgs"
  VG   #PV #LV #SN Attr   VSize VFree   
  gr01   2   1   0 wz--n- 3.99g 1016.00m
  gr02   2   1   0 wz--n- 3.99g       0 
  gr03   2   1   0 wz--n- 3.99g    1.98g

"vgdisplay"
  --- Volume group ---
  VG Name               gr01
  System ID             
  Format                lvm2
  Metadata Areas        2
  Metadata Sequence No  2
  VG Access             read/write
  VG Status             resizable
  MAX LV                0
  Cur LV                1
  Open LV               1
  Max PV                0
  Cur PV                2
  Act PV                2
  VG Size               3.99 GiB
  PE Size               4.00 MiB
  Total PE              1022
  Alloc PE / Size       768 / 3.00 GiB
  Free  PE / Size       254 / 1016.00 MiB
  VG UUID               8WUdHO-1ldu-fnyb-6hrk-IByr-28HC-JgMHA9
   
  --- Volume group ---
  VG Name               gr02
  System ID             
  Format                lvm2
  Metadata Areas        2
  Metadata Sequence No  2
  VG Access             read/write
  VG Status             resizable
  MAX LV                0
  Cur LV                1
  Open LV               1
  Max PV                0
  Cur PV                2
  Act PV                2
  VG Size               3.99 GiB
  PE Size               4.00 MiB
  Total PE              1022
  Alloc PE / Size       1022 / 3.99 GiB
  Free  PE / Size       0 / 0   
  VG UUID               xZ92Xi-x4L1-f7z6-Hdvd-OzvG-l2id-fZVbDv
   
  --- Volume group ---
  VG Name               gr03
  System ID             
  Format                lvm2
  Metadata Areas        2
  Metadata Sequence No  3
  VG Access             read/write
  VG Status             resizable
  MAX LV                0
  Cur LV                1
  Open LV               1
  Max PV                0
  Cur PV                2
  Act PV                2
  VG Size               3.99 GiB
  PE Size               4.00 MiB
  Total PE              1022
  Alloc PE / Size       514 / <2.01 GiB
  Free  PE / Size       508 / 1.98 GiB
  VG UUID               Q214Tx-z57n-zIFh-gZjv-9bX8-6mTk-6n9yy2
   
"lvs"
  LV                   VG   Attr       LSize Cpy%Sync Devices                                    
  lv_linear            gr01 -wi-ao---- 3.00g          /dev/sdc1(0)                               
  lv_linear            gr01 -wi-ao---- 3.00g          /dev/sdd1(0)                               
  lv_stripe            gr02 -wi-ao---- 3.99g          /dev/sdf1(0),/dev/sdg1(0)                  
  lv_mirror            gr03 rwi-aor--- 1.00g 100.00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0] gr03 iwi-aor--- 1.00g          /dev/sdh1(1)                               
  [lv_mirror_rimage_1] gr03 iwi-aor--- 1.00g          /dev/sdi1(1)                               
  [lv_mirror_rmeta_0]  gr03 ewi-aor--- 4.00m          /dev/sdh1(0)                               
  [lv_mirror_rmeta_1]  gr03 ewi-aor--- 4.00m          /dev/sdi1(0)    
                           
"lvdisplay"
  --- Logical volume ---
  LV Path                /dev/gr02/lv_stripe
  LV Name                lv_stripe
  VG Name                gr02
  LV UUID                9o1DTb-26Ou-TaUT-1Q9b-vRlY-ocV5-53UrSL
  LV Write Access        read/write
  LV Creation host, time podmik, 2026-12-02 14:34:07 +0300
  LV Status              available
  # open                 1
  LV Size                3.99 GiB
  Current LE             1022
  Segments               1
  Allocation             inherit
  Read ahead sectors     auto
  - currently set to     512
  Block device           254:1
   
  --- Logical volume ---
  LV Path                /dev/gr01/lv_linear
  LV Name                lv_linear
  VG Name                gr01
  LV UUID                vuzMX1-t4CT-60vb-A6KX-DigT-vv9p-68DUhF
  LV Write Access        read/write
  LV Creation host, time podmik, 2026-12-02 14:28:32 +0300
  LV Status              available
  # open                 1
  LV Size                3.00 GiB
  Current LE             768
  Segments               2
  Allocation             inherit
  Read ahead sectors     auto
  - currently set to     256
  Block device           254:0
   
  --- Logical volume ---
  LV Path                /dev/gr03/lv_mirror
  LV Name                lv_mirror
  VG Name                gr03
  LV UUID                oi30Ga-7CF3-QYEX-X3xb-SsM4-axyH-0xKurF
  LV Write Access        read/write
  LV Creation host, time podmik, 2026-12-02 14:38:22 +0300
  LV Status              available
  # open                 1
  LV Size                1.00 GiB
  Current LE             256
  Mirrored volumes       2
  Segments               1
  Allocation             inherit
  Read ahead sectors     auto
  - currently set to     256
  Block device           254:6
   
"df -hT"
Filesystem                 Type  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear ext4  2.9G  792K  2.8G   1% /mnt/vol1
/dev/mapper/gr02-lv_stripe ext4  3.9G  1.1M  3.7G   1% /mnt/vol2
/dev/mapper/gr03-lv_mirror ext4  974M  280K  906M   1% /mnt/vol3

"ДО расширения lv_linear"
NAME               MAJ:MIN RM SIZE RO TYPE MOUNTPOINTS
sdc                  8:32   0   2G  0 disk
└─sdc1               8:33   0   2G  0 part
  └─gr01-lv_linear 254:0    0   3G  0 lvm  /mnt/vol1
sdd                  8:48   0   2G  0 disk
└─sdd1               8:49   0   2G  0 part
  └─gr01-lv_linear 254:0    0   3G  0 lvm  /mnt/vol1
sde                  8:64   0   2G  0 disk
└─sde1               8:65   0   2G  0 part

  VG   #PV #LV #SN Attr   VSize VFree
  gr01   2   1   0 wz--n- 3.99g 1016.00m

  LV        VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 -wi-ao---- 3.00g

Filesystem                  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear  2.9G  792K  2.8G   1% /mnt/vol1

 "ПОСЛЕ расширения lv_linear"
NAME               MAJ:MIN RM SIZE RO TYPE MOUNTPOINTS
sdc                  8:32   0   2G  0 disk
└─sdc1               8:33   0   2G  0 part
  └─gr01-lv_linear 254:0    0   4G  0 lvm  /mnt/vol1
sdd                  8:48   0   2G  0 disk
└─sdd1               8:49   0   2G  0 part
  └─gr01-lv_linear 254:0    0   4G  0 lvm  /mnt/vol1
sde                  8:64   0   2G  0 disk
└─sde1               8:65   0   2G  0 part
  └─gr01-lv_linear 254:0    0   4G  0 lvm  /mnt/vol1

  VG   #PV #LV #SN Attr   VSize  VFree
  gr01   3   1   0 wz--n- <5.99g <1.99g

  LV        VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 -wi-ao---- 4.00g
  
Filesystem                  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear  3.9G  792K  3.7G   1% /mnt/vol1
```

### **Часть 5. Автоматическое монтирование**

Я отредактировал /etc/fstab так, чтобы ФС на lv_linear, lv_stripe и lv_mirror монтировались при старте в /mnt/vol1, /mnt/vol2, /mnt/vol3 и проверил это без перезагрузки.

```text
# /etc/fstab: static file system information.
#
# Use 'blkid' to print the universally unique identifier for a
# device; this may be used with UUID= as a more robust way to name devices
# that works even if disks are added and removed. See fstab(5).
#
# systemd generates mount units based on this file, see systemd.mount(5).
# Please run 'systemctl daemon-reload' after making changes here.
#
# <file system> <mount point>   <type>  <options>       <dump>  <pass>
# / was on /dev/sda1 during installation
UUID=62757d8d-f6b1-4d29-8dd6-dee8acd4621e /               ext4    errors=remount-ro 0       1
# swap was on /dev/sda5 during installation
UUID=e2af9216-16a6-4ca7-8c8a-836e5b1d23c5 none            swap    sw              0       0
/dev/sr0        /media/cdrom0   udf,iso9660 user,noauto     0       0

# Практическая работа №4: логические тома LVM
/dev/mapper/gr01-lv_linear  /mnt/vol1  ext4  defaults,nofail  0  2
/dev/mapper/gr02-lv_stripe  /mnt/vol2  ext4  defaults,nofail  0  2
/dev/mapper/gr03-lv_mirror  /mnt/vol3  ext4  defaults,nofail  0  2
```
```bash
findmnt | grep /mnt/vol 
```
```text
├─/mnt/vol1                                   /dev/mapper/gr01-lv_linear ext4        rw,relatime
├─/mnt/vol2                                   /dev/mapper/gr02-lv_stripe ext4        rw,relatime,stripe=32
└─/mnt/vol3                                   /dev/mapper/gr03-lv_mirror ext4        rw,relatime
```

### **Часть 6. Отказоустойчивость и снапшоты**

#### Сценарий А. Авария диска в зеркале

Я создал тестовый файл на /mnt/vol3 и сделал снапшот VM. Так как диски у меня были подключены в случайном порядке,
то мне пришлось искать диск, который входит в VG gr03, по порту SATA через сопоставление команд `sudo pvs` и
`lsblk -S -o NAME,HCTL,SERIAL`. HCTL показал порт, к которому подключен диск, и я сравнил его с дисками в настройках VirtualBox.
В gr03 у меня входили sdh1 и sdi1, их порты 9 и 10. Но из-за IDE контроллера нумерация портов сдвинута на +2, поэтому этим дискам соответствуют
порты SATA 7 и 8(у меня это диски d3 и d4). Для этого задания я буду удалять диск d4.vdi = sdi.
```text
  PV         VG   Fmt  Attr PSize  PFree
  /dev/sdc1  gr01 lvm2 a--  <2.00g       0
  /dev/sdd1  gr01 lvm2 a--  <2.00g       0
  /dev/sde1  gr01 lvm2 a--  <2.00g   <1.99g
  /dev/sdf1  gr02 lvm2 a--  <2.00g       0
  /dev/sdg1  gr02 lvm2 a--  <2.00g       0
  /dev/sdh1  gr03 lvm2 a--  <2.00g 1016.00m
  /dev/sdi1  gr03 lvm2 a--  <2.00g 1016.00m
NAME HCTL       SERIAL
sda  2:0:0:0    VBe1046762-89f84a82
sdb  3:0:0:0    VB8ed76c5b-c957e6ce
sdc  4:0:0:0    VBb3eaa07b-1541f590
sdd  5:0:0:0    VB0eed03ef-0578d4f2
sde  6:0:0:0    VBbcbd219c-ba96cf10
sdf  7:0:0:0    VB11b88882-1745acd6
sdg  8:0:0:0    VB671b9e6b-d56592ab
sdh  9:0:0:0    VB645ebee5-ba8dad5f
sdi  10:0:0:0   VB2595daa5-04c2a4d7
sr0  0:0:0:0    VB0-01f003f6
```
После удаления диска:
```text
"sudo journalctl -b | grep gr03"
Dec 02 17:44:55 podmik systemd[1]: Expecting device dev-mapper-gr03\x2dlv_mirror.device - /dev/mapper/gr03-lv_mirror...
Dec 02 17:44:55 podmik lvm[330]:   WARNING: VG gr03 is missing PV RnDxua-6cuY-iKzj-zF2g-KBrR-QShH-9LcheK (last written to /dev/sdh1).
Dec 02 17:45:02 podmik lvm[467]: PV /dev/sdf1 online, VG gr03 incomplete (need 1).
Dec 02 17:46:26 podmik systemd[1]: dev-mapper-gr03\x2dlv_mirror.device: Job dev-mapper-gr03\x2dlv_mirror.device/start timed out.
Dec 02 17:46:26 podmik systemd[1]: Timed out waiting for device dev-mapper-gr03\x2dlv_mirror.device - /dev/mapper/gr03-lv_mirror.
Dec 02 17:46:26 podmik systemd[1]: Dependency failed for systemd-fsck@dev-mapper-gr03\x2dlv_mirror.service - File System Check on /dev/mapper/gr03-lv_mirror.
Dec 02 17:46:26 podmik systemd[1]: systemd-fsck@dev-mapper-gr03\x2dlv_mirror.service: Job systemd-fsck@dev-mapper-gr03\x2dlv_mirror.service/start failed with result 'dependency'.
Dec 02 17:46:26 podmik systemd[1]: dev-mapper-gr03\x2dlv_mirror.device: Job dev-mapper-gr03\x2dlv_mirror.device/start failed with result 'timeout'.

"dmesg"
[    5.226754] device-mapper: ioctl: 4.48.0-ioctl (2023-03-01) initialised: dm-devel@lists.linux.dev
[    8.125035] systemd[1]: Expecting device dev-mapper-gr03\x2dlv_mirror.device - /dev/mapper/gr03-lv_mirror...
[    8.125458] systemd[1]: Listening on dm-event.socket - Device-mapper event daemon FIFOs.
[   14.519757] EXT4-fs (dm-1): mounted filesystem 126a348f-64d6-4dce-90d4-098891caa616 r/w with ordered data mode. Quota mode: none.
[   14.991617] EXT4-fs (dm-0): mounted filesystem 32dcdfa6-0730-4a66-86db-c32384a9418e r/w with ordered data mode. Quota mode: none.
"pvs"
  PV         VG   Fmt  Attr PSize  PFree   
  /dev/sdc1  gr01 lvm2 a--  <2.00g   <1.99g
  /dev/sdd1  gr02 lvm2 a--  <2.00g       0 
  /dev/sde1  gr02 lvm2 a--  <2.00g       0 
  /dev/sdf1  gr03 lvm2 a--  <2.00g 1016.00m
  /dev/sdh1  gr01 lvm2 a--  <2.00g       0 
  /dev/sdi1  gr01 lvm2 a--  <2.00g       0 
  [unknown]  gr03 lvm2 a-m  <2.00g 1016.00m
"vgs"
  VG   #PV #LV #SN Attr   VSize  VFree 
  gr01   3   1   0 wz--n- <5.99g <1.99g
  gr02   2   1   0 wz--n-  3.99g     0 
  gr03   2   1   0 wz-pn-  3.99g  1.98g
"lvs -a -o+devices"
  LV                   VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert Devices                                    
  lv_mirror            gr03 rwi---r-p- 1.00g                                                     lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0] gr03 Iwi---r--- 1.00g                                                     /dev/sdf1(1)                               
  [lv_mirror_rimage_1] gr03 Iwi---r-p- 1.00g                                                     [unknown](1)                               
  [lv_mirror_rmeta_0]  gr03 ewi---r--- 4.00m                                                     /dev/sdf1(0)                               
  [lv_mirror_rmeta_1]  gr03 ewi---r-p- 4.00m                                                     [unknown](0)                               
```
```text
sudo vgchange -ay --activationmode degraded gr03
  WARNING: Couldn't find device with uuid RnDxua-6cuY-iKzj-zF2g-KBrR-QShH-9LcheK.
  WARNING: VG gr03 is missing PV RnDxua-6cuY-iKzj-zF2g-KBrR-QShH-9LcheK (last written to /dev/sdh1).
  1 logical volume(s) in volume group "gr03" now active

sudo mount /dev/gr03/lv_mirror /mnt/vol3

pmd-1@podmik:~$ cat /mnt/vol3/secret.txt
I love Linux!!!
```
Видим, что данные даже после удаления одного из двух дисков сохранились. Затем я добавил новый диск и
подключил его к gr03, восстановив зеркало.
```bash
sudo pvcreate /dev/sdg1
sudo vgextend gr03 /dev/sdg1
sudo lvconvert --repair gr03/lv_mirror
sudo vgreduce --removemissing gr03
```
```text
ПОСЛЕ восстановления зеркала:
  PV         VG   Fmt  Attr PSize  PFree   
  /dev/sdc1  gr01 lvm2 a--  <2.00g   <1.99g
  /dev/sdd1  gr02 lvm2 a--  <2.00g       0 
  /dev/sde1  gr02 lvm2 a--  <2.00g       0 
  /dev/sdf1  gr03 lvm2 a--  <2.00g 1016.00m
  /dev/sdg1  gr03 lvm2 a--  <2.00g 1016.00m
  /dev/sdh1  gr01 lvm2 a--  <2.00g       0 
  /dev/sdi1  gr01 lvm2 a--  <2.00g       0 
  
  VG   #PV #LV #SN Attr   VSize VFree
  gr03   2   1   0 wz--n- 3.99g 1.98g
  
  "sudo lvs -a -o name,copy_percent,devices gr03"
  LV                   Cpy%Sync Devices                                    
  lv_mirror            100.00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]          /dev/sdf1(1)                               
  [lv_mirror_rimage_1]          /dev/sdg1(1)                               
  [lv_mirror_rmeta_0]           /dev/sdf1(0)                               
  [lv_mirror_rmeta_1]           /dev/sdg1(0)   
```

#### Сценарий Б. Резервная копия активно изменяемых данных

Я запустил непрерывную запись в файл на lv_linear раз в три секунды и создал снапшот тома lv_linear
командой `sudo lvcreate -s -n snap1 -L 1G /dev/gr01/lv_linear`. Затем я смонтировал снапшот в режиме read only в /mnt/snap: `sudo mkdir -p /mnt/snap` +
`sudo mount -o ro /dev/gr01/snap1 /mnt/snap`
```
"Состояние снапшота (lvs gr01)"
  LV        VG   Attr       LSize Pool Origin    Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 owi-aos--- 4.00g                                                       
  snap1     gr01 swi-aos--- 1.00g      lv_linear 0.05                                   
"Количество строк (wc -l)"
  16 /mnt/snap/live.txt
 103 /mnt/vol1/live.txt
 119 total
"Разница между снапшотом и оригиналом (diff -u)"
--- /mnt/snap/live.txt	2026-12-02 18:30:42.242426217 +0300
+++ /mnt/vol1/live.txt	2026-12-02 18:35:05.510060754 +0300
@@ -14,3 +14,90 @@
 Wed Dec  2 06:30:36 PM MSK 2026
 Wed Dec  2 06:30:39 PM MSK 2026
 . . .
```
После завершения работы снапшот отмонтирован и удален:
```bash
sudo umount /mnt/snap
sudo lvremove -y /dev/gr01/snap1
```

## **Доработка скрипта инвентаризации**

### **Часть 7. Описание дисковой подсистемы в скрипте инвентаризации**

Доработанный файл лежит в [script_passport_v4.sh](https://github.com/miklpod/fai_topit_introduction_to_linux_Podulov/blob/f9bf6634e391aa545b68779ea1edad583efcc58b/solutions/lab4/script_passport_v4.sh)

3 примера работы: [с lvm](https://github.com/miklpod/fai_topit_introduction_to_linux_Podulov/blob/0c8faf0009a69bb111ffb066fd74f374289f043a/solutions/lab4/inventory_with_lvm.txt), [без lvm](https://github.com/miklpod/fai_topit_introduction_to_linux_Podulov/blob/0c8faf0009a69bb111ffb066fd74f374289f043a/solutions/lab4/inventory_without_lvm.txt) и под пользователем без прав:
```text
pmd-1@podmik:~$ ./script_passport_v4.sh
ОШИБКА: Скрипт должен быть запущен от имени root
```
без LVM(единственное отличие):
```
=== LVM ===
LVM не используется
```

<div align="center">

# Ответы на вопросы
</div>

1. Что такое inode? Какие поля он содержит в ext4?

inode(индексный дескриптор) это структура данных, которая хранит метаданные объекта файловой системы. Основные поля:
- тип файла и права доступа (обычный файл, каталог,rwx, SUID/SGID/Sticky);
- владельцы: UID и GID;
- размер файла в байтах;
- число занятых 512-байтных блоков и т.д.

2. В Части 2 вы определили число блоков. Что такое блок в этом случае и чем он отличается от сектора диска?

Во второй части у нас были блоки ФС (из tune2fs) - минимальная единица выделения места на уровне файловой системы ext4 (обычно 4096 байт), а в первой
части у нас был сектор диска - минимальная единица чтения/записи на уровне самого накопителя (аппаратного/виртуального диска). Через blockdev --getss мы получили 512 байт.

3. Как вы увеличили раздел в Части 3? Какие команды использовали? В чём состояла суть выполненных действий и почему порядок действий важен?

- umount /mnt/disk1 - размонтирование ФС;
- fdisk /dev/sdb - удаление раздела (d), создание нового раздела с тем же начальным сектором 2048 до конца диска (n), отказ от удаления сигнатуры ext4 (N), запись таблицы (w);
- e2fsck -f /dev/sdb1 - принудительная проверка целостности ФС;
- resize2fs /dev/sdb1 - расширение ФС ext4 до нового размера раздела;
- mount /dev/sdb1 /mnt/disk1 - монтируем обратно

fdisk не трогает данные, а только отодвигает правую границу раздела в таблице GPT, оставляя начало ФС (суперблок) на том же секторе 2048. После этого resize2fs расширяет внутренние структуры ext4 на освободившееся место.

Сначала расширяется раздел - затем проверка - затем расширяется ФС.

4. Почему лучше указывать в fstab UUID или имя LVM-тома, а не /dev/sdX? Для чего нужна опция nofail?

Имена /dev/sdX присваиваются ядром в порядке обнаружения дисков при загрузке. При подключении/удалении диска или смене порта SATA буквы могут сдвинуться.
UUID записан в суперблоке самой ФС и не зависит от порядка загрузки дисков. Без nofail отсутствие любого устройства из /etc/fstab при загрузке останавливает старт ОС и выбрасывает систему в аварийную консоль,
а с ней система просто пропускает недоступный том и продолжает загрузку.

5. Чем различаются линейный, чередующийся и зеркальный тома? Для каждого укажите, что произойдёт при отказе одного диска.

* Линейный (linear): экстенты заполняются последовательно (сначала 1-й диск, затем 2-й); объёмы складываются.
  - Отказ 1 диска: данные на отказавшем диске потеряны, ФС поверх всего тома становится неработоспособной.
* Чередующийся (striped, аналог RAID 0): данные режутся на полосы (у нас 64 КБ) и пишутся параллельно на несколько дисков. Скорость выше, объёмы складываются.
  - Отказ 1 диска: полная и гарантированная потеря всех данных на всём томе (каждый файл размазан по обоим дискам).
* Зеркальный (raid1, -m 1): каждый блок дублируется на оба диска. Полезный объём равен объёму одного диска, зато есть избыточность.
  - Отказ 1 диска: данные полностью сохраняются на выжившем диске; том можно активировать в режиме degraded, прочитать данные и восстановить зеркало на новый диск (lvconvert --repair).

6. Предположим, вы хотите расширить том lv_stripe из Части 4 ещё одним диском с единственным разделом. Получится ли это? Почему нет и что для этого нужно?

Нет, сохранить чередование на 2 полосы с одним новым PV не получится. Том lv_stripe создан с параметром -i 2. Чтобы расширить striped-том с сохранением чередования, нужно добавить количество свободных физических томов, кратное числу полос

7. Почему при расширении тома в Части 4 не потребовалось размонтировать ФС, а при изменении раздела в Части 3 потребовалось (для безопасной работы)?

В Части 3 мы изменяли таблицу разделов диска (fdisk), удаляли и пересоздавали раздел. Ядро не может безопасно перечитать изменённую таблицу разделов, пока раздел занят смонтированной ФС, плюс e2fsck -f требует размонтированной ФС.
В Части 4 таблица разделов не меняется: LVM динамически добавляет новые экстенты к виртуальному блочному устройству /dev/gr01/lv_linear. Флаг -r в lvextend -r автоматически вызывает resize2fs прямо на смонтированной ФС.

8. Вы создали снапшот в 1 ГБ для тома большего объёма, и его хватило. Почему? Что произойдёт, если снапшот заполнится?

Снапшот LVM работает по принципу Copy-on-Write (CoW), он не копирует весь 4-гигабайтный том целиком, а сохраняет в свой буфер только старые версии тех блоков, которые изменились на исходном томе после создания снапшота. Пока объём изменённых блоков меньше 1 ГБ, буфера достаточно.
Если снапшот заполнится на 100 % (Data% = 100%), то LVM некуда будет сохранять вытесняемые старые блоки, поэтому снапшот перейдёт в состояние Invalid (невалиден) и автоматически отключится - доступ к данным внутри него будет потерян. Исходный том lv_linear при этом продолжит работать нормально.

9. Отличались ли файлы в снапшоте и в оригинале в Части 6? Почему?

Да, отличались. В оригинале /mnt/vol1/live.txt оказалось больше строк, чем в /mnt/snap/live.txt (что подтвердили wc -l и diff). Снапшот зафиксировал состояние файла ровно в момент выполнения lvcreate -s, а цикл во второй консоли продолжал дописывать новые строки в живой том /mnt/vol1/live.txt.

10. Почему зеркало (raid1) не заменяет резервное копирование?

Зеркало защищает только от аппаратного отказа одного диска (обеспечивает отказоустойчивость и непрерывность работы). Оно не защищает от:

- случайного удаления файлов (rm -rf) или перезаписи неверными данными;
- логического повреждения ФС или ошибок ПО;
- гибели всего сервера

Любое удаление или порча файла мгновенно синхронно реплицируется на обе копии зеркала, поэтому зеркало не поможет.

11. Как ваш скрипт определяет, что в системе нет LVM? Как он поведёт себя без прав root?

Скрипт проверяет через if: установлены ли утилиты pvs,lvs и vgs. Если утилит нет или нет ни одного PV/VG/LV, скрипт не завершается с ошибкой, а записывает в раздел 'LVM' строку `LVM не используется`. Если данных нет (вывод пустой), скрипт также без ошибки выводит `LVM не используется`.
В начале скрипта вызывается функция check_privileges (проверка $EUID -ne 0). При запуске без sudo она выводит сообщение о необходимости прав суперпользователя и завершает скрипт с ненулевым кодом возврата, не формируя неполный отчёт.

12. Для желающих: чем LVM отличается от программного RAID mdadm? В каких случаях вы выберете каждый из них?

Mdadm плохо подходит для гибкой нарезки десятков изменяемых томов и не имеет снапшотов.
Его главная задача - отказоустойчивость и производительность массивов (RAID 0, 1, 5, 6, 10), мониторинг состояния дисков, поддержка загрузки ОС (/boot на RAID 1).
LVM - менеджер логических томов. Его главная задача - гибкое управление пространством. Он предпочтительнее, когда важны гибкое распределение места, динамическое расширение томов и снапшоты (виртуализация, БД, много сервисов на одном сервере).
