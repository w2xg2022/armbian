# P3（H618）烧录说明：补 TOC0 引导

P3 是本仓里唯一需要「二次处理」的机型：固件要先补一段 TOC0 引导再烧卡，否则 Rufus 写好的卡插上去开不了机。

## 一键完成（推荐）

先把下载到的 `.img.gz` 解压成 `.img`（右键 → 7-Zip → 提取到当前位置），然后在这个文件夹里打开 PowerShell，跑两条命令：

```powershell
curl.exe -L -O https://raw.githubusercontent.com/w2xg2022/armbian/main/docs/toc0/patch-p3-toc0.ps1
powershell -ExecutionPolicy Bypass -File .\patch-p3-toc0.ps1
```

脚本按顺序自己做这些事：

1. 找当前目录的 `.img`；找不到就提示去 Releases 下载（只有 `.gz` 时提示先解压），不会瞎猜
2. 读 8 KiB 处的引导头判断状态：已经是 `TOC0.GLH` 就直接退出，不重复写；是 `eGON.BT0` 才继续；两者都不是则报错停下
3. 本目录没有 TOC0 文件就自动下载，并校验大小（788,713 B）和 SHA256
4. 把原引导区备份成 `<固件名>.img.guidebak`，再清空 8 KiB ~ 1 MiB 并写入 TOC0
5. 读回验证，出现 `TOC0.GLH` 才报成功；失败会自动把备份的引导区写回去

要指定某个 `.img` 或结束时不暂停：`.\patch-p3-toc0.ps1 -Img D:\Temp\xxx.img -NoPause`

## 为什么要补

全志 H618 的 boot ROM 认两种启动头：

- 无锁机：卡上 8 KiB 处是 `eGON.BT0`
- 有锁机（P3 属于这种）：8 KiB 处必须是 `TOC0.GLH`

P3 的芯片是锁了的，卡上是 `eGON.BT0` 时 boot ROM 直接跳过，设备停在 FEL 模式（USB 能识别，但屏幕无输出、不启动）。本仓 Releases 里的 P3 固件和上游其他机型一样，引导头是通用的 `eGON.BT0`，所以每张卡烧之前都要补一次。

想自己确认手上的固件是哪种，看 8 KiB 处开头那十几个字节：

```powershell
$fs = [IO.File]::Open((Resolve-Path .\xxx.img).Path, 'Open', 'Read', 'Read')
$b  = New-Object byte[] 16
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Read($b, 0, 16) | Out-Null
$fs.Close()
[Text.Encoding]::ASCII.GetString($b) -replace '[^\x20-\x7e]', '.'
```

- 开头直接是 `TOC0.GLH` — 已经是锁机版，可以直接烧
- 显示成 `...eGON.BT0...` — 需要补。`eGON.BT0` 不在最开头，前面还有 4 字节的 ARM 跳转指令（`16 00 00 ea`），所以别只拿前 8 个字节比对，那样会误判

> 这个 TOC0 blob 对应 **4 GiB LPDDR3** 的 P3（DRAM 参数写在 U-Boot 里）。内存容量不同的板子不能直接用。

## 手动分步（不想用脚本的话）

### 第一步：下载固件并解压成 .img

