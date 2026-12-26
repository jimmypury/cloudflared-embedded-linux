#!/usr/bin/env bash
set -euo pipefail
version=$(jq -er .version <<<"$LOCK")
[[ $version =~ ^[0-9]{4}\.[0-9]{1,2}\.[0-9]+$ ]]
bins=(cloudflared-linux-{mips,mipsle}-softfloat{,-upx})
files=("${bins[@]}" SHA256SUMS LICENSE.cloudflared)
for dir in a b; do
  (
    cd "$dir"
    sha256sum cloudflared-linux-{mips,mipsle}-softfloat cloudflared-linux-{mips,mipsle}-softfloat-upx | cmp - SHA256SUMS
  )
done
for file in "${files[@]}"; do cmp "a/$file" "b/$file"; done
cd a
jq . <<<"$LOCK" > build-inputs.json
files+=(build-inputs.json)
sha256sum "${files[@]}"
repo=$GITHUB_REPOSITORY
api="repos/$repo/releases"
title="cloudflared $version · Linux MIPS32"
notes="Cloudflare source: https://github.com/cloudflare/cloudflared/commit/$(jq -r .commit <<<"$LOCK")
Go $(jq -r .go <<<"$LOCK") · UPX 5.3.1 · Linux MIPS/MIPSLE softfloat
Files ending in -upx are compressed. Verify all four binaries with sha256sum -c SHA256SUMS.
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
