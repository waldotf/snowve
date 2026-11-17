#!/usr/bin/env bash
# Usage: tools/set-version.sh <version>     e.g. tools/set-version.sh 8.5.3-B4.0
#
# Sets the Malros Mod version everywhere it is shown and commits that as "Version <version>":
#   - MPModsPack.Civ5Pkg:               package name "MP ModsPack - Malros <version>" (publish.py checks it)
#   - Override/CIV5Units_Mongol.xml:    "[COLOR_POSITIVE_TEXT]Malros Mod <version>[ENDCOLOR]" (lobby title)
#   - UI/InGame/InGame.lua:             chat line at game start and the wrong-DLL alert
#   - UI/Main Menu/SkirmPatchNotes.lua: patch notes ID and ModVersion
#   - CHANGELOG.md:                     the "## Unreleased" heading becomes "## <version>"
# The old version is read from MPModsPack.Civ5Pkg. Only these files are committed; nothing is
# tagged or pushed. The commands for that are printed at the end (see tools/installer/README.md).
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

BRANCH=$(git rev-parse --abbrev-ref HEAD)
echo
echo "Committed 'Version $NEW' on $(git rev-parse --short HEAD) ($BRANCH). Not tagged, not pushed."
echo "Tag it with the release notes players see in the installer, then push:"
echo "  git tag -a $NEW -m \"New since $OLD"
echo "  - ...\""
echo "  git push origin $BRANCH $NEW"
