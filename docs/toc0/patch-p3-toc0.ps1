# P3 (H618) TOC0 一键补丁
# 用法：把本脚本放到固件 .img 同一文件夹，然后
#   powershell -ExecutionPolicy Bypass -File .\patch-p3-toc0.ps1
# 可选参数：-Img <路径>  指定某个 .img；-NoPause 结束时不等待回车
param(
    [string]$Img,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'
$Toc0Name = 'u-boot-sunxi-with-spl_4G_TOC0.bin'
$Toc0Url  = 'https://raw.githubusercontent.com/w2xg2022/armbian/main/docs/toc0/u-boot-sunxi-with-spl_4G_TOC0.bin'
$Toc0Sha  = '2340DAE80C0BA7CAF96D2EDF548BECA1E141E3D1E1D40FED54CC3B4D2416FCEC'
$Toc0Size = 788713
$GuideOff = 8192
$GuideLen = 1040384      # 1 MiB - 8 KiB

function Pause-Exit([int]$code) {
    if (-not $NoPause -and $Host.Name -eq 'ConsoleHost') { Read-Host '按 Enter 退出' }
    exit $code
}

function Get-GuideState([string]$path) {
    # 全志引导头的 magic 不在同一位置：
    #   未补：0x04 处是 "eGON.BT0"（0x00 处是 4 字节 ARM 跳转指令）
    #   已补：0x00 处是 "TOC0.GLH"
    $fs = [IO.File]::Open($path, 'Open', 'Read', 'Read')
    try {
        $b = New-Object byte[] 16
        $fs.Seek($GuideOff, 'Begin') | Out-Null
        $fs.Read($b, 0, 16) | Out-Null
    } finally { $fs.Close() }
    if ([Text.Encoding]::ASCII.GetString($b, 0, 8) -ceq 'TOC0.GLH') { return 'toc0' }
    if ([Text.Encoding]::ASCII.GetString($b, 4, 8) -ceq 'eGON.BT0') { return 'egon' }
    return 'unknown'
}

Write-Host '=== P3 (H618) TOC0 补丁 ===' -ForegroundColor Cyan
$dir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
Write-Host "[i] 工作目录: $dir"

# ---------- 1. 找固件 ----------
if ($Img) {
    if (-not (Test-Path -LiteralPath $Img)) {
        Write-Host "[!] 指定的文件不存在: $Img" -ForegroundColor Red
        Pause-Exit 1
    }
    $img = (Resolve-Path -LiteralPath $Img).Path
} else {
    $imgs = @(Get-ChildItem -LiteralPath $dir -Filter '*.img' -File | Sort-Object LastWriteTime -Descending)
    if ($imgs.Count -eq 0) {
        $gz = @(Get-ChildItem -LiteralPath $dir -Filter '*painet-p3*.img.gz' -File)
        if ($gz.Count -gt 0) {
            Write-Host "[!] 只找到压缩包，还没有 .img：$($gz[0].Name)" -ForegroundColor Yellow
            Write-Host '    先解压成 .img（右键 -> 7-Zip -> 提取到当前位置），或在本目录执行：'
            Write-Host "    tar -xzf `"$($gz[0].Name)`"" -ForegroundColor Gray
        } else {
            Write-Host '[!] 本目录没有固件。' -ForegroundColor Yellow
            Write-Host '    请从 Releases 下载文件名含 painet-p3 的 .img.gz 放到上面这个目录：'
            Write-Host '    https://github.com/w2xg2022/armbian/releases' -ForegroundColor Gray
        }
        Pause-Exit 1
    }
    $img = $imgs[0].FullName
}
Write-Host "[+] 固件: $img"
Write-Host ("    大小: {0:N0} B" -f (Get-Item -LiteralPath $img).Length)

# ---------- 2. 是否已经补过 ----------
$state = Get-GuideState $img
if ($state -eq 'toc0') {
    Write-Host "[i] 8 KiB 处已是 TOC0.GLH"
    Write-Host '[=] 已经是 TOC0 版，无需处理。' -ForegroundColor Green
    Pause-Exit 0
}
if ($state -ne 'egon') {
    Write-Host '[!] 8 KiB 处既不是 eGON.BT0 也不是 TOC0.GLH。' -ForegroundColor Red
    Write-Host '    这多半不是 P3 固件，或者文件已损坏/被清过头，先别动它。' -ForegroundColor Red
    Pause-Exit 1
}
Write-Host '[i] 8 KiB 处是 eGON.BT0（未补），继续。'

# ---------- 3. 准备 TOC0 ----------
$toc0 = Join-Path $dir $Toc0Name
if (-not (Test-Path -LiteralPath $toc0)) {
    Write-Host '[+] 本目录没有 TOC0 文件，正在下载 ...'
    & curl.exe -L -o $toc0 $Toc0Url
    if (-not (Test-Path -LiteralPath $toc0)) {
        Write-Host '[!] 下载失败。也可以手动用浏览器下载后放到本目录。' -ForegroundColor Red
        Pause-Exit 1
    }
}
$toc0 = (Resolve-Path -LiteralPath $toc0).Path
$toc0Len = (Get-Item -LiteralPath $toc0).Length
if ($toc0Len -ne $Toc0Size) {
    Write-Host "[!] TOC0 大小不对: $toc0Len (应为 $Toc0Size)，重新下载一次。" -ForegroundColor Red
    Pause-Exit 1
}
$toc0ShaGot = (Get-FileHash -LiteralPath $toc0 -Algorithm SHA256).Hash
if ($toc0ShaGot -ne $Toc0Sha) {
    Write-Host "[!] TOC0 SHA256 不符，文件可能不完整：" -ForegroundColor Red
    Write-Host "    实际 $toc0ShaGot"
    Write-Host "    应为 $Toc0Sha"
    Pause-Exit 1
}
Write-Host "[+] TOC0 校验通过 ($Toc0Size B)"

# ---------- 4. 写入 ----------
$bak = "$img.guidebak"
Write-Host '[+] 备份原引导区 -> ' -NoNewline
Write-Host $bak
$orig = New-Object byte[] $GuideLen
$blob = [IO.File]::ReadAllBytes($toc0)

$fs = [IO.File]::Open($img, 'Open', 'ReadWrite', 'None')
try {
    $fs.Seek($GuideOff, 'Begin') | Out-Null
    $fs.Read($orig, 0, $GuideLen) | Out-Null
    [IO.File]::WriteAllBytes($bak, $orig)

    Write-Host '[+] 清空 8 KiB ~ 1 MiB ...'
    $fs.Seek($GuideOff, 'Begin') | Out-Null
    $fs.Write((New-Object byte[] $GuideLen), 0, $GuideLen)

    Write-Host '[+] 写入 TOC0 ...'
    $fs.Seek($GuideOff, 'Begin') | Out-Null
    $fs.Write($blob, 0, $blob.Length)
    $fs.Flush()
} finally { $fs.Close() }

# ---------- 5. 验证 ----------
$state2 = Get-GuideState $img
if ($state2 -eq 'toc0') {
    Write-Host ''
    Write-Host '[OK] 补丁完成：8 KiB 处已是 TOC0.GLH' -ForegroundColor Green
    Write-Host '     接下来用 Rufus 选这个 .img 写卡，插卡时按住 recovery 键（牙签孔）再上电。'
    Write-Host "     备份文件 $bak 确认能开机后可以删。"
    Pause-Exit 0
} else {
    Write-Host "[!] 验证失败（读到 $state2），正在回滚引导区 ..." -ForegroundColor Red
    $fs = [IO.File]::Open($img, 'Open', 'ReadWrite', 'None')
    try {
        $fs.Seek($GuideOff, 'Begin') | Out-Null
        $fs.Write($orig, 0, $GuideLen)
        $fs.Flush()
    } finally { $fs.Close() }
    Write-Host '    已回滚。请检查磁盘空间或文件是否只读后重试。' -ForegroundColor Red
    Pause-Exit 1
}