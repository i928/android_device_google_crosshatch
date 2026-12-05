#!/system/bin/sh
# Remove the empty legacy /data/media/obb that vold re-creates every boot,
# before the user unlocks. With vold app data isolation enabled on a device
# first shipped before Android 10 (crosshatch: first_api_level 28),
# migrate_legacy_obb_data.sh runs at unlock; its own `rmdir /data/media/obb`
# is denied by SELinux (AOSP neverallow: only vold writes /data/media), so it
# mistakes the empty directory for legacy data and rm -rf's the already
# mounted /data/media/0/Android/obb. rmdir only removes an EMPTY directory,
# so real legacy data is never touched.
if [ -d /data/media/obb ]; then
	if rmdir /data/media/obb 2>/dev/null; then
		log -p i -t obb-legacy-rmdir "removed empty /data/media/obb"
	else
		log -p w -t obb-legacy-rmdir "/data/media/obb not removed (not empty?)"
	fi
fi
