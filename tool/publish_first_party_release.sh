#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: tool/publish_first_party_release.sh <vX.Y.Z> <signed-apk-path>" >&2
  exit 1
fi

tag="$1"
apk_path="$2"
if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Release tag must use vX.Y.Z." >&2
  exit 1
fi
if [[ ! -f "$apk_path" ]]; then
  echo "Signed APK not found: $apk_path" >&2
  exit 1
fi

version="${tag#v}"
package_version_spec="$(sed -n 's/^version: //p' pubspec.yaml)"
package_version="${package_version_spec%%+*}"
build_number="${package_version_spec##*+}"
if [[ "$package_version" != "$version" ]]; then
  echo "Tag $tag does not match pubspec version $package_version." >&2
  exit 1
fi

public_origin="${PUBLIC_ORIGIN:-https://fittin.hammerscholar.net}"
ecs_target="${ECS_TARGET:-wsf@39.103.152.153}"
release_root="${ECS_PUBLIC_RELEASE_ROOT:-/home/wsf/nginx-fittin/public-releases}"
apk_name="fittin-$tag-android.apk"
working_dir="$(mktemp -d -t fittin-release.XXXXXX)"
trap 'rm -rf "$working_dir"' EXIT

cp "$apk_path" "$working_dir/$apk_name"
sha256="$({ shasum -a 256 "$working_dir/$apk_name" 2>/dev/null || sha256sum "$working_dir/$apk_name"; } | awk '{print $1}')"
printf '%s  %s\n' "$sha256" "$apk_name" > "$working_dir/SHA256SUMS"
[[ "$build_number" =~ ^[1-9][0-9]*$ && "$sha256" =~ ^[0-9a-f]{64}$ ]]
sed -e "s/@TAG@/$tag/g" -e "s/@BUILD@/$build_number/g" \
    -e "s/@APK@/$apk_name/g" -e "s/@SHA@/$sha256/g" \
    deploy/android-download.html > "$working_dir/index.html"
printf '%s\n' \
  "{\"version\":\"$version\",\"buildNumber\":$build_number,\"releasePageUrl\":\"$public_origin/releases/$tag/\",\"androidApkUrl\":\"$public_origin/releases/$tag/$apk_name\",\"sha256\":\"$sha256\"}" \
  > "$working_dir/latest.json"

ssh -t "$ecs_target" "mkdir -p '$release_root/$tag'"
scp "$working_dir/$apk_name" "$working_dir/SHA256SUMS" "$working_dir/index.html" \
  "$ecs_target:$release_root/$tag/"

remote_sha256="$(ssh "$ecs_target" "{ sha256sum '$release_root/$tag/$apk_name' 2>/dev/null || shasum -a 256 '$release_root/$tag/$apk_name'; } | awk '{print \$1}'")"
if [[ "$remote_sha256" != "$sha256" ]]; then
  echo "Remote APK checksum does not match the signed artifact." >&2
  exit 1
fi
curl -fsS --max-time 20 "$public_origin/releases/$tag/" >/dev/null
curl -fsSI --max-time 20 "$public_origin/releases/$tag/$apk_name"

# Advance update discovery only after the immutable release assets are public
# and byte-identical. Keep the prior manifest as a rollback point until the
# public latest endpoint confirms the new version.
scp "$working_dir/latest.json" "$ecs_target:$release_root/latest.json.tmp"
ssh "$ecs_target" \
  "if test -f '$release_root/latest.json'; then cp '$release_root/latest.json' '$release_root/latest.json.previous'; fi; mv '$release_root/latest.json.tmp' '$release_root/latest.json'"
if ! curl -fsS --max-time 20 "$public_origin/releases/latest.json" \
  | grep -Fq "\"version\":\"$version\""; then
  ssh "$ecs_target" \
    "if test -f '$release_root/latest.json.previous'; then mv '$release_root/latest.json.previous' '$release_root/latest.json'; fi"
  echo "Latest manifest verification failed; restored the prior manifest." >&2
  exit 1
fi
ssh "$ecs_target" "rm -f '$release_root/latest.json.previous'"
echo "Published first-party Android release $tag."
