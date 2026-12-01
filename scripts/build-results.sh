#!/bin/sh
# build-results.sh OUT_DIR ARTIFACTS "PACKAGES" "DEBIAN_VERSIONS"
#
# Each build job (one package, architecture and Debian version) uploads
# debian-packages-<debian>-<arch>-<package> only when it built, so a
# package is good only when every job it has left a .deb: every Debian
# version on amd64, arm64 and armhf (ARM only for wiringpi, which the
# build matrix leaves out of amd64).
#
# Writes OUT_DIR/good ("<package> <pins>" lines, pins from source.conf),
# OUT_DIR/bad (package names) and OUT_DIR/dirs (the good artifacts).
set -eu

out=${1:?output directory}
artifacts=${2:?artifacts directory}
packages=${3:?packages}
versions=${4:?Debian versions}

mkdir -p "$out"
: >"$out/good"
: >"$out/bad"
: >"$out/dirs"

for pkg in $packages; do
	ok=1
	dirs=""
	for deb in $versions; do
		for arch in amd64 arm64 armhf; do
			if [ "$pkg" = wiringpi ] && [ "$arch" = amd64 ]; then
				continue
			fi
			dir="$artifacts/debian-packages-$deb-$arch-$pkg"
			if [ -n "$(find "$dir" -name '*.deb' -type f 2>/dev/null | head -1)" ]; then
				dirs="$dirs $dir"
			else
				echo "$pkg: no package from $deb $arch"
				ok=0
			fi
		done
	done
	if [ "$ok" = 1 ]; then
		echo "$pkg $(scripts/build-state.sh pinset "packages/$pkg/source.conf")" >>"$out/good"
		for dir in $dirs; do echo "$dir" >>"$out/dirs"; done
	else
		echo "$pkg" >>"$out/bad"
	fi
done
