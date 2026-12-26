# cloudflared for Embedded Linux

为 OpenWrt 路由器、NAS、树莓派和工业网关提供 [cloudflared](https://github.com/cloudflare/cloudflared) 的非官方 Linux 静态构建，用于运行 Cloudflare Tunnel。使用 Cloudflare 上游源码，关闭 CGO，支持 10 种目标配置。

[最新发布](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest) · [SHA256SUMS](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/SHA256SUMS) · [构建参数](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/build-inputs.json) · [构建记录](https://github.com/jimmypury/cloudflared-embedded-linux/actions/workflows/release.yml) · [上游许可证](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/LICENSE.cloudflared)

## 最新版下载

下表始终指向本仓库最新稳定发布。同款设备可能安装不同固件，表中型号只供选型参考，未逐台真机验证。首次使用建议选原版。

| 架构 | 构建目标 | 适用设备示例 | 系统要求 | 原版 | 压缩版 |
|---|---|---|---|---|---|
| ARMv5 | `armv5` | Marvell Kirkwood 老款 NAS、DockStar | 32 位小端，软浮点 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv5) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv5-upx) |
| ARMv6 | `armv6` | 树莓派 1、初代 Pi Zero / Zero W | 32 位小端，VFP | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv6) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv6-upx) |
| ARMv7 | `armv7` | 树莓派 2、采用 IPQ40xx 的 OpenWrt 路由器 | 32 位小端，VFPv3 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv7) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-armv7-upx) |
| ARM64 | `arm64` | 运行 64 位 Linux 的树莓派 3/4/5、RK3568 / RK3588 开发板 | AArch64，ARMv8-A | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-arm64) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-arm64-upx) |
| LoongArch64 | `loong64` | 龙芯 3A5000 / 3A6000 主机、2K1000LA 开发板 | 龙架构新世界 ABI | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-loong64) | [gzip](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-loong64.gz) |
| RISC-V 64 | `riscv64` | VisionFive 2、基于 JH7110 的开发板 | RVA20U64 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-riscv64) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-riscv64-upx) |
| MIPS32 大端 | `mips-softfloat` | 采用 AR9331、QCA953x 的 ath79 路由器 | 32 位，大端 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips-softfloat) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips-softfloat-upx) |
| MIPS32 小端 | `mipsle-softfloat` | 采用 MT7620、MT7621、MT7628 的路由器 | 32 位，小端 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mipsle-softfloat) | [UPX](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mipsle-softfloat-upx) |
| MIPS64 大端 | `mips64-softfloat` | 运行 64 位大端 Linux 的 Cavium Octeon 网关 | 64 位，大端，N64 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips64-softfloat) | [gzip](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips64-softfloat.gz) |
| MIPS64 小端 | `mips64le-softfloat` | 运行 64 位小端 Linux 的龙芯 3A3000 / 3A4000 主机 | 64 位，小端，N64 | [原版](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips64le-softfloat) | [gzip](https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download/cloudflared-linux-mips64le-softfloat.gz) |

