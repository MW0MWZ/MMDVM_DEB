#!/bin/sh
# build-state.sh: what has been published, and what the update check has
# tried to build, so a package whose build failed is built again, but a
# package that keeps failing is not built over and over.
#
#   build-state.sh pinset  SOURCE_CONF        the upstream commits recorded
#   build-state.sh built   FILE PKG           pins last published, or "-"
#   build-state.sh tries   FILE PKG PINS      automatic builds of PINS so far
#   build-state.sh publish FILE PKG PINS      record PINS as published
#   build-state.sh try     FILE PKG PINS      count one more automatic build
#   build-state.sh publish-list LIST FILE     publish each "PKG PINS" in LIST
#   build-state.sh try-list     LIST FILE     try each "PKG PINS" in LIST
#
# The -list forms take FILE last, for update-state.sh and publish-repo.sh.
#
# A package's pins are its recorded upstream commits (GIT_COMMIT*, and
# GIT_REF for a package that tracks releases), one var=value each, sorted
# and joined with commas: they change whenever the update check records a
# new upstream commit or release.
#
# FILE (build-state.txt on gh-pages) has one line per package and event:
#
#   built <package> <pins>
#   tried <package> <pins> <count>
#
# Publishing a package clears its tries; trying new pins starts at 1.
set -eu

cmd=${1:?command}
shift

case "$cmd" in
pinset)
	pins=$(grep -E '^(GIT_COMMIT[A-Z0-9_]*|GIT_REF)="' "${1:?source.conf}" |
		cut -d'"' -f1,2 | tr -d '"' | sort | paste -sd, -)
	echo "${pins:--}"
	;;
built)
	file=$1 pkg=$2
	[ -f "$file" ] || { echo -; exit 0; }
	awk -v p="$pkg" '$1 == "built" && $2 == p { v = $3 } END { print (v == "" ? "-" : v) }' "$file"
	;;
tries)
	file=$1 pkg=$2 pins=$3
	[ -f "$file" ] || { echo 0; exit 0; }
	awk -v p="$pkg" -v s="$pins" '$1 == "tried" && $2 == p && $3 == s { n = $4 } END { print n + 0 }' "$file"
	;;
publish | try)
	file=$1 pkg=$2 pins=$3
	touch "$file"
	tmp=$(mktemp)
	awk -v c="$cmd" -v p="$pkg" -v s="$pins" '
		$2 == p && $1 == "tried" { if ($3 == s) n = $4; next }
		$2 == p && $1 == "built" && c == "publish" { next }
		{ print }
		END {
			if (c == "publish") print "built", p, s
			else print "tried", p, s, n + 1
		}' "$file" | sort -k2,2 -k1,1 >"$tmp"
	cat "$tmp" >"$file"
	rm -f "$tmp"
	;;
publish-list | try-list)
	list=$1 file=$2
	while read -r pkg pins; do
		[ -n "$pkg" ] || continue
		"$0" "${cmd%-list}" "$file" "$pkg" "$pins"
	done <"$list"
	;;
*)
	echo "Unknown command: $cmd" >&2
	exit 1
	;;
esac
