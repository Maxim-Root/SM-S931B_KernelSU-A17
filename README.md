<div align="center">

<img src=".github/kernelsu-logo.svg" width="96" height="96" alt="KernelSU logo">

# KernelSU for Galaxy S25

Stock **SM-S931B** kernel with **KernelSU** root and **SUSFS** root hiding, built from the official Samsung Open Source release.

![kernel](https://img.shields.io/badge/kernel-6.6.127-0a7bd1)
![android](https://img.shields.io/badge/Android-17%20%C2%B7%20One%20UI%209.0-2e9e4f)
![kernelsu](https://img.shields.io/badge/KernelSU-32748-7a52c7)
![susfs](https://img.shields.io/badge/SUSFS-v2.4.0-d47b17)
![firmware](https://img.shields.io/badge/firmware-S931BXXUCDZIF-5a6472)
![knox](https://img.shields.io/badge/Knox-tripped-c6403a)

</div>

| | |
|---|---|
| **Device** | Samsung Galaxy S25 — `SM-S931B` (`pa1q`) |
| **Platform** | Snapdragon 8 Elite — `sun` |
| **Kernel version** | `6.6.127-android15-8-p33f4ffe-abogkiS931BXXUCDZIF-4k` |
| **Android / One UI** | Android 17 (SDK 37) · One UI 9.0 · security patch 2026-09-05 |
| **Root** | [KernelSU](https://github.com/tiann/KernelSU) `v3.3.1-68-g3435170b` (KSU_VERSION 32748) |
| **Root hiding** | [SUSFS](https://gitlab.com/simonpunk/susfs4ksu) v2.4.0 |
| **Built for** | firmware **S931BXXUCDZIF** only |

> [!CAUTION]
> **Flashing this kernel trips Knox permanently.** Samsung Pay, Secure Folder,
> Samsung Health and Samsung Wallet stop working and never come back, even after
> you return to the stock kernel. The bootloader must be unlocked, which also
> wipes the device. Proceed only if you understand this. You do it at your own risk.

---

## Branches

| Branch | Contents |
|--------|----------|
| [`official`](../../tree/official) | Unmodified Samsung source from `SM-S931B_17_Opensource.zip`. Also tagged [`official`](../../releases/tag/official). |
| [`kernelsu`](../../tree/kernelsu) | The same source with KernelSU + SUSFS integrated. This branch. |

The difference between the two branches is four source commits plus this README
and the build scripts — nothing else is touched. [Compare them here.](../../compare/official...kernelsu)

## What is changed

This is meant to be a **stock kernel that only adds root and root hiding**. The
only Samsung options changed are the ones that actively block root:

1. **Add KernelSU** (`tiann/KernelSU@3435170b`) into `common/drivers/kernelsu`.
2. **Add SUSFS v2.4.0** (`simonpunk/susfs4ksu`, branch `gki-android15-6.6`) to hide root.
3. **Disable Samsung kernel protections** in `gki_sec_defconfig` and `sun_perf.config`:
   `CONFIG_UH`, `CONFIG_RKP`, `CONFIG_KDP`, `CONFIG_FIVE`, `CONFIG_PROCA`,
   `CONFIG_SECURITY_DEFEX`. UH/RKP/KDP make `struct cred` read-only (so a process
   can never gain root) and DEFEX kills processes that do; they must be off.
4. **Relax the Kleaf KMI checks** (`kmi_symbol_list_strict_mode`, `trim_nonlisted_kmi`,
   `protected_exports_list`) so the extra KernelSU/SUSFS symbols build and the stock
   vendor modules still load.

Nothing else — no feature changes, no governor tweaks, no extra drivers.

## Flashing (Odin)

You need the stock firmware S931BXXUCDZIF already installed and an **unlocked bootloader**.

1. Download `AP_KernelSU_SM-S931B_S931BXXUCDZIF.tar` and the manager
   `KernelSU_*.apk` from the [latest release](../../releases/latest).
2. Reboot into **Download mode** (Volume Down + Volume Up, plug in USB).
3. In [Odin](https://odindownload.com/), put the `AP` tar into the **AP** slot. Leave BL/CP/CSC empty.
4. Press **Start**. When Odin shows `PASS!` the phone reboots by itself.
5. Install the manager APK and open it — it should show *Working*, kernel `6.6.127`.

> Flashing only `boot.img` keeps the rest of the system stock. It does **not** wipe
> data by itself, but unlocking the bootloader (a prerequisite) already did.

## Granting root

In the KernelSU manager the **Superuser** and **Modules** tabs only appear when the
manager's version matches the kernel. Use the APK from the release on this repo
(versionCode **32748**) — a newer or older manager from elsewhere will hide those tabs.

## Reverting to stock

Flash `AP_stock_SM-S931B_S931BXXUCDZIF.tar` (also in the release) the same way, or
re-flash the stock firmware with Odin. Knox stays tripped — that part cannot be undone.

## Building from source

~4 GB of toolchains and a Linux host (tested on WSL2 Ubuntu). From the `kernelsu` branch:

```bash
git clone -b kernelsu https://github.com/Maxim-Root/SM-S931B_KernelSU-A17.git
cd SM-S931B_KernelSU-A17
./scripts/00_fetch_prebuilts.sh   # download Clang/GCC/Bazel/NDK/JDK (~4 GB, once)
./scripts/01_build_kernel.sh      # build Image + modules (uses all CPU threads)
./scripts/02_pack_boot.sh         # pack boot.img + Odin AP tarball
```

The build pins the kernel version to the stock string via `CL_SYNC` and
`BUILD_NUMBER` (see `scripts/01_build_kernel.sh`) so stock vendor modules load.

## Credits & license

- Kernel source: Samsung Open Source Release Center, GPL-2.0.
- [KernelSU](https://github.com/tiann/KernelSU) by tiann, GPL-2.0.
- [SUSFS](https://gitlab.com/simonpunk/susfs4ksu) by simonpunk, GPL-2.0.

Released under **GPL-2.0**, the same license as the Linux kernel. No warranty.
