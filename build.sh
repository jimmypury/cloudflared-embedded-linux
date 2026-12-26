#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ./targets.sh
lock=${1:-baseline.json}
if [[ $# -gt 1 ]]; then targets=("${@:2}"); fi
version=$(jq -er .version "$lock")
commit=$(jq -er .commit "$lock")
timestamp=$(jq -er .time "$lock")
go_version=$(jq -er .go "$lock")
go_hash=$(jq -er .go_sha256 "$lock")
src_hash=$(jq -er .source_sha256 "$lock")
[[ $version =~ ^[0-9]{4}\.[0-9]{1,2}\.[0-9]+$ && $commit =~ ^[a-f0-9]{40}$ ]]
[[ $timestamp =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]
[[ $go_version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ $go_hash =~ ^[a-f0-9]{64}$ && $src_hash =~ ^[a-f0-9]{64}$ ]]
out="$PWD/dist"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out" "$work/src"
cd "$work"
fetch() {
  curl -fsSL --proto '=https' --retry 3 "$1" -o "$2"
  echo "$3  $2" | sha256sum -c -
}
fetch "https://dl.google.com/go/go$go_version.linux-amd64.tar.gz" go.tgz "$go_hash"
fetch "https://codeload.github.com/cloudflare/cloudflared/tar.gz/$commit" src.tgz "$src_hash"
upx_dir=upx-5.3.1-amd64_linux
fetch "https://github.com/upx/upx/releases/download/v5.3.1/$upx_dir.tar.xz" upx.tar.xz \
  a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad
tar xJf upx.tar.xz "$upx_dir/upx"
upx="$work/$upx_dir/upx"
unset UPX
tar xzf go.tgz
tar xzf src.tgz -C src --strip-components=1
export PATH="$work/go/bin:$PATH" GOROOT="$work/go" GOENV=off GOTOOLCHAIN=local GOWORK=off GOFLAGS=-modcacherw
export GOPATH="$work/modules" GOMODCACHE="$work/modules/pkg/mod" GOPROXY=https://proxy.golang.org GOSUMDB=sum.golang.org
export GOOS=linux CGO_ENABLED=0
cd src
sha256sum go.mod go.sum > ../inputs
for target in "${targets[@]}"; do
  configure_target "$target"
  go list -buildvcs=false -mod=readonly -deps ./cmd/cloudflared >/dev/null
done
go mod verify
sha256sum -c ../inputs
export GOPROXY=off
files=()
for target in "${targets[@]}"; do
  configure_target "$target"
  go build -mod=readonly -trimpath -buildvcs=false \
    -ldflags="-s -w -X main.Version=$version -X main.BuildTime=$timestamp" \
    -o "$out/$bin" ./cmd/cloudflared
  go version -m "$out/$bin" > "$out/$bin.modules"
  grep -q "GOARCH=$GOARCH$" "$out/$bin.modules"
  file "$out/$bin" | grep 'statically linked'
  case "$GOARCH" in
    mips|mipsle) grep -q 'GOMIPS=softfloat$' "$out/$bin.modules" ;;
    mips64|mips64le) grep -q 'GOMIPS64=softfloat$' "$out/$bin.modules" ;;
    arm) grep -q "GOARM=$GOARM$" "$out/$bin.modules" ;;
  esac
  if [[ $packed == *.gz ]]; then
    gzip -n -9 -c "$out/$bin" > "$work/$packed"
    gzip -dc "$work/$packed" | cmp "$out/$bin" -
  else
    "$upx" --lzma --best -o "$work/$packed" "$out/$bin"
    "$upx" -t "$work/$packed"
    "$upx" -d -o "$work/$bin.original" "$work/$packed"
    cmp "$out/$bin" "$work/$bin.original"
  fi
  mv "$work/$packed" "$out/$packed"
  files+=("$bin" "$packed")
done
sha256sum -c ../inputs
cp LICENSE "$out/LICENSE.cloudflared"
cd "$out"
sha256sum "${files[@]}" > SHA256SUMS
cat SHA256SUMS
wc -c "${files[@]}"
sha256sum -c SHA256SUMS
