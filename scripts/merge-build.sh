#!/bin/sh
# merge-build.sh RESULTS_DIR DEST
#
# The publish command of "Build Debian Packages" (see publish-repo.sh):
# adds the packages every build job built (RESULTS_DIR/dirs, from
# build-results.sh) to DEST, leaving out those that failed anywhere, and,
# when RECORD_BUILT is "true", records them as published in
# DEST/build-state.txt.
set -eu

results=${1:?results directory}
dest=${2:?destination}

# shellcheck disable=SC2046 # one artifact directory per line, no spaces
scripts/merge-artifacts.sh $(cat "$results/dirs") "$dest"

if [ "${RECORD_BUILT:-false}" = "true" ]; then
	scripts/build-state.sh publish-list "$results/good" "$dest/build-state.txt"
fi

if [ -n "${PUBLISH_NOTES:-}" ]; then
	echo "Built: $(cut -d' ' -f1 "$results/good" | tr '\n' ' ')" >>"$PUBLISH_NOTES"
	if [ -s "$results/bad" ]; then
		echo "Failed, not published: $(tr '\n' ' ' <"$results/bad")" >>"$PUBLISH_NOTES"
	fi
fi
