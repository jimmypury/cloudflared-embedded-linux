#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out="$PWD/dist"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out" "$work/src"
cd "$work"
commit=73fc76dfd2d2af8e9714d0b31fbb81b95e4f40df
fetch() {
  curl -fsSL --proto '=https' --retry 3 "$1" -o "$2"
  echo "$3  $2" | sha256sum -c -
}
fetch https://dl.google.com/go/go1.27.5.linux-amd64.tar.gz go.tgz 174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
fetch "https://codeload.github.com/cloudflare/cloudflared/tar.gz/$commit" src.tgz 27867a1032400efa3df42efdece0f86f1f46302066054501a1b4f7944e6e817a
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
    -ldflags='-s -w -X main.Version=2026.12.2 -X main.BuildTime=2026-12-17T13:15:26Z' \
    -o "$out/$bin" ./cmd/cloudflared
  go version -m "$out/$bin" > "$out/$bin.modules"
  grep -q "GOARCH=$arch$" "$out/$bin.modules"
  grep -q 'GOMIPS=softfloat$' "$out/$bin.modules"
  file "$out/$bin" | grep 'statically linked'
done
sha256sum -c ../inputs
cp LICENSE "$out/LICENSE.cloudflared"
cd "$out"
sha256sum cloudflared-linux-{mips,mipsle}-softfloat > SHA256SUMS
sha256sum -c SHA256SUMS
