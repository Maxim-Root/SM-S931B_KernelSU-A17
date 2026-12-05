#!/bin/bash
# Pack the freshly built Image into boot.img and an Odin AP tarball.
#
# On Galaxy S25 boot.img holds only the kernel (header v4, empty ramdisk);
# the ramdisk lives in init_boot.img, which is left untouched.
#
# Run from the repository root:  ./scripts/02_pack_boot.sh
# Result: out_flash/boot.img, out_flash/boot.img.lz4, out_flash/AP_KernelSU_SM-S931B.tar
set -e
cd "$(dirname "$0")/.."

IMAGE=device/qcom/sun-kernel/Image
OUT=out_flash
MKB=kernel_platform/tools/mkbootimg
[ -f "$IMAGE" ] || { echo "No $IMAGE — run scripts/01_build_kernel.sh first"; exit 1; }
mkdir -p "$OUT"

# mkbootimg.py imports its sibling 'gki' package
export PYTHONPATH="$(pwd)/$MKB"

echo "=== boot.img ==="
# Header values copied from stock S931BXXUCDZIF boot.img
python3 "$MKB/mkbootimg.py" \
  --header_version 4 \
  --os_version 15.0.0 \
  --os_patch_level 2026-09 \
  --kernel "$IMAGE" \
  --cmdline '' \
  --output "$OUT/boot.img"

python3 "$MKB/unpack_bootimg.py" --boot_img "$OUT/boot.img" --out /tmp/verify_boot >/dev/null
strings /tmp/verify_boot/kernel | grep -m1 'Linux version 6.6'

echo "=== Odin AP tarball ==="
cd "$OUT"
lz4 -f -B6 --content-size boot.img boot.img.lz4
tar -H ustar -cf AP_KernelSU_SM-S931B.tar boot.img.lz4
sha256sum boot.img AP_KernelSU_SM-S931B.tar
echo
echo "Flash $OUT/AP_KernelSU_SM-S931B.tar in the AP slot of Odin."
