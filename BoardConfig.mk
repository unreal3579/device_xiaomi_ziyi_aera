#
# Copyright 2017 The Android Open Source Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# This contains the module build definitions for the hardware-specific
# components for this device.
#
# As much as possible, those components should be built unconditionally,
# with device-specific names to avoid collisions, to avoid device-specific
# bitrot and build breakages. Building a component unconditionally does
# *not* include it on all devices, so it is safe even with hardware-specific
# components.

# Inherit from common
-include $(COMMON_PATH)/BoardConfigCommon.mk

# Recovery
TARGET_OTA_ASSERT_DEVICE := ziyi

# Vibrator
FIXED_HAPTICS := 1
ifeq ($(FIXED_HAPTICS),1)
  AERA_SUPPORT_INPUT_AIDL_HAPTICS := true
  AERA_SUPPORT_INPUT_AIDL_HAPTICS_FIX_OFF := true
  AERA_SUPPORT_INPUT_AIDL_HAPTICS_FQNAME := "IVibrator/default"
else
   AERA_NO_HAPTICS := true
endif

TARGET_RECOVERY_DEVICE_MODULES += libexpat
RECOVERY_LIBRARY_SOURCE_FILES += $(TARGET_OUT_SHARED_LIBRARIES)/libexpat.so

# default brightness
AERA_DEFAULT_BRIGHTNESS := 1023

# max brightness
AERA_MAX_BRIGHTNESS := 3071

# enable screen blanking (disable this if some touch panels misbehave)
AERA_NO_SCREEN_BLANK := true

# device-specific system/vendor props
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# device-specific fstab
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab

# kernel
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel

# custom cpu temperature path
AERA_CUSTOM_CPU_TEMP_PATH := /sys/class/thermal/thermal_zone46/temp

# Kernel 5.10 and 6.6: the sm84xx-common list, plus qseecom_dlkm, which
# qseecomd needs for decryption on 6.6 and which only lives on vendor_dlkm,
# and the 6.6 charger module name. Names a kernel does not have are skipped.
AERA_LOAD_VENDOR_MODULES := "adsp_loader_dlkm.ko rproc_qcom_common.ko q6_dlkm.ko qcom_q6v5.ko \
qcom_q6v5_pas.ko qcom_esoc.ko qcom_sysmon.ko goodix_core.ko goodix_fod.ko \
goodix_health.ko focaltech_fts.ko aw882xx_dlkm.ko leds-qpnp-vibrator-ldo.ko \
qti_battery_charger_main.ko xiaomi_touch.ko hwmon.ko cnss_prealloc.ko cnss_utils.ko \
cnss_nl.ko mi_cnss_statistic.ko wlan_firmware_service.ko pdr_interface.ko hdmi_dlkm.ko \
qseecom-mod.ko synaptics_tcm_core_module.ko qcom_smd.ko qcom_glink_smem.ko qcom_glink.ko \
qpnp_pbs.ko qcom-hv-haptics.ko swr_dlkm.ko swr_haptics_dlkm.ko fts_touch_spi.ko msm_kgsl.ko \
qmi_helpers.ko q6_notifier_dlkm.ko spf_core_dlkm.ko audpkt_ion_dlkm.ko gpr_dlkm.ko \
audio_pkt_dlkm.ko audio_prm_dlkm.ko q6_pdr_dlkm.ko pinctrl_lpi_dlkm.ko \
swr_ctrl_dlkm.ko snd_event_dlkm.ko wcd_core_dlkm.ko mbhc_dlkm.ko swr_dmic_dlkm.ko \
wcd9xxx_dlkm.ko stub_dlkm.ko wsa881x_dlkm.ko machine_dlkm.ko frpc-adsprpc.ko \
lpass_cdc_wsa2_macro_dlkm.ko lpass_cdc_wsa_macro_dlkm.ko lpass_cdc_va_macro_dlkm.ko \
lpass_cdc_rx_macro_dlkm.ko lpass_cdc_tx_macro_dlkm.ko lpass_cdc_dlkm.ko wsa883x_dlkm.ko \
wcd938x_dlkm.ko wcd938x_slave_dlkm.ko cs35l43_dlkm.ko wcd937x_dlkm.ko wcd937x_slave_dlkm.ko"

# -------- from lineage DT -------------
# we're qcom
BOARD_USES_QCOM_HARDWARE := true

BOARD_USES_GENERIC_KERNEL_IMAGE := true

TW_USE_LEGACY_BATTERY_SERVICES := true

TARGET_RECOVERY_DEVICE_MODULES += android.hardware.security.keymint-V1-ndk
RECOVERY_LIBRARY_SOURCE_FILES += $(TARGET_OUT_SHARED_LIBRARIES)/android.hardware.security.keymint-V1-ndk.so
BOARD_RECOVERY_IMAGE_PREPARE += mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/system/lib64; ln -sf android.hardware.security.keymint-V1-ndk.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/android.hardware.security.keymint-V1-ndk_platform.so; ln -sf android.hardware.security.secureclock-V1-ndk.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/android.hardware.security.secureclock-V1-ndk_platform.so; ln -sf android.hardware.security.sharedsecret-V1-ndk.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/android.hardware.security.sharedsecret-V1-ndk_platform.so;
# sm84xx-common's twrp/recovery/root is copied AFTER ours (deferred inherit-product
# appends $(COMMON_PATH)/twrp last in TARGET_RECOVERY_DEVICE_DIRS), so its outdated
# keymint .rc overwrites our fixed one. Re-copy ours at recipe time (runs after the
# recovery-root copy) so the keymint HAL starts with rkp-V3 LD_PRELOAD and decryption works.
BOARD_RECOVERY_IMAGE_PREPARE += cp -f $(DEVICE_PATH)/recovery/root/vendor/etc/init/android.hardware.security.keymint-service-qti.rc $(TARGET_RECOVERY_ROOT_OUT)/vendor/etc/init/android.hardware.security.keymint-service-qti.rc;

