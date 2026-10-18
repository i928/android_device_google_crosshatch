#
# Copyright (C) 2018-2021 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Kernel
BOARD_KERNEL_IMAGE_NAME := Image.lz4
TARGET_COMPILE_WITH_MSM_KERNEL := true
TARGET_KERNEL_CLANG_VERSION := r614150
TARGET_KERNEL_CLANG_PATH := $(abspath .)/prebuilts/clang/kernel/$(HOST_PREBUILT_TAG)/clang-$(TARGET_KERNEL_CLANG_VERSION)
TARGET_KERNEL_CONFIG := b1c1_defconfig
TARGET_KERNEL_LLVM_BINUTILS := false
# ld.lld for the LTO link (4.9 kernel branch clang23-lld-lto: Clang 23 ships no
# LLVMgold.so for gold). Only LD: LLVM_BINUTILS would also force LLVM=1 LLVM_IAS=1.
TARGET_KERNEL_ADDITIONAL_FLAGS := LD=$(TARGET_KERNEL_CLANG_PATH)/bin/ld.lld
# Same msm-4.14 checkout as sunfish: the b1c1 port is in that line.
TARGET_KERNEL_SOURCE := kernel/google/msm-4.14
# Userspace is built against msm-4.9's UAPI headers: the vendor blobs (camera, codec,
# audio ACDB...) and the ported b1c1 drivers (camera, vidc, audio, legacy ION) keep the
# 4.9 ABI. Built against 4.14 headers, gralloc sized video buffers differently and the
# encoder rejected them (no recording), and audio start was slow.
TARGET_KERNEL_HEADERS_SOURCE := kernel/google/msm-4.9
# LineageOS 24.0 sets only LLVM=1 for the compilers, which msm-4.9 predates: its
# Makefile then falls back to gcc, which the build PATH no longer has, and
# headers_install installs nothing. Name the clang compilers explicitly; LLVM=1
# already picks the same clang for the msm-4.14 kernel build.
TARGET_KERNEL_ADDITIONAL_FLAGS += \
    HOSTCC=$(TARGET_KERNEL_CLANG_PATH)/bin/clang \
    HOSTCXX=$(TARGET_KERNEL_CLANG_PATH)/bin/clang++ \
    CC=$(TARGET_KERNEL_CLANG_PATH)/bin/clang
# msm-4.14: boot.img carries only the sdm845 v2.1 base dtb (the board parts are
# in the dtbo), and dtbo.img is built from dtbo-4.14.cfg (4.9's kernel built its
# own dtbo.img from dtboimg.cfg; 4.14's has no board ids).
TARGET_DTB_LIST_WILDCARD := google/qcom-base/sdm845-v2.1
BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_DTBO_CFG := device/google/crosshatch/dtbo-4.14.cfg
# clk_ignore_unused (bring-up leftover) is gone: it kept unused clocks running in
# suspend (overnight 47 mA; 36 mA without it, same kernel, 2026-11-12).
BOARD_KERNEL_CMDLINE += log_buf_len=8M
TARGET_NEEDS_DTBOIMAGE := true

# Bootanimation: LineageOS' generated 1440-wide animation with the loop (part1) and
# outro (part2) changed from "c" (always played to the end) to "p", so they stop once boot
# is done instead of holding sys.boot_completed (part1 loop 1.4 s, outro ~3.5 s).
# Rename the zip whenever its content changes: vendor/lineage's genrule copies it by
# path from its cmd without declaring it as an input, so only a new path reruns it.
TARGET_BOOTANIMATION := device/google/crosshatch/bootanimation/bootanimation-p1p2.zip

# Partitions
AB_OTA_PARTITIONS += \
    vendor
ifneq ($(PRODUCT_USE_DYNAMIC_PARTITIONS), true)
    BOARD_VENDORIMAGE_PARTITION_SIZE := 805306368
endif
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs

# No GApps reserve: product is EROFS (read-only) and GApps are built in, so
# nothing can be installed into it after the ROM.
WITHOUT_RESERVED_SIZE := true

# SELinux
BOARD_SEPOLICY_DIRS += device/google/crosshatch/sepolicy-lineage/dynamic
BOARD_SEPOLICY_DIRS += device/google/crosshatch/sepolicy-lineage/vendor

# Verified Boot
ifneq (,$(AVB_CUSTOM_KEY_PATH))
BOARD_AVB_ALGORITHM := $(AVB_CUSTOM_ALGORITHM)
BOARD_AVB_KEY_PATH := $(AVB_CUSTOM_KEY_PATH)
endif

ifneq ($(WITH_AVB),true)
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
endif
