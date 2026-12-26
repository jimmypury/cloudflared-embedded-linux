# cloudflared for Linux MIPS32

从 [Cloudflare 官方提交](https://github.com/cloudflare/cloudflared/commit/73fc76dfd2d2af8e9714d0b31fbb81b95e4f40df) 构建 2026.12.2。两版均为静态链接、软件浮点，关闭 CGO。版本信息中的时间固定为上游标签时间，便于复现。没有自动升级源码的定时任务。

## 选文件

在目标设备运行 `od -An -tu1 -j5 -N1 /bin/busybox`，如果没有 BusyBox，换成设备上其他原生 ELF 程序。

| 第 6 字节 | 字节序 | 文件 |
|---|---|---|
| 1 | 小端 | cloudflared-linux-mipsle-softfloat |
| 2 | 大端 | cloudflared-linux-mips-softfloat |

每个架构同时提供原版和文件名以 `-upx` 结尾的压缩版。压缩版可以直接运行，节省约 79% 的文件存储空间，启动时需要解压。若设备无法运行压缩版，请改用对应原版。两种版本共用同一份 Go 模块清单。

仅适用于支持 MIPS32 的 Linux 环境。先检查存储空间和可用内存。解压后在产物目录运行 `sha256sum -c SHA256SUMS`，再与独立保存的 expected.sha256 比对。将选中的文件复制到设备并命名为 cloudflared，运行 `chmod +x cloudflared && ./cloudflared --version`。不要将 Tunnel 令牌写进仓库或 Actions 日志。

## 复现

在 Linux x86-64 上安装 Bash、curl、tar、gzip、xz、file、diffutils 和 coreutils，在仓库根目录执行以下命令。

```bash
bash build.sh
(cd dist && sha256sum -c ../expected.sha256)
```

推送 main 或手动运行 Actions → Linux MIPS。通过校验后从该次运行的 Artifacts 下载。只需 contents: read，不创建 Release。下载的文件可能需要重新设置可执行权限。

## 构建脚本审查范围

- [minetaro12](https://github.com/minetaro12/cloudflared-mipsle/blob/c1722d20ba0e6cfca9c706081c0fdc53ca4a2bbe/.github/workflows/build.yml) 使用上游标签和 make，未见对源码打补丁。发布依赖 softprops/action-gh-release@v1，标签可移动。
- [dearxjoe](https://github.com/dearxjoe/cloudflared_mipsle_mips/blob/aedcb17af1cc444ad9f90da9c31f74d81384acca/.github/workflows/cloudflared_alist.yml) 使用 go build，部分成品随后由仓库自带的 strip 和 UPX 3.95 处理。这些工具有改写程序的能力，未审计其二进制内容。未据此认定存在篡改。
- 本项目只参考交叉编译参数。Go 发行包及源码归档均在解压前校验 SHA-256。上游标签未签名，首次取值依赖 GitHub 和 Go 官方站。官方项目本身含第三方模块和 replace 规则，保留原样。通过 Go 模块代理下载、校验 go.sum，执行 go mod verify，检查清单未变，随后关闭模块代理编译。依赖清单见产物中的 .modules 文件。
- 使用 [UPX 官方 v5.3.1](https://github.com/upx/upx/releases/tag/v5.3.1) 的 `upx-5.3.1-amd64_linux.tar.xz`。解压前核对 GitHub Release 资产 SHA-256 `a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad`。使用 `--lzma --best` 生成独立副本，执行 `upx -t`，再解压并用 `cmp` 与原版逐字节比较。Actions 上传前校验全部四个文件的 SHA-256。
- 两个 GitHub 官方 Action 固定到提交。仍需信任运行环境、工具链和上游依赖。未逐行审计这些代码。更新版本时核对提交、工具链、各归档哈希、版本字段和工作流产物名，独立重建后再更新 expected.sha256。遇到哈希变化先查明原因。
