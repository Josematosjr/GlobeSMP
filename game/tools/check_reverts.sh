#!/bin/bash
# check_reverts.sh <commit before the merges> : names files that went back to an older content, which happens
# when a branch overwrites a shared file with its own old copy. Not every one is a mistake, so look at each.
cd "$(git rev-parse --show-toplevel)"
for f in $(git diff --name-only --diff-filter=M "$1" HEAD | tr ' ' '?'); do
	now=$(git rev-parse "HEAD:$f" 2>/dev/null) || continue
	git log --format=%H "$1" -- "$f" | while read c; do [ "$(git rev-parse "$c:$f" 2>/dev/null)" = "$now" ] && { echo "back to an old content: $f"; break; }; done
done
