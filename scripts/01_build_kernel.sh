#!/bin/bash
# Build the SM-S931B (pa1q, Snapdragon 8 Elite "sun") kernel with KernelSU + SUSFS.
#
# Follows README_Kernel.txt from the Samsung source release, plus the two
# variables that make the kernel version string identical to stock firmware
# S931BXXUCDZIF. Without them stock vendor modules refuse to load (vermagic
# mismatch) and Wi-Fi, audio, camera etc. stop working.
#
# Run from the repository root:  ./scripts/01_build_kernel.sh
# Result: device/qcom/sun-kernel/Image  (plus out/ with modules)
set -o pipefail
cd "$(dirname "$0")/.."

# --- target (README_Kernel.txt: BUILD_TARGET=pa1q_eur_openx) ---
export MODEL=pa1q
export PROJECT_NAME=pa1q
export REGION=eur
export CARRIER=openx
export TARGET_BUILD_VARIANT=user

# --- exact stock version string ---
# 6.6.127-android15-8-p33f4ffe-abogkiS931BXXUCDZIF-4k
export CL_SYNC=p33f4ffe
export BUILD_NUMBER=S931BXXUCDZIF

# --- chipset (README_Kernel.txt) ---
CHIPSET_NAME=sun
KERNEL_VARIANT=perf
export ANDROID_BUILD_TOP=$(pwd)
export TARGET_PRODUCT=gki
export TARGET_BOARD_PLATFORM=${CHIPSET_NAME}
export ANDROID_PRODUCT_OUT=${ANDROID_BUILD_TOP}/out/target/product/${MODEL}
export OUT_DIR=${ANDROID_BUILD_TOP}/out/msm-kernel-${CHIPSET_NAME}-${KERNEL_VARIANT}
mkdir -p "${ANDROID_PRODUCT_OUT}"

# --- use every CPU thread ---
NPROC=$(nproc)
export MAKEFLAGS="-j${NPROC}"
grep -q -- '--jobs' ~/.bazelrc 2>/dev/null || {
  echo "build --jobs=${NPROC}"               >> ~/.bazelrc
  echo "build --local_cpu_resources=${NPROC}" >> ~/.bazelrc
}

echo "=== build started: $(date), ${NPROC} threads ==="
RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh ${CHIPSET_NAME} ${KERNEL_VARIANT}
rc=$?
echo "=== build finished: $(date), exit code ${rc} ==="

if [ $rc -eq 0 ]; then
  echo "Kernel: device/qcom/sun-kernel/Image"
  strings device/qcom/sun-kernel/Image | grep -m1 'Linux version 6.6'
fi
exit $rc
