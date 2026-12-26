#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
lock=${1:-baseline.json}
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
export GOOS=linux GOMIPS=softfloat CGO_ENABLED=0
cd src
sha256sum go.mod go.sum > ../inputs
for arch in mipsle mips; do
  GOARCH=$arch go list -buildvcs=false -mod=readonly -deps ./cmd/cloudflared >/dev/null
done
go mod verify
sha256sum -c ../inputs
export GOPROXY=off
for arch in mipsle mips; do
  bin="cloudflared-linux-$arch-softfloat"
  GOARCH=$arch go build -mod=readonly -trimpath -buildvcs=false \
    -ldflags="-s -w -X main.Version=$version -X main.BuildTime=$timestamp" \
    -o "$out/$bin" ./cmd/cloudflared
  go version -m "$out/$bin" > "$out/$bin.modules"
  grep -q "GOARCH=$arch$" "$out/$bin.modules"
  grep -q 'GOMIPS=softfloat$' "$out/$bin.modules"
  file "$out/$bin" | grep 'statically linked'
done
sha256sum -c ../inputs
cp LICENSE "$out/LICENSE.cloudflared"
cd "$out"
bins=(cloudflared-linux-{mips,mipsle}-softfloat)
for bin in "${bins[@]}"; do
  "$upx" --lzma --best -o "$work/$bin-upx" "$bin"
  "$upx" -t "$work/$bin-upx"
  "$upx" -d -o "$work/$bin.original" "$work/$bin-upx"
  cmp "$bin" "$work/$bin.original"
  mv "$work/$bin-upx" "$bin-upx"
done
sha256sum "${bins[@]}" "${bins[@]/%/-upx}" > SHA256SUMS
cat SHA256SUMS
wc -c "${bins[@]}" "${bins[@]/%/-upx}"
sha256sum -c SHA256SUMS
