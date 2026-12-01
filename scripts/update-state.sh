#!/usr/bin/env bash
# Change build-state.txt on gh-pages without touching the packages.
#
#   update-state.sh DIR MESSAGE COMMAND [ARGS...]
#
# DIR is a git checkout of gh-pages. Each attempt resets DIR to gh-pages
# as it is now on the remote, runs COMMAND ARGS... DIR/build-state.txt,
# then commits and pushes, never forced. When another workflow pushed
# first, it starts again from that newer branch (as publish-repo.sh does).

set -euo pipefail

DIR=${1:?gh-pages checkout}
MESSAGE=${2:?commit message}
shift 2
[ "$#" -gt 0 ] || { echo "Error: no update command" >&2; exit 1; }
ATTEMPTS=${ATTEMPTS:-5}

git -C "$DIR" config user.name "github-actions[bot]"
git -C "$DIR" config user.email "github-actions[bot]@users.noreply.github.com"

for ((attempt = 1; attempt <= ATTEMPTS; attempt++)); do
	git -C "$DIR" fetch --depth=1 origin gh-pages
	git -C "$DIR" reset --hard FETCH_HEAD
	"$@" "$DIR/build-state.txt"
	git -C "$DIR" add build-state.txt
	if git -C "$DIR" diff --cached --quiet; then
		echo "build-state.txt is already up to date"
		exit 0
	fi
	git -C "$DIR" commit -q -m "$MESSAGE"
	if git -C "$DIR" push origin HEAD:refs/heads/gh-pages; then
		exit 0
	fi
	echo "gh-pages moved on; starting again from it"
	sleep $((attempt * 5))
done

echo "Error: could not update build-state.txt after $ATTEMPTS attempts" >&2
exit 1
