#!/bin/bash
# Download the prebuilt toolchains that the Kleaf/Bazel build needs.
#
# Samsung does not ship them with the source release, so they are fetched from
# android.googlesource.com (branch main-kernel-build-2024). This is ~4 GB and
# only has to be done once. Everything lands in kernel_platform/prebuilts/,
# which is .gitignore'd.
#
# Run from the repository root:  ./scripts/00_fetch_prebuilts.sh
set -e

KP="$(cd "$(dirname "$0")/.." && pwd)/kernel_platform"
BR=main-kernel-build-2024
mkdir -p "$KP/prebuilts"
cd "$KP/prebuilts"

# Gitiles serves any path as a gzipped tar with ?format=TGZ / +archive/....tar.gz
dl() { # <url> <dest-dir>
  local url="$1" dest="$2"
  echo "=== $dest ==="
  mkdir -p "$dest"
  curl -L --fail --retry 3 -o /tmp/pb.tgz "$url"
  tar xzf /tmp/pb.tgz -C "$dest"
  rm -f /tmp/pb.tgz
  echo "  -> $(du -sh "$dest" | cut -f1)"
}

# Root BUILD.bazel / *.bzl / *.bp files of a prebuilt repo. +archive of the
# repo root would pull the whole repo, so fetch the root files one by one.
root_files() { # <repo-url> <dest-dir>
  local repo="$1" dest="$2"
  mkdir -p "$dest"
  local files
  files=$(curl -s --max-time 25 "$repo/+/refs/heads/$BR/" \
    | grep -oE '>[A-Za-z0-9_.-]+<' | tr -d '><' \
    | grep -E '\.(bazel|bzl|bp)$' | sort -u)
  for f in $files; do
    curl -s --fail --max-time 30 "$repo/+/refs/heads/$BR/$f?format=TEXT" \
      | base64 -d > "$dest/$f" && echo "  + $f" || echo "  ! failed: $f"
  done
}

CLANG=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86
BT=https://android.googlesource.com/platform/prebuilts/build-tools
KBT=https://android.googlesource.com/kernel/prebuilts/build-tools
GCC=https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8
NDK=https://android.googlesource.com/toolchain/prebuilts/ndk/r26
JDK=https://android.googlesource.com/platform/prebuilts/jdk/jdk11

# Clang r510928 — the version this kernel is built with
dl "$CLANG/+archive/refs/heads/$BR/clang-r510928.tar.gz" "clang/host/linux-x86/clang-r510928"
dl "$CLANG/+archive/refs/heads/$BR/kleaf.tar.gz"         "clang/host/linux-x86/kleaf"

# Host build tools (python3, bison, flex, ...)
dl "$BT/+archive/refs/heads/$BR/linux-x86.tar.gz"      "build-tools/linux-x86"
dl "$BT/+archive/refs/heads/$BR/path/linux-x86.tar.gz" "build-tools/path/linux-x86"
dl "$BT/+archive/refs/heads/$BR/common.tar.gz"         "build-tools/common"

# Kernel build tools + Bazel 7.1.1
dl "$KBT/+archive/refs/heads/$BR/linux-x86.tar.gz" "kernel-build-tools/linux-x86"
dl "$KBT/+archive/refs/heads/$BR/bazel.tar.gz"     "kernel-build-tools/bazel"

# GCC sysroot and host libs — kernel_platform/build/kernel/build-tools/sysroot
# is a symlink into this tree, so the build fails without it.
dl "$GCC/+archive/refs/heads/$BR/sysroot.tar.gz" \
   "gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8/sysroot"
dl "$GCC/+archive/refs/heads/$BR/lib/gcc/x86_64-linux/4.8.3.tar.gz" \
   "gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8/lib/gcc/x86_64-linux/4.8.3"
dl "$GCC/+archive/refs/heads/$BR/x86_64-linux/lib64.tar.gz" \
   "gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8/x86_64-linux/lib64"

dl "$NDK/+archive/refs/heads/$BR.tar.gz"               "ndk-r26"
dl "$JDK/+archive/refs/heads/$BR/linux-x86.tar.gz"     "jdk/jdk11/linux-x86"

# Bazel resolves these repos through their root BUILD.bazel files.
echo "=== root build files ==="
root_files "$BT"    "build-tools"
root_files "$KBT"   "kernel-build-tools"
root_files "$CLANG" "clang/host/linux-x86"
root_files "$NDK"   "ndk-r26"
root_files "$JDK"   "jdk/jdk11"
root_files "$GCC"   "gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8"

# Kleaf calls plain `python`, which most distributions no longer provide.
if ! command -v python >/dev/null; then
  echo "=== creating /usr/local/bin/python -> prebuilt python3 (needs sudo) ==="
  sudo ln -sfn "$KP/prebuilts/build-tools/path/linux-x86/python3" /usr/local/bin/python
fi

echo
echo "Done. Toolchains:"
du -sh "$KP/prebuilts"/*
