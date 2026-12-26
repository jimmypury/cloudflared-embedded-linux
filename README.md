# cloudflared for Linux MIPS32

[下载最新版本](https://github.com/jimmypury/cloudflared-mips-build/releases/latest) · [检查及发布记录](https://github.com/jimmypury/cloudflared-mips-build/actions/workflows/release.yml)

每天北京时间 09:17（UTC 01:17）检查 Cloudflare 最新稳定 Release。GitHub 调度可能延迟。也可以在 Actions → Check and release cloudflared → Run workflow 选择 main。已发布相同或更高版本时跳过。仅跟踪最新稳定版，定时任务不补发中间版本。公开仓库连续 60 天无活动时 GitHub 可能暂停定时任务，届时请在 Actions 重新启用。

每版锁定官方提交、源码归档 SHA-256、标签时间（轻量标签使用发布时间）和 go.mod 指定的 Go 补丁版本。工具链摘要取自 go.dev，源码摘要在首次检查时计算。两个独立 runner 使用相同输入构建，发布前逐字节比较，并核验 GitHub 草稿附件的摘要。首次获取仍需信任上游，重复构建不能证明上游代码安全。只有发布任务有写权限。校验失败时检查运行日志和草稿，已公开版本不会被覆盖。

## 选文件

在目标设备运行 `od -An -tu1 -j5 -N1 /bin/busybox`，如果没有 BusyBox，换成设备上其他原生 ELF 程序。

| 第 6 字节 | 字节序 | 文件 |
|---|---|---|
| 1 | 小端 | cloudflared-linux-mipsle-softfloat |
| 2 | 大端 | cloudflared-linux-mips-softfloat |

每个架构同时提供原版和文件名以 `-upx` 结尾的压缩版。压缩版可以直接运行，节省约 79% 的文件存储空间，启动时需要解压。若设备无法运行压缩版，请改用对应原版。两种版本共用同一份 Go 模块清单。

仅适用于支持 MIPS32 的 Linux 环境。先检查存储空间和可用内存。下载全部四份程序和 SHA256SUMS 后运行 `sha256sum -c SHA256SUMS`。只下载一个程序时用 `sha256sum 文件名` 与对应行比对。将选中的文件复制到设备并命名为 cloudflared，运行 `chmod +x cloudflared && ./cloudflared --version`。不要将 Tunnel 令牌写进仓库或 Actions 日志。

## 复现

在 Linux x86-64 上安装 Bash、curl、tar、gzip、xz、file、jq、diffutils 和 coreutils，在仓库根目录执行以下命令。

```bash
# 从相应 Release 下载 build-inputs.json 和 SHA256SUMS 到仓库根目录，检出该版本的 Git 标签
bash build.sh build-inputs.json
(cd dist && sha256sum -c ../SHA256SUMS)
```

普通推送或手动运行 Linux MIPS 工作流会用 baseline.json 构建固定基准版 2026.12.2，通过 expected.sha256 校验后上传 Actions 产物。此基准测试与每日发布分开。直接运行 `bash build.sh` 也使用基准版。

## 构建脚本审查范围

- [minetaro12](https://github.com/minetaro12/cloudflared-mipsle/blob/c1722d20ba0e6cfca9c706081c0fdc53ca4a2bbe/.github/workflows/build.yml) 使用上游标签和 make，未见对源码打补丁。发布依赖 softprops/action-gh-release@v1，标签可移动。
- [dearxjoe](https://github.com/dearxjoe/cloudflared_mipsle_mips/blob/aedcb17af1cc444ad9f90da9c31f74d81384acca/.github/workflows/cloudflared_alist.yml) 使用 go build，部分成品随后由仓库自带的 strip 和 UPX 3.95 处理。这些工具有改写程序的能力，未审计其二进制内容。未据此认定存在篡改。
- 本项目只参考交叉编译参数。Go 发行包及源码归档均在解压前校验 SHA-256。上游标签未签名，首次取值依赖 GitHub 和 Go 官方站。官方项目本身含第三方模块和 replace 规则，保留原样。通过 Go 模块代理下载、校验 go.sum，执行 go mod verify，检查清单未变，随后关闭模块代理编译。依赖清单见产物中的 .modules 文件。
- 使用 [UPX 官方 v5.3.1](https://github.com/upx/upx/releases/tag/v5.3.1) 的 `upx-5.3.1-amd64_linux.tar.xz`。解压前核对 GitHub Release 资产 SHA-256 `a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad`。使用 `--lzma --best` 生成独立副本，执行 `upx -t`，再解压并用 `cmp` 与原版逐字节比较。Actions 上传前校验全部四个文件的 SHA-256。
- GitHub 官方 Action 固定到提交。仍需信任运行环境、工具链和上游依赖。未逐行审计这些代码。手动更新基准版时核对提交、工具链、各归档哈希、版本字段和工作流产物名，独立重建后再更新 expected.sha256。遇到哈希变化先查明原因。
