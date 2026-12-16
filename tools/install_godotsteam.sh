#!/usr/bin/env bash
# GodotSteam GDExtension을 tools/godotsteam.lock에 고정한 버전·SHA-256으로 내려받아 addons/godotsteam/에 설치한다.
# Steamworks 재배포 파일이 들어 있으므로 저장소에는 커밋하지 않는다(.gitignore, docs/STEAM.md).
# 사용법: tools/install_godotsteam.sh           잠금 파일의 SHA-256과 일치할 때만 설치
#         tools/install_godotsteam.sh --pin     잠금 파일의 sha256이 비어 있을 때 한 번: 받은 파일의 해시를 기록하고 설치
#         tools/install_godotsteam.sh --remove  addons/godotsteam/ 삭제
# macOS 기본 bash(3.2)와 curl·unzip·shasum으로 동작한다.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
	echo "Usage: $0 [--pin | --remove]"
	exit 2
}

[ "$#" -le 1 ] || usage
mode=install
case "${1:-}" in
	"") ;;
	--pin) mode=pin ;;
	--remove) mode=remove ;;
	*) usage ;;
esac

if [ "$mode" = remove ]; then
	rm -rf addons/godotsteam
	echo "Removed addons/godotsteam. Run the editor import once to refresh .godot/extension_list.cfg."
	exit 0
fi

LOCK=tools/godotsteam.lock
read_lock() {
	sed -n "s/^$1=//p" "$LOCK" | head -n 1 | tr -d '[:space:]'
}
version="$(read_lock version)"
url="$(read_lock url)"
expected="$(read_lock sha256)"
case "$url" in
	https://codeberg.org/godotsteam/godotsteam/releases/download/*.zip) ;;
	*) echo "FAIL: $LOCK url must be an official Codeberg GodotSteam release zip."; exit 1 ;;
esac
if [ -z "$version" ]; then
	echo "FAIL: $LOCK has no version."
	exit 1
fi
if [ "$mode" = install ] && [ -z "$expected" ]; then
	echo "FAIL: $LOCK has no sha256 yet. On a trusted machine run '$0 --pin' once, then commit $LOCK."
	exit 1
fi
if [ "$mode" = pin ] && [ -n "$expected" ]; then
	echo "FAIL: $LOCK already pins sha256=$expected. Clear it first if you are changing the version."
	exit 1
fi

sha256_of() {
	if command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1" | cut -d ' ' -f 1
	else
		sha256sum "$1" | cut -d ' ' -f 1
	fi
}

mkdir -p build/godotsteam
archive="build/godotsteam/$(basename "$url")"
if [ ! -f "$archive" ]; then
	echo "Downloading GodotSteam $version from $url"
	curl -fL --retry 2 -o "$archive.part" "$url"
	mv "$archive.part" "$archive"
fi
actual="$(sha256_of "$archive")"
if [ "$mode" = install ] && [ "$actual" != "$expected" ]; then
	rm -f "$archive"
	echo "FAIL: SHA-256 mismatch for $(basename "$url"): expected $expected, got $actual. The download was deleted."
	exit 1
fi

# 압축 안 경로가 절대 경로이거나 상위 폴더(..)로 나가면 설치하지 않는다.
listing="$(unzip -Z1 "$archive")"
if grep -qE '^/|(^|/)\.\.(/|$)' <<< "$listing"; then
	rm -f "$archive"
	echo "FAIL: $(basename "$url") contains unsafe paths. The download was deleted."
	exit 1
fi
rm -rf build/godotsteam/staging
mkdir -p build/godotsteam/staging
unzip -q "$archive" -d build/godotsteam/staging
manifest="$(find build/godotsteam/staging -maxdepth 4 -name '*.gdextension' -type f)"
if [ "$(printf '%s\n' "$manifest" | grep -c .)" -ne 1 ] || [ "$(basename "$(dirname "$manifest")")" != godotsteam ]; then
	echo "FAIL: expected one .gdextension file inside a godotsteam folder. Archive contents:"
	sed -n '1,20p' <<< "$listing"
	exit 1
fi
if [ "$mode" = pin ]; then
	awk -v hash="$actual" '/^sha256=/ { print "sha256=" hash; next } { print }' "$LOCK" > "$LOCK.tmp"
	mv "$LOCK.tmp" "$LOCK"
	echo "Pinned sha256=$actual in $LOCK. Commit this file."
fi
rm -rf addons/godotsteam
mkdir -p addons
mv "$(dirname "$manifest")" addons/godotsteam
rm -rf build/godotsteam/staging
printf 'version=%s\nsha256=%s\nsource=%s\ninstalled=%s\n' "$version" "$actual" "$url" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > addons/godotsteam/.template-install
echo "Installed GodotSteam $version in addons/godotsteam (sha256 $actual)."
echo "Next: open the project in Godot 4.7.2 once (or run 'godot --headless --path . --editor --import --quit') so the extension is registered."
