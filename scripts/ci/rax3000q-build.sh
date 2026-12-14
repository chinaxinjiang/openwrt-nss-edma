#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

echo "== RAX3000Q NSS build preflight =="
git log -1 --oneline
DTS="target/linux/qualcommax/dts/ipq5000-rax3000q.dts"

if [[ ! -f "$DTS" ]]; then
  echo "ERROR: missing $DTS"
  exit 20
fi

if ! grep -q 'ipq5018-nss.dtsi' "$DTS"; then
  echo "ERROR: RAX DTS does not include ipq5018-nss.dtsi"
  exit 21
fi

if ! grep -Rqs 'Device/cmcc_rax3000q' target/linux/qualcommax/image; then
  echo "ERROR: the DTS alone is insufficient: no Device/cmcc_rax3000q image profile exists."
  echo "Add the RAX3000Q Device definition to target/linux/qualcommax/image/ipq50xx.mk first."
  exit 22
fi

if [[ ! -f .github/ci/ipq50xx/common.config || ! -f .github/ci/ipq50xx/kmods-extra.config ]]; then
  echo "ERROR: this branch lacks the upstream IPQ50xx CI config fragments."
  exit 23
fi

cat .github/ci/ipq50xx/common.config \
    .github/ci/ipq50xx/kmods-extra.config > .config
if [[ -f .github/ci/ipq50xx/256m.config ]]; then
  cat .github/ci/ipq50xx/256m.config >> .config
fi
cat config/rax3000q.config >> .config

echo "== Update and install feeds =="
./scripts/feeds update -a
./scripts/feeds install -a

echo "== Normalize config =="
make defconfig

for symbol in \
  CONFIG_TARGET_qualcommax_ipq50xx=y \
  CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_cmcc_rax3000q=y \
  CONFIG_PACKAGE_nss-tools-dwmac=y \
  CONFIG_PACKAGE_ath11k-firmware-ipq5018=y
do
  if ! grep -qx "$symbol" .config; then
    echo "ERROR: required config was dropped by defconfig: $symbol"
    exit 24
  fi
done

echo "== Download sources =="
make download -j"$(nproc)"
find dl -size -1024c -print -delete

echo "== Compile =="
make -j"$(nproc)" V=s

echo "== Result =="
find bin/targets/qualcommax/ipq50xx -maxdepth 2 -type f -print