- **UPX** 版以 `-upx` 结尾，可直接执行，适合闪存紧张的设备。若启动失败，先试同架构原版。
- **gzip** 版以 `.gz` 结尾，适合节省下载流量。校验后解压，设备上仍需容纳完整程序。
- 需要固定版本时，从[历史发布](https://github.com/jimmypury/cloudflared-embedded-linux/releases)的同一条记录下载程序和校验文件。`2026.12.2-r2` 中的 `-r2` 表示本仓库第二次打包，上游版本仍为 `2026.12.2`。

## 确认设备架构

在设备上运行下面的命令。OpenWrt 还可以查看 `ubus call system board` 输出中的 `target`。

```sh
uname -m
head -n 20 /proc/cpuinfo
od -An -tu1 -j4 -N2 /bin/sh
```

最后一行读取系统 ELF 程序的位数和字节序。若 `/bin/sh` 是脚本，请换成 `/bin/busybox` 等本机二进制文件。

| 输出 | 含义 | MIPS 对应下载项 |
|---|---|---|
| `1 1` | 32 位小端 | mipsle-softfloat |
| `1 2` | 32 位大端 | mips-softfloat |
| `2 1` | 64 位小端 | mips64le-softfloat |
| `2 2` | 64 位大端 | mips64-softfloat |

MIPS 全部使用软浮点。ARM 设备要同时核对系统位数和 CPU 的浮点能力。例如树莓派 4 安装 32 位系统时可选 ARMv7，64 位系统选 ARM64。龙芯设备请区分 `loongarch64` 与早期的 `mips64`。

## 下载并校验 SHA-256

在空目录中操作。以下示例下载 ARMv7 原版。其他设备将 `file` 换成表中下载链接末尾的完整文件名，例如 `cloudflared-linux-loong64.gz`。保留原文件名直到校验完成。

```sh
(
  set -eu
  base='https://github.com/jimmypury/cloudflared-embedded-linux/releases/latest/download'
  file='cloudflared-linux-armv7'
  curl -fL --retry 3 "$base/$file" -o "$file"
  curl -fL --retry 3 "$base/SHA256SUMS" -o SHA256SUMS
  awk -v f="$file" '$2 == f {print; n++} END {exit n != 1}' SHA256SUMS > selected.sha256
  sha256sum -c selected.sha256
)
```

**只有所选文件显示 `OK` 才继续。** 如果校验失败，停止执行，从同一固定版本重新下载。校验文件和程序来自同一发布页，SHA-256 可检测文件损坏，无法独立证明发布者身份。

- 手动下载或 BusyBox 缺少 `-c` 时，执行 `sha256sum 文件名`，与清单中同名文件的 64 位十六进制摘要逐位比较。
- macOS 可用 `shasum -a 256 文件名`，Windows PowerShell 可用 `Get-FileHash -Algorithm SHA256 文件名`。
- 下载了全部 20 个原版和压缩版文件时，在同一目录运行 `sha256sum -c SHA256SUMS`。

校验通过后，若是 gzip 文件，先用 `gzip -dc cloudflared-linux-loong64.gz > cloudflared-linux-loong64` 解压。将选定的可执行文件复制到目标设备，命名为 `cloudflared`，再运行以下命令。

```sh
chmod +x ./cloudflared
./cloudflared --version
```

## 自动发布与复现

每天北京时间 09:17（UTC 01:17）检查 Cloudflare 最新稳定 Release。GitHub 调度可能延迟。也可以在 Actions → Check and release cloudflared → Run workflow 选择 main。已发布相同或更高版本时跳过。仅跟踪最新稳定版，定时任务不补发中间版本。公开仓库连续 60 天无活动时 GitHub 可能暂停定时任务，届时请在 Actions 重新启用。

每版锁定官方提交、源码归档 SHA-256、标签时间（轻量标签使用发布时间）和 go.mod 指定的 Go 补丁版本。工具链摘要取自 go.dev，源码摘要在首次检查时计算。每个架构的两个独立 runner 使用相同输入构建，发布前逐字节比较，并核验 GitHub 草稿附件的摘要。首次获取仍需信任上游，重复构建不能证明上游代码安全。只有发布任务有写权限。校验失败时检查运行日志和草稿，已公开版本不会被覆盖。

### 从源码复现

在 Linux x86-64 上安装 Bash、curl、tar、gzip、xz、file、jq、diffutils 和 coreutils，在仓库根目录执行以下命令。

```bash
# 从相应 Release 下载 build-inputs.json 和 SHA256SUMS 到仓库根目录，检出该版本的 Git 标签
bash build.sh build-inputs.json
(cd dist && sha256sum -c ../SHA256SUMS)
```

只复现一个架构时，从下载表的「构建目标」列选取参数。以下示例校验 ARMv7 原版和 UPX 版，使用 GNU coreutils。

```bash
bash build.sh build-inputs.json armv7
(cd dist && grep -E '  cloudflared-linux-armv7(-upx)?$' ../SHA256SUMS | sha256sum -c -)
```

普通推送或手动运行 Linux MIPS 工作流会用 baseline.json 构建 MIPS32 固定基准版 2026.12.2，通过 expected.sha256 校验后上传 Actions 产物。此基准测试与每日发布分开。直接运行 `bash build.sh` 也使用基准版。

## 构建脚本审查范围

- [minetaro12](https://github.com/minetaro12/cloudflared-mipsle/blob/c1722d20ba0e6cfca9c706081c0fdc53ca4a2bbe/.github/workflows/build.yml) 使用上游标签和 make，未见对源码打补丁。发布依赖 softprops/action-gh-release@v1，标签可移动。
- [dearxjoe](https://github.com/dearxjoe/cloudflared_mipsle_mips/blob/aedcb17af1cc444ad9f90da9c31f74d81384acca/.github/workflows/cloudflared_alist.yml) 使用 go build，部分成品随后由仓库自带的 strip 和 UPX 3.95 处理。这些工具有改写程序的能力，未审计其二进制内容。未据此认定存在篡改。
- 本项目只参考交叉编译参数。Go 发行包及源码归档均在解压前校验 SHA-256。上游标签未签名，首次取值依赖 GitHub 和 Go 官方站。官方项目本身含第三方模块和 replace 规则，保留原样。通过 Go 模块代理下载、校验 go.sum，执行 go mod verify，检查清单未变，随后关闭模块代理编译。本地构建的依赖清单位于 `dist/*.modules`，也可从 Actions 构建产物中查看。Release 附件包含构建参数 `build-inputs.json`，不含模块清单。
- 使用 [UPX 官方 v5.3.1](https://github.com/upx/upx/releases/tag/v5.3.1) 的 `upx-5.3.1-amd64_linux.tar.xz`。解压前核对 GitHub Release 资产 SHA-256 `a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad`。使用 `--lzma --best` 生成独立副本，执行 `upx -t`，再解压并用 `cmp` 与原版逐字节比较。gzip 版使用 `gzip -n -9` 并验证解压结果。发布前校验所有目标的 SHA-256。
- GitHub 官方 Action 固定到提交。仍需信任运行环境、工具链和上游依赖。未逐行审计这些代码。手动更新基准版时核对提交、工具链、各归档哈希、版本字段和工作流产物名，独立重建后再更新 expected.sha256。遇到哈希变化先查明原因。
