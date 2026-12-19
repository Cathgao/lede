#!/usr/bin/env bash
set -euo pipefail

# Idempotently sync ZWRT apps (luci-app-lumen, luci-app-prism) into a local
# sparse-checked-out feed and apply ZX279133 /dev/zx279133-sec overlays to
# xray-core, mihomo, and sing-box under feeds/packages.
#
# Run after `./scripts/feeds update -a` so upstream feed updates never conflict.

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUNDLE_DIR="$REPO_ROOT/custom/zx279133"
ZWRT_SRC="$REPO_ROOT/feeds/.zwrt-src"

echo "[1/4] Syncing fxfall/ZWRT (next) sparse feed..."
if [ ! -d "$ZWRT_SRC/.git" ]; then
	mkdir -p "$REPO_ROOT/feeds"
	git clone --depth=1 --filter=blob:none --no-checkout -b next \
		https://github.com/fxfall/ZWRT.git "$ZWRT_SRC"
	git -C "$ZWRT_SRC" sparse-checkout init --cone
	git -C "$ZWRT_SRC" sparse-checkout set \
		package/fxfall/luci-app-lumen \
		package/fxfall/luci-app-prism
	git -C "$ZWRT_SRC" checkout next
else
	git -C "$ZWRT_SRC" pull --ff-only
fi

echo "[2/4] Ensuring zwrt feed in feeds.conf..."
if [ ! -f "$REPO_ROOT/feeds.conf" ]; then
	cp "$REPO_ROOT/feeds.conf.default" "$REPO_ROOT/feeds.conf"
fi
FEED_LINE="src-link zwrt $ZWRT_SRC/package/fxfall"
if ! grep -qxF "$FEED_LINE" "$REPO_ROOT/feeds.conf"; then
	printf '%s\n' "$FEED_LINE" >> "$REPO_ROOT/feeds.conf"
fi

echo "[3/4] Updating & installing zwrt feed..."
"$REPO_ROOT/scripts/feeds" update zwrt
"$REPO_ROOT/scripts/feeds" install -a -p zwrt

echo "[4/4] Applying ZX279133 ZXSEC overlays to feeds/packages..."
if [ -d "$REPO_ROOT/feeds/packages/net/xray-core/patches" ]; then
	cp -f "$BUNDLE_DIR/feeds-patches/xray-core/200-zx279133-sec-aes-gcm.patch" \
		"$REPO_ROOT/feeds/packages/net/xray-core/patches/"
fi
if [ -d "$REPO_ROOT/feeds/packages/net/mihomo/patches" ]; then
	cp -f "$BUNDLE_DIR/feeds-patches/mihomo/200-zx279133-sec-aes-gcm.patch" \
		"$REPO_ROOT/feeds/packages/net/mihomo/patches/"
fi
if [ -d "$REPO_ROOT/feeds/packages/net/sing-box" ]; then
	rm -rf "$REPO_ROOT/feeds/packages/net/sing-box/zxsec"
	cp -a "$BUNDLE_DIR/feeds-patches/sing-box/zxsec" \
		"$REPO_ROOT/feeds/packages/net/sing-box/zxsec"
	SB_PATCH="$BUNDLE_DIR/feeds-patches/sing-box/sing-box-makefile.patch"
	if git -C "$REPO_ROOT/feeds/packages" apply --reverse --check "$SB_PATCH" 2>/dev/null; then
		echo "  sing-box/Makefile patch already applied."
	else
		git -C "$REPO_ROOT/feeds/packages" apply --check "$SB_PATCH"
		git -C "$REPO_ROOT/feeds/packages" apply "$SB_PATCH"
		echo "  sing-box/Makefile patch applied."
	fi
fi

echo "Done! All ZX279133 customizations are in place."
