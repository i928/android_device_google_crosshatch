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
include device/google/crosshatch/crosshatch-kernel.mk
ifeq ($(CROSSHATCH_KERNEL),4.19)
TARGET_KERNEL_CONFIG := vendor/sdm845-perf_defconfig vendor/b1c1.config
else
TARGET_KERNEL_CONFIG := b1c1_defconfig
endif
TARGET_KERNEL_LLVM_BINUTILS := false
# ld.lld for the LTO link (4.9 kernel branch clang23-lld-lto: Clang 23 ships no
# LLVMgold.so for gold). Only LD: LLVM_BINUTILS would also force LLVM=1 LLVM_IAS=1.
TARGET_KERNEL_ADDITIONAL_FLAGS := LD=$(TARGET_KERNEL_CLANG_PATH)/bin/ld.lld

# KernelSU-Next takes its version name from `git describe --tags`, but repo
# sync fetches no tags, so the manager showed v0.0.0. Pin the name.
TARGET_KERNEL_ADDITIONAL_FLAGS += KSU_VERSION_TAG_OVERRIDE=v3.4.1
# Kernel source by CROSSHATCH_KERNEL. Personal builds: msm-4.19 lineage-24.0_pr-b1c1
# or msm-4.14 lineage-24.0_pr_pub_private, both pinning our own KernelSU manager
# (dev.i928.mgr, cert e77745f9). Releases build msm-4.14 lineage-24.0_pr_pub, which
# has no pin, so the kernel accepts the official manager (ksu-official/, cert
# 79e59011); otapub.sh refuses a pinned kernel.
ifeq ($(CROSSHATCH_KERNEL),4.19)
TARGET_KERNEL_SOURCE := kernel/google/msm-4.19
# dtbo overlays are checked against their base dtb at build time
TARGET_KERNEL_ADDITIONAL_FLAGS += \
    DTC_OVERLAY_TEST_EXT=$(abspath .)/prebuilts/misc/linux-x86/libufdt/ufdt_apply_overlay
else
TARGET_KERNEL_SOURCE := kernel/google/msm-4.14
endif

# CROSSHATCH_KERNEL_DEBUG=<variant> builds the kernel with the options of
# $(TARGET_KERNEL_SOURCE)/build.config.bluecross_<variant> (kasan, debug_hang,
# debug_locking, debug_memory, debug_memory_accounting, debug_api,
# debug_kmemleak, no-cfi). Those files are for Google's build/build.sh, which
# the ROM build never reads; kernel-debug/buildconfig2frag.py turns their
# scripts/config options into a fragment in out/, merged after b1c1_defconfig.
# Generated at kati time, so it always matches the kernel branch checked out.
# Most variants turn LTO/CFI off; flash the matching vendor.img (autorun does).
# Debug kernels are slow: never use one for timing.
#   CROSSHATCH_KERNEL_DEBUG=kasan m bootimage vendorimage
ifneq ($(CROSSHATCH_KERNEL_DEBUG),)
CROSSHATCH_KDEBUG_FRAG := $(OUT_DIR)/crosshatch-kernel-debug/$(CROSSHATCH_KERNEL_DEBUG).config
_kdebug := $(shell mkdir -p $(dir $(CROSSHATCH_KDEBUG_FRAG)) && \
    python3 device/google/crosshatch/kernel-debug/buildconfig2frag.py \
    $(TARGET_KERNEL_SOURCE)/build.config.bluecross_$(CROSSHATCH_KERNEL_DEBUG) $(CROSSHATCH_KDEBUG_FRAG))
ifeq ($(filter ok,$(_kdebug)),)
$(error CROSSHATCH_KERNEL_DEBUG=$(CROSSHATCH_KERNEL_DEBUG): $(_kdebug))
endif
# $(warning), not $(info): Soong parses the board config stdout as KEY=value lines
$(warning CROSSHATCH_KERNEL_DEBUG -> kernel fragment $(CROSSHATCH_KDEBUG_FRAG), $(_kdebug))
TARGET_KERNEL_CONFIG_EXT += $(CROSSHATCH_KDEBUG_FRAG)
ifneq ($(CROSSHATCH_KDEBUG_SURVEY),0)
TARGET_KERNEL_CONFIG_EXT += device/google/crosshatch/kernel-debug/survey.config
endif
ifneq ($(filter kasan,$(CROSSHATCH_KERNEL_DEBUG)),)
TARGET_KERNEL_CONFIG_EXT += device/google/crosshatch/kernel-debug/kasan-nokfence.config
endif
ifeq ($(CROSSHATCH_KERNEL_DEBUG),debug_api)
# arm64 preallocates 4096 DMA-API entries; they run out ~17 s into boot and
# DMA-API debugging then turns itself off.
BOARD_KERNEL_CMDLINE += dma_debug_entries=262144
endif
endif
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
    CC="$(CCACHE_BIN) $(TARGET_KERNEL_CLANG_PATH)/bin/clang"
