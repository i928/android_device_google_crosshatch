#
# Copyright (C) 2018-2021 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Overlays
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay-lineage

# Add common definitions for Qualcomm
$(call inherit-product, hardware/qcom-caf/common/common.mk)

# AiAi Config
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/allowlist_com.google.android.as.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/allowlist_com.google.android.as.xml

# Carrier Services (RCS): not battery optimized
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/allowlist_com.google.android.ims.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/allowlist_com.google.android.ims.xml

# Camera
PRODUCT_PRODUCT_PROPERTIES += \
    ro.vendor.camera.extensions.package=com.google.android.apps.camera.services \
    ro.vendor.camera.extensions.service=com.google.android.apps.camera.services.extensions.service.PixelExtensions

# Elmyra
PRODUCT_PACKAGES += \
    ElmyraService

# EUICC
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.euicc.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/android.hardware.telephony.euicc.xml

# Google Assistant
PRODUCT_PRODUCT_PROPERTIES += ro.opa.eligible_device=true

# Kernel
# msm-4.14 (k414) has MREMAP_DONTUNMAP, UFFD_USER_MODE_ONLY, UFFD_FEATURE_SIGBUS and
# UFFDIO_*_MODE_MMAP_TRYLOCK; vendor API level 28 would otherwise leave ART on CC.
PRODUCT_ENABLE_UFFD_GC := true

# Lineage Health
include hardware/google/pixel/lineage_health/device.mk

$(call soong_config_set,lineage_health,charging_control_charging_path,/sys/class/power_supply/battery/charge_disable)
$(call soong_config_set,lineage_health,charging_control_charging_enabled,0)
$(call soong_config_set,lineage_health,charging_control_charging_disabled,1)

# LiveDisplay
PRODUCT_PACKAGES += \
    vendor.lineage.livedisplay-service.sdm

$(call soong_config_set_bool,livedisplay_sdm,enable_dm,false)

# Graphics: the sdm845 display stack only provides IMapper 2.x/3.0, which
# libui drops on API 36+ unless built with LEGACY_GRALLOC.
$(call soong_config_set_bool,libui,legacy_gralloc,true)

# Parts
PRODUCT_PACKAGES += \
    GoogleParts

# RCS
PRODUCT_PACKAGES += \
    PresencePolling \
    RcsService

# Build necessary packages for vendor

# CHRE
PRODUCT_PACKAGES += \
    chre_daemon_msm

# Display
$(call soong_config_set,qtidisplay,drmpp,true)

# Identity credential
PRODUCT_PACKAGES += \
    android.hardware.identity_credential.xml

# Telephony
PRODUCT_PACKAGES += \
    qti-telephony-hidl-wrapper \
    qti-telephony-hidl-wrapper-prd \
    qti_telephony_hidl_wrapper.xml \
    qti_telephony_hidl_wrapper_prd.xml \
    qti-telephony-utils \
    qti_telephony_utils.xml

# VNDK FWK detect
PRODUCT_PACKAGES += \
    libvndfwk_detect_jni.qti.vendor

# Properties
TARGET_VENDOR_PROP := $(LOCAL_PATH)/vendor.prop

# Android 17 enforces Treble app labeling for board API 202604 and later. The 2019 vendor partition
# labels Qualcomm and Google platform apps in vendor policy; report those as warnings.
PRODUCT_ENFORCE_SELINUX_TREBLE_LABELING := false

# Updater: OTA feed in github.com/i928/OTA (branch lineage-23.2, Updater API v2
# = JSON list), zips on SourceForge; written and pushed by ~/bin/deploy_ota.sh.
# deploy_ota also puts each 23.2 build on the lineage-22.2 feed in the API v1
# format ({"response": [...]}) the 22.2 Updater parses, so 22.2 phones upgrade
# in place. allow_major_upgrades lets the Updater install a newer major version.
PRODUCT_PRODUCT_PROPERTIES += \
    lineage.updater.uri=https://raw.githubusercontent.com/i928/OTA/lineage-23.2/builds/{device}.json \
    lineage.updater.allow_major_upgrades=true
