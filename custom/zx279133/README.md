# ZX279133 Customizations

Self-contained bundle of all ZX279133/ZX279132 hardware-crypto and ZWRT feed customizations, designed to rebase cleanly onto `coolsnowwolf/lede` with minimal conflict surface.

## Included in this branch (`zx279133-crypto`)

1. `package/libs/openssl/Makefile`
   - Enables global `Options = KTLS` in `/etc/ssl/openssl.cnf` on `CONFIG_TARGET_zte`.
2. `custom/zx279133/`
   - `feeds-patches/xray-core/200-zx279133-sec-aes-gcm.patch`
   - `feeds-patches/mihomo/200-zx279133-sec-aes-gcm.patch`
   - `feeds-patches/sing-box/{zxsec/,sing-box-makefile.patch}` (includes Cronet/Naive `ld.lld` + `with_musl` fix)
   - `sync.sh`: sparse-syncs `luci-app-lumen` and `luci-app-prism` from `fxfall/ZWRT` (`next`) and applies all `feeds/packages` overlays idempotently.

> Note: `259-crypto-zx279133-sec-cached-dst.patch` was removed after upstream `258-crypto-zx279133-ipsec-ktls-opt.patch` (`c6e446b17`) enabled WB cached `/dev/zx279133-sec` arena by default (`sec_cached_arena=1`) and raised `sec_spin_us` to `150`. The overlays above automatically fall back to the single arena (now WB cached by default upstream). The earlier `zte-iptv` `chain-pre` fix (`c37135a9f`) is also already included upstream.

## Daily Upstream Sync (Zero-Conflict Workflow)

```sh
# 1. Sync main LEDE repo (keep master mirroring upstream, rebase custom branch)
git fetch upstream
git checkout master && git merge --ff-only upstream/master
git checkout zx279133-crypto && git rebase upstream/master

# 2. Update feeds cleanly (reset feeds/packages only if upstream updated sing-box/Makefile)
./scripts/feeds update -a
./scripts/feeds install -a

# 3. Re-apply ZWRT apps + ZXSEC overlays
./custom/zx279133/sync.sh

# 4. Push updated branch to your fork
git push -u origin zx279133-crypto --force-with-lease
```
