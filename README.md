# w2xg2022 / armbian

🔧 个人云编译仓库 ｜ 姊妹仓：[Armbian（本仓）](https://github.com/w2xg2022/armbian) · [FnOS / FnNAS](https://github.com/w2xg2022/fnnas) · 内核源码 [armbian-kernel](https://github.com/w2xg2022/armbian-kernel)

本仓库 fork 自 [ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian)，用于为新的电视盒子 / 开发板适配并云编译 Armbian 固件。

适配成果（设备树 dts、驱动、机型定义 model_database）也会通过 Pull Request 回馈共享到上游 ophub，让更多人受益。

- 📦 固件下载：[Releases](https://github.com/w2xg2022/armbian/releases)（各机型对应的 Release 见下表「固件」列）
- 🐧 内核源码：[w2xg2022/armbian-kernel](https://github.com/w2xg2022/armbian-kernel)（当前 6.18.y）
- 🗄️ FnOS 固件：[w2xg2022/fnnas](https://github.com/w2xg2022/fnnas)
- 默认账号 `root` ／ 默认密码 `1234`

## 已适配型号

<table>
<thead>
<tr>
<th nowrap>品牌</th><th nowrap>型号</th><th nowrap>芯片</th><th nowrap>容量</th><th nowrap>机型代号</th><th nowrap>固件</th><th>备注</th>
</tr>
</thead>
<tbody>
<tr>
<td nowrap>浪潮</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3503">MD1000</a></td><td nowrap>RK3566</td><td nowrap>2+32</td><td nowrap><code>md1000</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td nowrap>普通版 + kexec 版</td>
</tr>
<tr>
<td nowrap>创维</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3768">E900V22C</a></td><td nowrap>S905L3A</td><td nowrap>2+8</td><td nowrap><code>s905l3a</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td>UWE5621 WiFi 与蓝牙可正常使用；同硬件的 B863AV3.1-M2、UNT413A 等机型也适用</td>
</tr>
<tr>
<td nowrap>PCDN<br>拆机板</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3759">YZD-S18</a></td><td nowrap>S905X3</td><td nowrap>4+8</td><td nowrap><code>s905x3-yzd-s18</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td>千兆网口、板载 SATA（JMS578）、0xdd22 红外遥控</td>
</tr>
<tr>
<td nowrap>Amedia</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3819">X98mini</a></td><td nowrap>S905W2</td><td nowrap>4+32</td><td nowrap><code>s905w2-x98mini</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td>HDMI 显示与声音、AV 口声音、百兆网口、W1 WiFi 与蓝牙、红外遥控可用；暂不支持 CVBS 视频输出；HDMI 读不到 EDID，已在启动参数固定 1080p</td>
</tr>
<tr>
<td nowrap>天邑</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3826">TY1612</a></td><td nowrap>S905L3B</td><td nowrap>2+8</td><td nowrap><code>s905l3b-ty1612</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td>HDMI 显示、AV 口声音、WiFi 与蓝牙、红外遥控、GPU 调频可用</td>
</tr>
<tr>
<td nowrap>PCDN盒子</td><td nowrap><a href="https://github.com/ophub/amlogic-s9xxx-armbian/issues/3485">P3</a></td><td nowrap>H618</td><td nowrap>4+128</td><td nowrap><code>painet-p3</code></td><td nowrap><a href="https://github.com/w2xg2022/armbian/releases/latest">Releases</a><br>（trixie）</td><td>GPU 调频 432/540/600/648 MHz、HDMI 显示与声音、千兆网口、eMMC 安装可用；有锁 TOC0，必须先<a href="https://github.com/w2xg2022/armbian/blob/main/docs/painet-p3-toc0.md">补 TOC0 引导</a></td>
</tr>
</tbody>
</table>

注：本仓库只服务 64 位（arm64）设备。32 位（armhf）芯片（如 RK3288 / RK3128）不走本仓库。

## 如何获取固件

### 方法一：直接下载（普通用户推荐）

到 Releases（见上表「固件」列）下载文件名含对应机型代号（见上表「机型代号」列）的 `.img.gz`，再按烧录方式选择：

- 烧录到 U 盘 / TF 卡：直接用 [Rufus](https://rufus.ie/) 选择 `.img.gz` 写入，**不需要解压**。
- 烧录到 eMMC（如用 RKDevTool）：需要**先解压**得到 `.img`，再用工具写入。

> P3（H618）例外：该机 boot ROM 有锁，Rufus 烧完卡后还要补一段 TOC0 引导才能开机，步骤见 [P3 烧录说明](./docs/painet-p3-toc0.md)。

### 方法二：云编译（GitHub Actions）

> ⚠️ 此方式面向维护者 / 想自行编译的人。GitHub 不允许在他人仓库触发 Actions，所以你需要先把本仓库 Fork 到自己的账号，在你自己的 Fork 里运行（只想要现成固件，请用方法一）。

在自己 Fork 的 Actions 页面手动触发，或用 `gh` 命令行（把 `<你的账号>` 换成你的 GitHub 账号）：

```bash
# ① 先编译内核（来源选 6.18 分支；编译前会自动 sync 上游最新版，确保内核不落后）
gh workflow run compile-kernel.yml --repo <你的账号>/armbian -f kernel_source=w2xg2022/armbian-kernel@6.18

# ② 内核好了之后，再打包固件
gh workflow run build-armbian-arm64-server-image.yml --repo <你的账号>/armbian
```

两步需要手动依次触发（当前未开启自动接力，也未开启每月定时任务；待适配型号增多、仓库稳定后再考虑恢复自动化）：

1. Compile the kernel —— 内核来源选 [armbian-kernel](https://github.com/w2xg2022/armbian-kernel) 的 6.18 分支（上方命令已指定；默认的 main 只是上游镜像，不含本仓的板子适配）。编译前会先同步上游 ophub/linux-6.18.y 最新版并合并进 6.18，再编译 6.18.y 内核，发布到本仓 kernel_stable。
2. Build Armbian arm64 server image —— 打包固件（trixie 用户空间在打包当下从官方源现装，天生最新）并上传到 Releases。

要打包哪个机型，触发 `build-armbian-arm64-server-image.yml` 时用 `armbian_board` 参数指定（见上表「机型代号」列），默认值为 `md1000`。

### 方法三：git 到本地编译（在 Ubuntu 22.04 / 24.04，x86 或 arm64）

```bash
git clone https://github.com/w2xg2022/armbian.git
cd armbian

# 安装编译依赖
sudo apt-get update
sudo apt-get install -y $(curl -fsSL https://ophub.org/ubuntu2404-build-armbian-depends)

# ① 编译内核（来源 = 我们自己的内核仓）
sudo ./recompile -k 6.18.y -r w2xg2022/armbian-kernel@6.18

# ② 打包固件，<机型代号> 见上表（需先准备 Armbian rootfs 基础镜像，详见上游文档）
sudo ./rebuild -b <机型代号> -k 6.18.y -r w2xg2022/armbian   # 例：-b md1000
```

本地编译的完整参数、写入 eMMC（`armbian-install`）、内核更新（`armbian-update`）等用法，参见上游文档：[ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian)。

## 如何适配一块新板子

1. 在 [armbian-kernel](https://github.com/w2xg2022/armbian-kernel) 的 6.18 分支（main 只是上游镜像，不放自己的提交）加入该板设备树 .dts（必要时加驱动），编出 .dtb；
2. 在本仓 build-armbian/armbian-files/common-files/etc/model_database.conf 增加一行机型定义（FDTFILE 指向上一步的 dtb、BUILD=yes）；
3. 把机型代号加入 MONTHLY_BOARDS 变量；
4. 适配成功后，向 ophub 提交 Pull Request 共享成果。

---

本仓库基于 [ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian)（GPL-2.0），感谢 ophub、unifreq 等上游贡献者。
