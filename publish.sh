#!/usr/bin/env bash
set -euo pipefail
version=$(jq -er .version <<<"$LOCK")
[[ $version =~ ^[0-9]{4}\.[0-9]{1,2}\.[0-9]+$ ]]
if [[ $version == 2026.12.2 ]]; then version+=-r2; fi
source ../targets.sh
mkdir staging
bins=()
for target in "${targets[@]}"; do
  configure_target "$target"
  for dir in "a-$target" "b-$target"; do
    (cd "$dir" && sha256sum "$bin" "$packed" | cmp - SHA256SUMS)
  done
  for file in "$bin" "$packed" LICENSE.cloudflared; do
    cmp "a-$target/$file" "b-$target/$file"
    cp "a-$target/$file" staging/
  done
  bins+=("$bin" "$packed")
done
cd staging
sha256sum "${bins[@]}" > SHA256SUMS
files=("${bins[@]}" SHA256SUMS LICENSE.cloudflared)
jq . <<<"$LOCK" > build-inputs.json
files+=(build-inputs.json)
sha256sum "${files[@]}"
repo=$GITHUB_REPOSITORY
api="repos/$repo/releases"
title="cloudflared $version · Linux embedded architectures"
notes="Cloudflare source: https://github.com/cloudflare/cloudflared/commit/$(jq -r .commit <<<"$LOCK")
Go $(jq -r .go <<<"$LOCK") · UPX 5.3.1 · ARMv5/v6/v7, ARM64, MIPS32/64 (both byte orders), LoongArch64, RISC-V 64
The -upx files run directly. Decompress .gz files with gzip -dk before use.
Verify downloads with sha256sum -c --ignore-missing SHA256SUMS before decompression.
After verification, set the executable bit with chmod +x.
Build: $GITHUB_SERVER_URL/$repo/actions/runs/$GITHUB_RUN_ID"
# Resume only an automation-owned draft for this exact build commit.
draft=$(gh api "$api?per_page=100" | jq -c --arg v "$version" '.[] | select(.tag_name==$v)')
if [[ -n $draft ]]; then
  jq -e --arg t "$title" --arg sha "$GITHUB_SHA" \
    '.draft and .name==$t and .target_commitish==$sha and .author.login=="github-actions[bot]"' <<<"$draft" >/dev/null
else
  draft=$(gh api "$api" -X POST -f tag_name="$version" -f target_commitish="$GITHUB_SHA" \
    -f name="$title" -f body="$notes" -F draft=true)
fi
id=$(jq -er .id <<<"$draft")
gh release upload "$version" "${files[@]}" --repo "$repo" --clobber
gh api "$api/$id" | jq -er '.assets[] | [.name,.digest] | @tsv' | sort > ../remote
sha256sum "${files[@]}" | awk '{print $2 "\tsha256:" $1}' | sort > ../local
diff -u ../local ../remote
gh api "$api/$id" -X PATCH -F draft=false -f body="$notes" --jq .html_url
