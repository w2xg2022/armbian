# P3（H618）烧录说明：补 TOC0 引导

P3 是本仓里唯一需要「二次处理」的机型。Rufus 烧完卡还不能开机，必须再往卡上写一段 TOC0 引导。这里给出 Windows 11 下的做法，两条命令就能完成。

## 为什么要补

全志 H618 的 boot ROM 认两种启动头：

- 无锁机：卡上 8 KiB 处是 `eGON.BT0`
- 有锁机（P3 属于这种）：8 KiB 处必须是 `TOC0.GLH`

P3 的芯片是锁了的，卡上是 `eGON.BT0` 时 boot ROM 直接跳过，设备停在 FEL 模式（USB 能识别，但屏幕无输出、不启动）。本仓 Releases 里的 P3 固件与上游其他机型一样，引导头是通用的 `eGON.BT0`，所以每张卡烧完都要补一次。

想自己确认手上的固件是哪种，读 8 KiB 处的前 8 个字节即可：

- 显示 `TOC0.GLH` — 已经是锁机版，可以直接开机
- 显示 `eGON.BT0` — 需要按下面的步骤补

## 准备

1. 固件：Releases 里文件名含 `painet-p3` 的 `.img.gz`
2. [Rufus](https://rufus.ie/)，用来写卡
3. Windows 11（`tar`、`curl`、PowerShell 都是系统自带，不用装东西）
4. TOC0 引导文件，从本仓下载：

```powershell
curl.exe -L -o "$env:TEMP\u-boot-sunxi-with-spl_4G_TOC0.bin" `
  https://raw.githubusercontent.com/w2xg2022/armbian/main/docs/toc0/u-boot-sunxi-with-spl_4G_TOC0.bin
```

一定要写 `curl.exe`。Windows PowerShell 5.1 里 `curl` 是 `Invoke-WebRequest` 的别名，不认 `-L` / `-o`，会报「找不到与参数名称"L"匹配的参数」。写成 `curl.exe` 才是系统自带的那个真 curl。

该文件 788,713 字节，SHA256 应为 `2340dae80c0ba7caf96d2edf548beca1e141e3d1e1d40fed54cc3b4d2416fcec`。

> 这个 blob 对应 **4 GiB LPDDR3** 的 P3（DRAM 参数写在 U-Boot 里）。内存容量不同的板子不能直接用。

## 方法 A：烧完卡再补（推荐，省 4 GB 磁盘空间）

### 1. 用 Rufus 写卡

Rufus 里直接选 `.img.gz`，它自己会解压，**不要**先手动解压。

### 2. 查卡是几号磁盘

```powershell
Get-Disk | Format-Table Number, FriendlyName, Size, BusType
```

按容量认盘（TF 卡一般是 8G / 16G / 32G，`BusType` 是 `USB` 或 `SD`）。下面的命令写错盘号会毁掉那块盘上的数据，务必核对。

### 3. 写入 TOC0（管理员身份的 PowerShell）

```powershell
# ← 改成你刚查到的 TF 卡编号
$disk = 2
$toc0 = "$env:TEMP\u-boot-sunxi-with-spl_4G_TOC0.bin"

$fs = [IO.File]::Open("\\.\PhysicalDrive$disk", 'Open', 'ReadWrite', 'None')

# 先清掉 8 KiB ~ 1 MiB 的旧引导区
$zero = New-Object byte[] 1040384          # 1048576 - 8192
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Write($zero, 0, $zero.Length)

# 再写入 TOC0，长度补到 512 对齐
$fs.Seek(8192, 'Begin') | Out-Null
$b = [IO.File]::ReadAllBytes($toc0)
$pad = (512 - $b.Length % 512) % 512
if ($pad -gt 0) { $b = $b + (New-Object byte[] $pad) }
$fs.Write($b, 0, $b.Length)

$fs.Close()
```

### 4. 验证

```powershell
$fs  = [IO.File]::Open("\\.\PhysicalDrive2", 'Open', 'Read', 'Read')
$buf = New-Object byte[] 8
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Read($buf, 0, 8) | Out-Null
$fs.Close()
[Text.Encoding]::ASCII.GetString($buf)     # 应输出 TOC0.GLH
```

输出 `TOC0.GLH` 就成了，拔卡上机。

## 方法 B：先改镜像文件再烧

不想碰实体磁盘、或者要一次做好多张卡时用这个。

```powershell
tar -xzf Armbian_27.02.0_allwinner_painet-p3_trixie_6.18.68_server_2026.12.16.img.gz
```

解压出约 3.7 GB 的 `.img`，然后对文件做同样的写入。因为是普通文件，不需要管理员权限，也不用补 512 对齐：

```powershell
$img  = '.\Armbian_27.02.0_allwinner_painet-p3_trixie_6.18.68_server_2026.12.16.img'
$toc0 = "$env:TEMP\u-boot-sunxi-with-spl_4G_TOC0.bin"

$fs = [IO.File]::Open($img, 'Open', 'ReadWrite', 'None')
$zero = New-Object byte[] 1040384
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Write($zero, 0, $zero.Length)

$fs.Seek(8192, 'Begin') | Out-Null
$b = [IO.File]::ReadAllBytes($toc0)
$fs.Write($b, 0, $b.Length)
$fs.Close()
```

之后 Rufus 选这个 `.img` 写卡，写完直接能开机，不用再补。

## 开机

P3 上电默认从 eMMC 的安卓启动。要从 TF 卡进 Armbian，必须**按住 recovery 键（牙签插孔）再上电**，屏幕出现启动信息后就可以松手。不按的话，卡插着也没用。

## 几点说明

- 写入范围只在 1 MiB 以内，是引导区；FAT32 分区从 16 MiB 才开始，动这块不会碰到分区数据。
- 每次重新烧卡都会把 TOC0 覆盖掉，需要重做一遍。方法 B 做好的 `.img` 可以留着重复用。
- 已经装进 eMMC 的系统，更新内核（`armbian-update`）不需要再补 TOC0，那是另一套引导流程。