# Linux target names are also used as release filename suffixes.
targets=(mips-softfloat mipsle-softfloat armv5 armv6 armv7 arm64 loong64 riscv64 mips64-softfloat mips64le-softfloat)

configure_target() {
  local t=$1
  bin="cloudflared-linux-$t"
  packed="$bin-upx"
  export GOARCH="${t%-softfloat}"
  case "$t" in
    armv5) export GOARCH=arm GOARM=5,softfloat ;;
    armv6|armv7) export GOARCH=arm GOARM="${t#armv},hardfloat" ;;
    arm64) export GOARM64=v8.0 ;;
    riscv64) export GORISCV64=rva20u64 ;;
    mips-softfloat|mipsle-softfloat) export GOMIPS=softfloat ;;
    mips64-softfloat|mips64le-softfloat) export GOMIPS64=softfloat; packed="$bin.gz" ;;
    loong64) packed="$bin.gz" ;;
    *) echo "Unknown target: $t" >&2; return 1 ;;
  esac
}
