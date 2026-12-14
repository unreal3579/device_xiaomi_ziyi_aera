#
#	This file is part of the OrangeFox Recovery Project
# 	Copyright (C) 2024-2026 The OrangeFox Recovery Project
#
#	OrangeFox is free software: you can redistribute it and/or modify
#	it under the terms of the GNU General Public License as published by
#	the Free Software Foundation, either version 3 of the License, or
#	any later version.
#
#	OrangeFox is distributed in the hope that it will be useful,
#	but WITHOUT ANY WARRANTY; without even the implied warranty of
#	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#	GNU General Public License for more details.
#
# 	This software is released under GPL version 3 or any later version.
#	See <http://www.gnu.org/licenses/>.
#
# 	Please maintain this if you use this script or any part of it
#

#set -o xtrace
FDEVICE="ziyi"

fetch_sm84xx_common_repo() {
	local URL=https://github.com/AERA-Recovery/android_device_xiaomi_sm84xx-common-AERA.git;
	local common=device/xiaomi/sm84xx-common;

	if [ ! -d $common ]; then
		echo "Cloning $URL ... to $common";
		git clone $URL -b aera-16.0 $common;
	else
		local here=$PWD;
		echo "Device common repository: \"$common\" found. Seeing whether there are updates ...";
		cd $common;
		git pull $URL aera-16.0;
		cd $here;
	fi
}

aera_get_target_device() {
	export script_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
	if echo "$script_path" | grep -q "$FDEVICE"; then
		AERA_BUILD_DEVICE="$FDEVICE"
	elif echo "$0" | grep -q "$FDEVICE"; then
		AERA_BUILD_DEVICE="$FDEVICE"
	fi
}

if [ -z "$AERA_BUILD_DEVICE" ]; then
	aera_get_target_device
fi

if [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ]; then
	echo "Detected build device: $AERA_BUILD_DEVICE"

# AERA device build settings
	# sm84xx-common
	fetch_sm84xx_common_repo;

        export AERA_AB_DEVICE=1
	export AERA_VIRTUAL_AB_DEVICE=1
        export AERA_VANILLA_BUILD=1
	export AERA_USE_BASH_SHELL=1
	export AERA_ASH_IS_BASH=1
	export AERA_USE_TAR_BINARY=1
	export AERA_USE_LZ4_BINARY=1
	export AERA_USE_SED_BINARY=1
	export AERA_USE_XZ_UTILS=1
	export AERA_USE_DATE_BINARY=1
	export AERA_USE_BUSYBOX_BINARY=1
	export AERA_SETTINGS_ROOT_DIRECTORY=/data/recovery
	export AERA_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard
	export AERA_USE_NANO_EDITOR=1
	export AERA_USE_ZSTD_BINARY=1
        export AERA_DELETE_AROMAFM=1
        export AERA_USE_GREP_BINARY=1
        export AERA_MOVE_MAGISK_INSTALLER_TO_RAMDISK=1
	export AERA_ENABLE_ROOT_MANAGER=1
	
	export AERA_SETTINGS_ROOT_DIRECTORY="/persist"
	
        export AERA_BUILD_TYPE=Beta
	export AERA_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
	export AERA_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"
	export AERA_RESET_SETTINGS="disabled"
	
	# early settings
	export AERA_ALLOW_EARLY_SETTINGS_LOAD=1

	# patchelf
	export AERA_USE_PATCHELF_BINARY=1

	# use the latest magiskboot binary
	export AERA_USE_UPDATED_MAGISKBOOT=1
	
	# AERA begins at R1.0; do not append legacy variant or patch suffixes.
	unset AERA_VARIANT
	unset AERA_MAINTAINER_PATCH_VERSION
else
	echo "I: vendorsetup.sh skipped; device mismatch or environment issue."
fi
