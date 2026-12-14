# RAX3000Q NSS GitHub Actions remote-build bundle

## Install into your repository

Copy these files into the root of `chinaxinjiang/openwrt-nss-edma`, branch
`c3po-tag-8021q`, preserving their paths:

- `.github/workflows/rax3000q-nss.yml`
- `config/rax3000q.config`
- `scripts/ci/rax3000q-build.sh`

The workflow checks out the same branch and runs a GitHub-hosted Ubuntu build.
It uploads firmware, the final `.config`, source commit and build log as an
Actions artifact.

## Trigger

GitHub repository → Actions → **RAX3000Q NSS remote build** → Run workflow.

A push touching the DTS/image/config paths also triggers a build.

## Important prerequisites

A DTS file alone does not make an installable OpenWrt image. Before the
workflow can pass preflight, the branch must also contain:

1. `target/linux/qualcommax/image/ipq50xx.mk` (or its current equivalent)
   with a `Device/cmcc_rax3000q` definition and the correct `DEVICE_DTS`.
2. The board-specific base-files: network defaults, LED/button handling,
   MAC/calibration extraction and upgrade metadata where required.
3. The correct RAX3000Q Wi-Fi board-data files for both the integrated IPQ5018
   radio and the external QCN6122 radio. The config enables the historical
   `ipq-wifi-cmcc_rax3000qy` package name, but `make defconfig` must retain it.
4. The `nss-tools-dwmac` package built in (`=y`), plus the matching NSS feed
   already specified by this branch's `feeds.conf.default`.
5. The RAX3000Q board must be assigned the 256 MiB/LOW NSS memory profile in
   the companion `kuncy7/nss-packages` feed. A board DTS override alone does
   not register the board in the feed's low-memory profile.

The workflow deliberately fails early if the board DTS or image profile is
missing. It must not manufacture a firmware image for an unregistered board.

## Critical safety note

The current RAX3000Q DTS is still an uncompiled candidate. Its audit identifies
unresolved SoC labels, the exact UNIPHY0 reference clock, GMAC0 physical mode,
QCN6122 calibration/BDF compatibility, and the PCIe1 reset GPIO. Do not flash
an image until those items are resolved, the DTS passes dtc/schema and the
full OpenWrt build succeeds, and the resulting image is tested through a
recoverable boot path.