# Keep ziyi's USB setup even when the common ramdisk overlay is copied last.
BOARD_RECOVERY_IMAGE_PREPARE += cp -f $(DEVICE_PATH)/recovery/root/init.recovery.usb.rc $(TARGET_RECOVERY_ROOT_OUT)/init.recovery.usb.rc;

BOARD_RECOVERY_IMAGE_PREPARE += cp -f $(DEVICE_PATH)/recovery/root/vendor/bin/hw/android.hardware.security.keymint-service-qti $(TARGET_RECOVERY_ROOT_OUT)/system/bin/android.hardware.security.keymint-service-qti;

# Soong installs the example HAL's device manifest fragment under system/ in
# recovery. Put it with the other device fragments for servicemanager.
BOARD_RECOVERY_IMAGE_PREPARE += mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor/etc/vintf/manifest; \
    mv -f $(TARGET_RECOVERY_ROOT_OUT)/system/etc/vintf/manifest/android.hardware.fastboot-service.example.xml $(TARGET_RECOVERY_ROOT_OUT)/vendor/etc/vintf/manifest/;

BOARD_RECOVERY_IMAGE_PREPARE += mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6490 $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6750; ln -sfn /vendor/etc/wifi/qca6490/WCNSS_qcom_cfg.ini $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6490/WCNSS_qcom_cfg.ini; ln -sfn /mnt/vendor/persist/qca6490/wlan_mac.bin $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6490/wlan_mac.bin; ln -sfn /vendor/etc/wifi/qca6750/WCNSS_qcom_cfg.ini $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6750/WCNSS_qcom_cfg.ini; ln -sfn /mnt/vendor/persist/qca6750/wlan_mac.bin $(TARGET_RECOVERY_ROOT_OUT)/vendor/firmware/wlan/qca_cld/qca6750/wlan_mac.bin; ln -sfn /vendor/lib64/hw/gyro_fusion_interface.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/gyro_fusion_interface.so; ln -sfn /vendor/lib64/libar-pal.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/libar-pal.so; ln -sfn /vendor/lib64/libaudioroute.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/libaudioroute.so; ln -sfn /vendor/lib64/libpalclient.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/libpalclient.so; ln -sfn /system/lib64/libtinyalsa.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/libtinyalsa.so; ln -sfn /vendor/lib64/vendor.qti.hardware.pal@1.0-impl.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/vendor.qti.hardware.pal@1.0-impl.so; ln -sfn /vendor/lib64/vendor.qti.hardware.pal@1.0.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audio-abi/vendor.qti.hardware.pal@1.0.so; ln -sfn /system/lib64/libdmabufheap.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audioadsprpcd-lib/libdmabufheap.so; ln -sfn /vendor/aera-lib-health/libbase.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/aera-audioadsprpcd-lib/libbase.so;

# Recovery runs servicemanager in the recovery domain. Use the same domain for
# this recovery-only HAL so it can register with that service manager.
BOARD_RECOVERY_IMAGE_PREPARE += sed -i 's/seclabel u:r:hal_fastboot_default:s0/seclabel u:r:recovery:s0/' \
    $(TARGET_RECOVERY_ROOT_OUT)/system/etc/init/android.hardware.fastboot-service.example_recovery.rc

AERA_POST_DECRYPT_MODULES := "cnss_prealloc.ko cnss_nl.ko wlan_firmware_service.ko cnss_utils.ko icnss2.ko rmnet_perf.ko rmnet_shs.ko rmnet_aps.ko rmnet_offload.ko rmnet_perf_tether.ko rmnet_wlan.ko rmnet_core.ko rmnet_ctl.ko gsim.ko ipam.ko qca_cld3_qca6750.ko"
#
# WLAN
BOARD_WLAN_DEVICE := qcwcn
WIFI_DRIVER_DEFAULT := qca_cld3
WIFI_DRIVER_STATE_CTRL_PARAM := "/dev/wlan"
WIFI_DRIVER_STATE_OFF := "OFF"
WIFI_DRIVER_STATE_ON := "ON"

WIFI_FEATURE_HOSTAPD_11AX := true
BOARD_HOSTAPD_DRIVER := NL80211

WIFI_FEATURE_SUPPLICANT_11AX := true
BOARD_WPA_SUPPLICANT_DRIVER := NL80211

# Tool
AERA_INCLUDE_REPACKTOOLS := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_LPDUMP := true
AERA_INCLUDE_LPTOOLS := true

# Fastbootd
AERA_INCLUDE_FASTBOOTD := true

AERA_UI_ADAPTIVE_RESOLUTION := true
AERA_FRAMERATE := 120
AERA_DEFAULT_LANGUAGE := ru
