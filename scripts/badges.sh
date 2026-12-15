#!/usr/bin/env bash
# Writes shields.io endpoint JSON files into $1. Needs gh, jq and GH_TOKEN.
# A failed or non-numeric query aborts before its file is written, keeping the last good JSON.
set -euo pipefail

OUT="${1:?usage: badges.sh <output-dir>}"
mkdir -p "$OUT"

badge() { jq -n --arg l "$2" --arg m "$3" '{schemaVersion:1,label:$l,message:$m,color:"0969da",labelColor:"30363d"}' > "$OUT/$1.json"; }

num() { [[ "$1" =~ ^[0-9]+$ ]] || { echo "non-numeric value for $2: '$1'" >&2; exit 1; }; }

commits=$(gh api 'repos/Cosmian/kms/contributors?per_page=100' --jq '.[]|select(.login=="Manuthor").contributions')
num "$commits" kms-commits
merged=$(gh api 'search/issues?q=author:Manuthor+org:Cosmian+type:pr+is:merged&per_page=1' --jq .total_count)
num "$merged" merged-prs
reviews=$(gh api 'search/issues?q=reviewed-by:Manuthor+org:Cosmian+type:pr+-author:Manuthor&per_page=1' --jq .total_count)
num "$reviews" reviews

repos=0
while read -r r; do
  n=$(gh api "repos/Cosmian/$r/commits?author=Manuthor&per_page=1" --jq length) || { echo "commits query failed for $r" >&2; exit 1; }
  num "$n" "repo $r"
  if [ "$n" -gt 0 ]; then repos=$((repos + 1)); fi
done < <(gh repo list Cosmian --source --limit 500 --json name,isEmpty -q '.[]|select(.isEmpty|not).name')
[ "$repos" -gt 0 ] || { echo "repos count is 0" >&2; exit 1; }

badge kms-commits "Cosmian/kms commits" "$commits"
badge merged-prs "merged PRs · Cosmian" "$merged"
badge reviews "PRs reviewed · Cosmian" "$reviews"
badge repos "Cosmian repos" "$repos"
