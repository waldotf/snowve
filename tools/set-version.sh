#!/usr/bin/env bash
# Usage: tools/set-version.sh <version>     e.g. tools/set-version.sh 8.5.3-B4.0
#
# Sets the Malros Mod version everywhere it is shown and commits that as "Version <version>":
#   - MPModsPack.Civ5Pkg:               package name "MP ModsPack - Malros <version>" (publish.py checks it)
#   - Override/CIV5Units_Mongol.xml:    "[COLOR_POSITIVE_TEXT]Malros Mod <version>[ENDCOLOR]" (lobby title)
#   - UI/InGame/InGame.lua:             chat line at game start and the wrong-DLL alert
#   - UI/Main Menu/SkirmPatchNotes.lua: patch notes ID and ModVersion
#   - CHANGELOG.md:                     the "## Unreleased" heading becomes "## <version>"
# The old version is read from MPModsPack.Civ5Pkg. Only these files are committed.
# Then the local `skirm` branch, which holds one snapshot commit per release, gets the release bundle as
# "Update skirm to <version>": exactly the files publish.py zips (the "Version" commit without its
# EXCLUDED paths: tools/, tests/, .gitignore, .gitlab-ci.yml), as if skirm were checked out, every file
# deleted and the bundle extracted. It is built with a temporary index, so nothing is checked out and
# the working tree is untouched. Nothing is tagged or pushed; the commands for that are printed at the
# end (see tools/installer/README.md).
# A checkout whose own development branch is called skirm keeps the snapshots on another local branch:
# `git config skirm.releaseBranch release-skirm` (or SKIRM_RELEASE_BRANCH=release-skirm for one run). If
# that branch tracks a remote branch (git branch --track release-skirm upstream/skirm), the remote's
# branch is checked like a remote skirm and the push command names it.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: $0 <version>   (e.g. 8.5.3-B4.0)"
NEW="$1"
[[ "$NEW" =~ ^[0-9]+\.[0-9]+\.[0-9]+-B[0-9]+(\.[0-9]+)*$ ]] || die "version must look like 8.5.3-B4.0, got '$NEW'"

cd "$(git rev-parse --show-toplevel)"

PKG=MPModsPack.Civ5Pkg
MONGOL=Override/CIV5Units_Mongol.xml
INGAME=UI/InGame/InGame.lua
NOTES="UI/Main Menu/SkirmPatchNotes.lua"
CHANGELOG=CHANGELOG.md
FILES=("$PKG" "$MONGOL" "$INGAME" "$NOTES" "$CHANGELOG")

for f in "${FILES[@]}"; do
	[ -f "$f" ] || die "$f not found"
	git diff --quiet HEAD -- "$f" || die "$f has uncommitted changes; commit or stash them first"
done
if git rev-parse -q --verify "refs/tags/$NEW" >/dev/null; then
	die "tag $NEW already exists"
fi

# The release branch: one snapshot commit per release, updated at the end. Checked first, so a failure
# leaves nothing half done. The paths left out are publish.py's EXCLUDED.
RELEASE=${SKIRM_RELEASE_BRANCH:-$(git config --get skirm.releaseBranch || echo skirm)}
EXCLUDED=(tools tests .gitignore .gitlab-ci.yml)
grep -q "^EXCLUDED = \['tools', 'tests', '.gitignore', '.gitlab-ci.yml'\]" tools/installer/publish.py ||
	die "EXCLUDED in tools/installer/publish.py changed; update EXCLUDED in $0 to match"
BRANCH=$(git rev-parse --abbrev-ref HEAD)
[ "$BRANCH" != HEAD ] || die "HEAD is detached; check out the branch to release from (e.g. skirm-dev)"
[ "$BRANCH" != "$RELEASE" ] || die "run this on the development branch (e.g. skirm-dev), not on $RELEASE"
git rev-parse -q --verify "refs/heads/$RELEASE" >/dev/null ||
	die "no local $RELEASE branch; create it with: git branch $RELEASE origin/$RELEASE"
if git worktree list --porcelain | grep -qx "branch refs/heads/$RELEASE"; then
	die "$RELEASE is checked out in a worktree; switch it to another branch first"
fi
# The remote branch the release branch tracks, if any: "<remote> refs/heads/<branch>".
read -r RELEASE_REMOTE RELEASE_REMOTE_REF <<<"$(git for-each-ref --format='%(upstream:remotename) %(upstream:remoteref)' "refs/heads/$RELEASE")" || true
RELEASE_TRACKED=
if [ -n "${RELEASE_REMOTE:-}" ] && [ -n "${RELEASE_REMOTE_REF:-}" ]; then
	RELEASE_TRACKED="refs/remotes/$RELEASE_REMOTE/${RELEASE_REMOTE_REF#refs/heads/}"
fi
# A remote's skirm with commits the local one lacks would make the push fail; say so now, but go on.
for ref in $(git for-each-ref --format='%(refname)' "refs/remotes/*/$RELEASE" $RELEASE_TRACKED | sort -u); do
	git merge-base --is-ancestor "$ref" "refs/heads/$RELEASE" ||
		echo "warning: ${ref#refs/remotes/} has commits that the local $RELEASE doesn't; pushing $RELEASE will be refused" >&2