从 [Releases](https://github.com/w2xg2022/armbian/releases) 下载文件名含 `painet-p3` 的 `.img.gz`，例如：

```
Armbian_27.02.0_allwinner_painet-p3_trixie_6.18.68_server_2026.12.16.img.gz
```

Windows 下用 **7-Zip** 解压：右键文件 →「7-Zip」→「提取到当前位置」，得到同名的 `.img`（约 3.7 GB）。

没装 7-Zip 的话，用 PowerShell 直接解（.NET 自带 gzip，不用装东西）：

```powershell
$src = '.\Armbian_27.02.0_allwinner_painet-p3_trixie_6.18.68_server_2026.12.16.img.gz'
$dst = $src -replace '\.gz$', ''
$in  = [IO.File]::OpenRead($src)
$gz  = New-Object IO.Compression.GZipStream($in, [IO.Compression.CompressionMode]::Decompress)
$out = [IO.File]::Create($dst)
$gz.CopyTo($out)
$out.Close(); $gz.Close(); $in.Close()
```

> 别用 `tar -xzf`，它只认 tar 包，纯 gzip 的 `.img.gz` 会报 `Unrecognized archive format`。

### 第二步：打开 PowerShell，切到 .img 所在文件夹

例如固件落在 `D:\Temp`，就先 `cd` 进去，再确认 .img 在里面：

```powershell
cd D:\Temp
dir *.img
```

`dir` 能列出那个 `.img` 就说明位置对了。后面所有命令都在这个文件夹里执行。

（更省事的办法：在资源管理器里打开 `D:\Temp`，按住 Shift 右键空白处 →「在此处打开 PowerShell 窗口」。）

### 第三步：把 TOC0 文件下到同一个文件夹

还用这个 PowerShell 窗口（当前目录就是 .img 所在处），执行：

```powershell
curl.exe -L -O https://raw.githubusercontent.com/w2xg2022/armbian/main/docs/toc0/u-boot-sunxi-with-spl_4G_TOC0.bin
```

`-O`（大写）表示按原文件名存到当前目录，所以它会和 `.img` 待在同一个文件夹。下完核对一下：

```powershell
(Get-Item .\u-boot-sunxi-with-spl_4G_TOC0.bin).Length     # 应为 788713
```

> 一定要写 `curl.exe`。Windows PowerShell 5.1 里 `curl` 是 `Invoke-WebRequest` 的别名，不认 `-L` / `-O`，会报「找不到与参数名称"L"匹配的参数」。写成 `curl.exe` 才是系统自带那个真 curl。

### 第四步：执行 patch

动手前先确认这张图是「未补」状态：8 KiB 处应该是 `eGON.BT0`（显示成 `...eGON.BT0...`）。如果已经是 `TOC0.GLH` 就跳过这一步，别重复写。

还是同一个窗口，整段复制粘贴：

```powershell
$img  = (Get-ChildItem .\*.img | Select-Object -First 1).FullName
$toc0 = Join-Path $PWD 'u-boot-sunxi-with-spl_4G_TOC0.bin'

$fs = [IO.File]::Open($img, 'Open', 'ReadWrite', 'None')

# 先清掉 8 KiB ~ 1 MiB 的旧引导区
$zero = New-Object byte[] 1040384          # 1048576 - 8192
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Write($zero, 0, $zero.Length)

# 再写入 TOC0
$fs.Seek(8192, 'Begin') | Out-Null
$b = [IO.File]::ReadAllBytes($toc0)
$fs.Write($b, 0, $b.Length)

$fs.Close()
"patched: $img"
```

> `$img` / `$toc0` 必须是**绝对路径**。`[IO.File]` 这类 .NET 方法是按进程的工作目录解析相对路径的，不认 PowerShell 的当前目录——写成 `'.\xxx.bin'` 会跑去 `C:\Users\<用户名>` 找，报「未能找到文件」。
>
> 更要紧的是：清引导区那一步是先执行的。如果读 TOC0 失败，`.img` 的引导头已经被清空，这张图就**废了**，得重新解压一份再来。

因为改的是普通文件，**不需要管理员权限**，也不用补 512 对齐。

### 第五步：验证

```powershell
$fs  = [IO.File]::Open($img, 'Open', 'Read', 'Read')
$buf = New-Object byte[] 8
$fs.Seek(8192, 'Begin') | Out-Null
$fs.Read($buf, 0, 8) | Out-Null
$fs.Close()
[Text.Encoding]::ASCII.GetString($buf)      # 应输出 TOC0.GLH
```

输出 `TOC0.GLH` 就成了。

## 烧卡与开机

1. 用 [Rufus](https://rufus.ie/) 选这个改好的 `.img` 写卡（选 `.img`，不是 `.img.gz`）。
2. P3 上电默认从 eMMC 的安卓启动。要从 TF 卡进 Armbian，必须**按住 recovery 键（牙签插孔）再上电**，屏幕出现启动信息后就可以松手。不按的话，卡插着也没用。

## 几点说明

- 写入范围只在 1 MiB 以内，是引导区；FAT32 分区从 16 MiB 才开始，动这块不会碰到分区数据。
- 改好的 `.img` 可以留着反复烧，一次处理多次使用；但每次重新解压原始 `.img.gz` 就会把 TOC0 覆盖掉，需要重做。
- 已经装进 eMMC 的系统，后续用 `armbian-update` 更新内核不需要再补 TOC0，那是另一套引导流程。