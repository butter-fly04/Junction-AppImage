#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	blueprint-compiler \
	dconf                 \
	desktop-file-utils    \
	gettext               \
	git                   \
	gjs                   \
	glib2                 \
	gtk4                  \
	hicolor-icon-theme    \
	libadwaita            \
	libportal             \
	libportal-gtk4        \
	meson                 \
	ninja                 \
	pkgconf               \
	python

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano

echo "Building Junction from source..."
echo "---------------------------------------------------------------"
git clone --recursive https://github.com/sonnyp/Junction ./Junction
(
	cd ./Junction

	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -viE 'rc|alpha|beta|pre' | head -1)
	git checkout "$TAG"
	git submodule update --init --recursive
	echo "${TAG#v}" > ~/version

	if ! python3 ../patches/desktop-id.py src/welcome.js; then
		echo "warning: could not patch desktop id, continuing" >&2
	fi

	meson setup build --prefix=/usr --libdir=lib --buildtype=release
	meson compile -C build
	meson install -C build
)