done

OLD=$(sed -n 's#.*MP ModsPack - Malros \([^<]*\)</Value>.*#\1#p' "$PKG" | head -1)
[ -n "$OLD" ] || die "no 'MP ModsPack - Malros <version>' in $PKG"
[ "$OLD" != "$NEW" ] || die "$PKG is already at $NEW"

# The old version must not be followed by more digits (8.5.3-B3.9 must not match 8.5.3-B3.9.1).
export OLD NEW
count() { OLD="$1" perl -ne '$n += () = /\Q$ENV{OLD}\E(?!\.?\d)/g; END { print $n + 0 }' "$2"; }
crlf() { grep -c $'\r$' "$1" || true; }

declare -A BEFORE CR
for f in "$PKG" "$MONGOL" "$INGAME" "$NOTES"; do
	BEFORE[$f]=$(count "$OLD" "$f")
	CR[$f]=$(crlf "$f")
	[ "${BEFORE[$f]}" -gt 0 ] || die "$OLD not found in $f"
done
CR[$CHANGELOG]=$(crlf "$CHANGELOG")
grep -q '^## Unreleased' "$CHANGELOG" || die "no '## Unreleased' heading in $CHANGELOG"

# perl keeps the line endings (\r stays part of the line) and writes the bytes it read.
for f in "$PKG" "$MONGOL" "$INGAME" "$NOTES"; do
	perl -pi -e 's/\Q$ENV{OLD}\E(?!\.?\d)/$ENV{NEW}/g' "$f"
done
perl -pi -e '$done ||= s/^## Unreleased(?=\r?$)/## $ENV{NEW}/' "$CHANGELOG"

for f in "${FILES[@]}"; do
	[ "$(crlf "$f")" = "${CR[$f]}" ] || die "line endings changed in $f; check it with git diff"
done
for f in "$PKG" "$MONGOL" "$INGAME" "$NOTES"; do
	[ "$(count "$OLD" "$f")" = 0 ] || die "$OLD is still in $f"
	[ "$(count "$NEW" "$f")" = "${BEFORE[$f]}" ] || die "not every $OLD in $f became $NEW"
	echo "$f: ${BEFORE[$f]} x $OLD -> $NEW"
done
echo "$CHANGELOG: ## Unreleased -> ## $NEW"

# The patch notes texts are written by hand; warn if they still are the old version's.
if git rev-parse -q --verify "refs/tags/$OLD" >/dev/null &&
	[ "$(git show "$OLD:$NOTES" | grep 'Subtitle')" = "$(grep 'Subtitle' "$NOTES")" ]; then
	echo "warning: the patch notes Subtitle is the same as in $OLD; update the texts in $NOTES" >&2
fi

git add -- "${FILES[@]}"
git commit -q -m "Version $NEW" -- "${FILES[@]}"

VERSION_COMMIT=$(git rev-parse HEAD)
echo
echo "Committed 'Version $NEW' on $(git rev-parse --short HEAD) ($BRANCH)."

# skirm gets the bundle's files: the Version commit's tree without EXCLUDED, read into a temporary
# index (the real index and working tree are not touched), committed on top of skirm.
OLD_RELEASE=$(git rev-parse "refs/heads/$RELEASE")
TMP_INDEX=$(mktemp)
trap 'rm -f "$TMP_INDEX"' EXIT
GIT_INDEX_FILE="$TMP_INDEX" git read-tree "$VERSION_COMMIT"
GIT_INDEX_FILE="$TMP_INDEX" git rm -r -q --cached --ignore-unmatch -- "${EXCLUDED[@]}"
TREE=$(GIT_INDEX_FILE="$TMP_INDEX" git write-tree)
if [ "$TREE" = "$(git rev-parse "$OLD_RELEASE^{tree}")" ]; then
	echo "$RELEASE already has these files; left as it is."
else
	SNAPSHOT=$(git commit-tree "$TREE" -p "$OLD_RELEASE" -m "Update skirm to $NEW")
	git update-ref -m "set-version.sh: Update skirm to $NEW" "refs/heads/$RELEASE" "$SNAPSHOT" "$OLD_RELEASE"
	echo "Committed 'Update skirm to $NEW' on $(git rev-parse --short "$SNAPSHOT") ($RELEASE, was $(git rev-parse --short "$OLD_RELEASE"))."
	git diff --shortstat "$OLD_RELEASE" "$SNAPSHOT"
fi

# The tag goes on the Version commit, not on skirm: CI (.gitlab-ci.yml) and publish.py come from the
# tagged commit, and the skirm snapshot has neither.
echo "Not tagged, not pushed. Tag the Version commit with the release notes players see in the installer, then push:"
echo "  git tag -a $NEW $(git rev-parse --short "$VERSION_COMMIT") -m \"New since $OLD"
echo "  - ...\""
if [ -n "$RELEASE_TRACKED" ] && [ "$RELEASE_REMOTE_REF" != "refs/heads/$RELEASE" ]; then
	echo "  git push origin $BRANCH $NEW"
	echo "  git push $RELEASE_REMOTE $RELEASE:${RELEASE_REMOTE_REF#refs/heads/}"
else
	echo "  git push origin $BRANCH $RELEASE $NEW"
fi
