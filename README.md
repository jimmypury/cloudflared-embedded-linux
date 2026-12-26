# cloudflared for embedded Linux

[下载最新版本](https://github.com/jimmypury/cloudflared-mips-build/releases/latest) · [检查及发布记录](https://github.com/jimmypury/cloudflared-mips-build/actions/workflows/release.yml)

每天北京时间 09:17（UTC 01:17）检查 Cloudflare 最新稳定 Release。GitHub 调度可能延迟。也可以在 Actions → Check and release cloudflared → Run workflow 选择 main。已发布相同或更高版本时跳过。仅跟踪最新稳定版，定时任务不补发中间版本。公开仓库连续 60 天无活动时 GitHub 可能暂停定时任务，届时请在 Actions 重新启用。

每版锁定官方提交、源码归档 SHA-256、标签时间（轻量标签使用发布时间）和 go.mod 指定的 Go 补丁版本。工具链摘要取自 go.dev，源码摘要在首次检查时计算。每个架构的两个独立 runner 使用相同输入构建，发布前逐字节比较，并核验 GitHub 草稿附件的摘要。首次获取仍需信任上游，重复构建不能证明上游代码安全。只有发布任务有写权限。校验失败时检查运行日志和草稿，已公开版本不会被覆盖。

## 选文件

运行 `uname -m`，同时确认用户空间位数、浮点支持和字节序。文件名前缀为 `cloudflared-linux-`。下表列出原版后缀和对应的压缩格式。均关闭 CGO、静态链接。

| Linux 目标 | 原版后缀 | 压缩格式 |
|---|---|---|
| ARMv5 小端，软件浮点 | armv5 | UPX |
| ARMv6 小端，VFP | armv6 | UPX |
| ARMv7 小端，VFPv3 | armv7 | UPX |
| ARMv8-A 64 位 | arm64 | UPX |
| LoongArch64 新世界 ABI | loong64 | gzip |
| RISC-V 64 位 RVA20U64 | riscv64 | UPX |
| MIPS32 大端 / 小端 | mips-softfloat / mipsle-softfloat | UPX |
| MIPS64 大端 / 小端 | mips64-softfloat / mips64le-softfloat | gzip |

MIPS 均使用软浮点。可用 `od -An -tu1 -j5 -N1 /bin/busybox` 检查本机 ELF 字节序，1 为小端，2 为大端。龙芯需区分 LoongArch 和早期 MIPS CPU。

下载所需文件和同一 Release 的 SHA256SUMS，在有 GNU coreutils 的电脑上执行 `sha256sum -c --ignore-missing SHA256SUMS`，确认选中的文件显示 OK。原版和 `-upx` 版可以直接运行，`.gz` 需先用 `gzip -dk 文件名.gz` 解压。将可执行文件复制到设备并改名为 cloudflared，执行 `chmod +x cloudflared && ./cloudflared --version`。UPX 版若不兼容，请使用原版。

`2026.12.2-r2` 是增加架构后的重新打包版，cloudflared 版本仍为 2026.12.2。后续版本沿用上游版本号。

## 复现

在 Linux x86-64 上安装 Bash、curl、tar、gzip、xz、file、jq、diffutils 和 coreutils，在仓库根目录执行以下命令。

```bash
# 从相应 Release 下载 build-inputs.json 和 SHA256SUMS 到仓库根目录，检出该版本的 Git 标签
bash build.sh build-inputs.json
(cd dist && sha256sum -c ../SHA256SUMS)
```

仅构建单个目标时可执行 `bash build.sh build-inputs.json armv7`，也可换成表中的其他后缀。普通推送或手动运行 Linux MIPS 工作流会用 baseline.json 构建MIPS32 固定基准版 2026.12.2，通过 expected.sha256 校验后上传 Actions 产物。此基准测试与每日发布分开。直接运行 `bash build.sh` 也使用基准版。

## 构建脚本审查范围

- [minetaro12](https://github.com/minetaro12/cloudflared-mipsle/blob/c1722d20ba0e6cfca9c706081c0fdc53ca4a2bbe/.github/workflows/build.yml) 使用上游标签和 make，未见对源码打补丁。发布依赖 softprops/action-gh-release@v1，标签可移动。
- [dearxjoe](https://github.com/dearxjoe/cloudflared_mipsle_mips/blob/aedcb17af1cc444ad9f90da9c31f74d81384acca/.github/workflows/cloudflared_alist.yml) 使用 go build，部分成品随后由仓库自带的 strip 和 UPX 3.95 处理。这些工具有改写程序的能力，未审计其二进制内容。未据此认定存在篡改。
- 本项目只参考交叉编译参数。Go 发行包及源码归档均在解压前校验 SHA-256。上游标签未签名，首次取值依赖 GitHub 和 Go 官方站。官方项目本身含第三方模块和 replace 规则，保留原样。通过 Go 模块代理下载、校验 go.sum，执行 go mod verify，检查清单未变，随后关闭模块代理编译。依赖清单见产物中的 .modules 文件。
- 使用 [UPX 官方 v5.3.1](https://github.com/upx/upx/releases/tag/v5.3.1) 的 `upx-5.3.1-amd64_linux.tar.xz`。解压前核对 GitHub Release 资产 SHA-256 `a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad`。使用 `--lzma --best` 生成独立副本，执行 `upx -t`，再解压并用 `cmp` 与原版逐字节比较。gzip 版使用 `gzip -n -9` 并验证解压结果。发布前校验所有目标的 SHA-256。
- GitHub 官方 Action 固定到提交。仍需信任运行环境、工具链和上游依赖。未逐行审计这些代码。手动更新基准版时核对提交、工具链、各归档哈希、版本字段和工作流产物名，独立重建后再更新 expected.sha256。遇到哈希变化先查明原因。