# CC keeps ccache in front: this CC= replaces kernel.mk's own CC="ccache clang",
# so without it every kernel build of this device compiled from scratch.
# CCACHE_BIN is empty without USE_CCACHE, leaving plain clang.
# msm-4.14: boot.img carries only the sdm845 v2.1 base dtb (the board parts are
# in the dtbo), and dtbo.img is built from dtbo-4.14.cfg (4.9's kernel built its
# own dtbo.img from dtboimg.cfg; 4.14's has no board ids).
# msm-4.19 builds one sdm845 v2.1 base dtb for b1c1 (google/sdm845-v2.1-b1c1);
# the same dtbo-4.14.cfg names its b1/c1 overlays.
ifeq ($(CROSSHATCH_KERNEL),4.19)
TARGET_DTB_LIST_WILDCARD := google/sdm845-v2.1-b1c1
else
TARGET_DTB_LIST_WILDCARD := google/qcom-base/sdm845-v2.1
endif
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
# prebuilts/extra-apps is untracked local content (see device.mk); skip its
# sepolicy when a freshly synced tree does not have it. Its file_contexts labels
# /product/app, so it belongs to the product policy: Android 17's Treble
# labeling check rejects vendor file_contexts that label platform partitions.
ifneq ($(wildcard device/google/crosshatch/prebuilts/extra-apps/sepolicy/file_contexts),)
PRODUCT_PRIVATE_SEPOLICY_DIRS += device/google/crosshatch/prebuilts/extra-apps/sepolicy
endif

# Verified Boot
ifneq (,$(AVB_CUSTOM_KEY_PATH))
BOARD_AVB_ALGORITHM := $(AVB_CUSTOM_ALGORITHM)
BOARD_AVB_KEY_PATH := $(AVB_CUSTOM_KEY_PATH)
endif

ifneq ($(WITH_AVB),true)
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
endif

# libksud.so is shipped via PRODUCT_COPY_FILES in device.mk (see comment
# there for why) -- this flag is what actually permits an ELF binary
# through that mechanism; it's board-scoped and silently ignored if set
# from a product .mk like device.mk instead.
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# PRODUCT_COPY_FILES's copy-one-file rule uses plain `cp` (no -p), which
# drops the source file's executable bit regardless of what it was --
# confirmed on-device: file lands as -rw-r--r-- even though the source in
# this tree is -rwxr-xr-x, and the app execs this file directly as a
# subprocess. Force it via a separate stamp file (referencing $(PRODUCT_OUT)
# as a rule prerequisite from device.mk hits a "||PRODUCT-PATH-PH||"
# placeholder-substitution bug -- PRODUCT_OUT isn't fully resolved yet at
# product-config-parse time; BoardConfigLineage.mk runs later and is fine).
# Same condition as the libksud.so PRODUCT_COPY_FILES in device.mk: without
# the app there is no copied file, so no rule may depend on it.
# Board config cannot see device.mk's app list, so repeat its decision: the app
# ships unless a release build past the transition leaves it out of release.txt.
CROSSHATCH_KSU_APP := $(wildcard device/google/crosshatch/prebuilts/extra-apps/prebuilt/KernelSUNext.apk)
ifeq ($(CROSSHATCH_RELEASE)$(or $(CROSSHATCH_RELEASE_TRANSITION),1),10)
ifeq ($(filter KernelSUNext,$(shell sed -e 's/#.*//' device/google/crosshatch/release.txt 2>/dev/null)),)
CROSSHATCH_KSU_APP :=
endif
endif
ifneq ($(CROSSHATCH_KSU_APP),)
libksud_chmod_stamp := $(OUT_DIR)/libksud_chmod.stamp
$(libksud_chmod_stamp): $(PRODUCT_OUT)/$(TARGET_COPY_OUT_PRODUCT)/app/KernelSUNext/lib/arm64/libksud.so
	chmod 755 $<
	touch $@
endif
droidcore: $(libksud_chmod_stamp)
