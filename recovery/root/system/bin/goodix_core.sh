#!/system/bin/sh
#
#	This file is part of the OrangeFox Recovery Project
# 	Copyright (C) 2026 The OrangeFox Recovery Project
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

if [ ! -s /data/unencrypted/key/encrypted_key ]; then
	sleep 5;
fi

case "$(uname -r)" in
	5.10.*)
		# kernel 5.10: reload goodix_core from vendor_dlkm, as before
		if [ ! -f /proc/tp_lockdown_info ]; then
			rmmod goodix_core;
			mount /vendor_dlkm;
			insmod /vendor_dlkm/lib/modules/goodix_core.ko;
			umount /vendor_dlkm;
		fi
		exit 0;
	;;
esac

# Newer kernels: the recovery ramdisk loads goodix_core and focaltech_3683g,
# which pick the fitted panel through the panel ID pins. Only reload
# goodix_core when no touchscreen came up.
if grep -qiE 'goodix|fts|focaltech' /proc/bus/input/devices; then
	exit 0;
fi

mount /vendor_dlkm 2>/dev/null;
if [ -f /vendor_dlkm/lib/modules/goodix_core.ko ]; then
	rmmod goodix_core 2>/dev/null;
	insmod /vendor_dlkm/lib/modules/goodix_core.ko;
fi
umount /vendor_dlkm 2>/dev/null;

exit 0;
