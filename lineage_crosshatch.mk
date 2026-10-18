#
# Copyright (C) 2018-2021 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Zip and version names carry the build time (lineage-22.2-YYYYMMDD_HHMMSS-...),
# so several builds on one day are told apart. Must be set before the inherit
# below: vendor/lineage/config/version.mk reads it.
LINEAGE_VERSION_APPEND_TIME_OF_DAY := true

# Inherit some common Lineage stuff.
# CAS: AIDL com.android.hardware.cas APEX instead of HIDL cas@1.2-service.
# Read by build/make/target/product/base_vendor.mk, so it must be set before the inherits.
TARGET_REQUIRES_HIDL_CAS_HAL := false

$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Inherit device configuration
$(call inherit-product, device/google/crosshatch/aosp_crosshatch.mk)

include device/google/crosshatch/crosshatch/device-lineage.mk

# Device identifier. This must come after all inclusions
PRODUCT_BRAND := google
PRODUCT_MODEL := Pixel 3 XL
PRODUCT_NAME := lineage_crosshatch

# Boot animation
TARGET_SCREEN_HEIGHT := 2960
TARGET_SCREEN_WIDTH := 1440

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="crosshatch-user 12 SP1A.210812.016.C2 8618562 release-keys" \
    BuildFingerprint=google/crosshatch/crosshatch:12/SP1A.210812.016.C2/8618562:user/release-keys \
    DeviceProduct=crosshatch

$(call inherit-product, vendor/google/crosshatch/crosshatch-vendor.mk)

# Ship APEXes uncompressed: compressed .capex are unpacked to /data on the first
# boot after every update (~5 s on sunfish). Costs ~150 MB more in super.
PRODUCT_COMPRESSED_APEX := false

# MindTheGapps, baked in: with system_ext and product on EROFS nothing can
# be flashed into them after the ROM. CROSSHATCH_GAPPS picks the set, e.g.
#   CROSSHATCH_GAPPS=none m bacon
#   full  (default) the whole MindTheGapps set
#   mini  MindTheGapps' own reduced set (TARGET_IS_GROUPER): no SetupWizard,
#         GoogleRestore, Wellbeing, Velvet (Google app), Markup, Speech
#         Services or TalkBack -- setup runs without Google's wizard, so no
#         restore from a Google backup during setup
#   none  no Google apps at all (de-Googled build)
CROSSHATCH_GAPPS ?= full
ifeq ($(filter full mini none,$(CROSSHATCH_GAPPS)),)
$(error CROSSHATCH_GAPPS=$(CROSSHATCH_GAPPS): use full, mini or none)
endif
ifneq ($(CROSSHATCH_GAPPS),none)
ifeq ($(CROSSHATCH_GAPPS),mini)
TARGET_IS_GROUPER := true
endif
$(call inherit-product, vendor/gapps/arm64/arm64-vendor.mk)
endif
