#!/bin/sh

set -eu

ARCH=$(uname -m)
VERSION=$(cat ~/version)
export ARCH VERSION
export OUTPATH=./dist
export ADD_HOOKS="self-updater.hook"
export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export ICON=/usr/share/icons/hicolor/scalable/apps/re.sonny.Junction.svg
export DESKTOP=/usr/share/applications/re.sonny.Junction.desktop
export DEPLOY_GTK=1
export GTK_DIR=gtk-4.0
export DEPLOY_LOCALE=1
export STARTUPWMCLASS=re.sonny.Junction # Default to Wayland's wmclass. For X11, GTK_CLASS_FIX will force the wmclass to be the Wayland one.
export GTK_CLASS_FIX=1

# Deploy dependencies. Junction is a GJS app, so its GTK/libadwaita/libportal
# dependencies are loaded through GObject-Introspection rather than ldd;
# add them explicitly so quick-sharun bundles their closures.
quick-sharun /usr/bin/gjs \
             /usr/bin/gio \
             /usr/bin/junction \
             /usr/bin/re.sonny.Junction \
             /usr/share/re.sonny.Junction \
             /usr/lib/gjs \
             /usr/lib/libgtk-4.so* \
             /usr/lib/libadwaita-1.so* \
             /usr/lib/libportal.so* \
             /usr/lib/libportal-gtk4.so* \
             /usr/lib/libgdk_pixbuf-2.0.so* \
             /usr/lib/libgirepository-*.so*

# Junction's GJS launcher resolves its prefix, libdir and datadir from
# hardcoded /usr paths; point them at the AppImage mount instead.
sed -i \
	-e 's/prefix: "\/usr",/prefix: (GLib.getenv("SHARUN_DIR") || "\/usr"),/' \
	-e 's/libdir: "\/usr\/lib",/libdir: (GLib.getenv("SHARUN_DIR") || "\/usr") + "\/lib",/' \
	-e 's/datadir: "\/usr\/share",/datadir: (GLib.getenv("SHARUN_DIR") || "\/usr") + "\/share",/' \
	./AppDir/bin/re.sonny.Junction
[ "$(grep -c 'SHARUN_DIR' ./AppDir/bin/re.sonny.Junction)" -eq 3 ]

# The shell wrapper only uses POSIX shell features, so /bin/sh is enough.
sed -i '1s|^#!/usr/bin/env bash|#!/bin/sh|' ./AppDir/bin/junction
chmod +x ./AppDir/bin/junction ./AppDir/bin/re.sonny.Junction

# quick-sharun strips DBusActivatable from the desktop file; drop the matching
# D-Bus service file too, since its Exec path is not valid inside the AppImage.
rm -f ./AppDir/share/dbus-1/services/re.sonny.Junction.service

# Sanity checks for the bundled runtime
./AppDir/bin/gjs --version
./AppDir/bin/gio --version

# Turn AppDir into AppImage
quick-sharun --make-appimage

# Test the final app
quick-sharun --test ./dist/*.AppImage
