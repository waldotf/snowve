#!/usr/bin/env bash
# Usage: ./scripts/create-release.sh <version>     e.g. ./scripts/create-release.sh 8.2.0
#
# Bumps every release version string, commits the bump as "<version>" and creates the
# "<version>" tag (the same convention as the existing 8.0.0 / 8.1.0 releases):
#   - Override/GlobalDefines.xml:    the SNOWVE_VERSION define (reported to Sentry)
#   - Override/CIV5Units_Mongol.xml: every "[COLOR_POSITIVE_TEXT]Snowve X.Y.Z[ENDCOLOR]" label
# Only these two files are committed; anything else in the working tree is left alone.
# Nothing is pushed - the push command is printed at the end.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: $0 <version>   (e.g. 8.2.0)"
VERSION="${1#v}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like 8.2.0, got '$1'"

cd "$(git rev-parse --show-toplevel)"
# The working tree is CRLF via core.autocrlf=true; force it so this also works from a
# Linux checkout/mount of the same tree (see CLAUDE.md).
GIT=(git -c core.autocrlf=true)

UNITS=Override/GlobalDefines.xml   # the Defines table
MONGOL=Override/CIV5Units_Mongol.xml
for f in "$UNITS" "$MONGOL"; do [ -f "$f" ] || die "$f not found"; done

if "${GIT[@]}" rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
	die "tag $VERSION already exists"
fi
for f in "$UNITS" "$MONGOL"; do
	"${GIT[@]}" diff --quiet HEAD -- "$f" || die "$f has uncommitted changes; commit or stash them first"
done

crlf_count() { grep -c $'\r$' "$1" || true; }

# Rewrite $1 with sed script $2, keeping CRLF line endings and the BOM intact
# (the regexes never touch line ends) and refusing to continue if they changed.
rewrite() {
	local f="$1" script="$2" tmp="$1.release-tmp"
	local before; before=$(crlf_count "$f")
	sed -e "$script" "$f" > "$tmp"
	local after; after=$(crlf_count "$tmp")
	if [ "$before" != "$after" ]; then
		rm -f "$tmp"
		die "line endings changed while editing $f ($before -> $after CRLF lines); nothing written"
	fi
	cat "$tmp" > "$f"   # overwrite in place so file mode/attributes are kept
	rm -f "$tmp"
}

OLD_UNITS=$(grep -A1 '<Name>SNOWVE_VERSION</Name>' "$UNITS" | sed -n 's#.*<Value>\([^<]*\)</Value>.*#\1#p' | head -1)
[ -n "$OLD_UNITS" ] || die "SNOWVE_VERSION define not found in $UNITS"
OLD_MONGOL=$(sed -n 's#.*\[COLOR_POSITIVE_TEXT\]Snowve \([0-9][0-9.]*\)\[ENDCOLOR\].*#\1#p' "$MONGOL" | sort -u | tr '\n' ' ')
N_LABELS=$(grep -c '\[COLOR_POSITIVE_TEXT\]Snowve [0-9][0-9.]*\[ENDCOLOR\]' "$MONGOL" || true)
[ "$N_LABELS" -gt 0 ] || die "no 'Snowve X.Y.Z' version labels found in $MONGOL"

rewrite "$UNITS" "/<Name>SNOWVE_VERSION<\/Name>/{n;s#<Value>[^<]*</Value>#<Value>$VERSION</Value>#;}"
rewrite "$MONGOL" "s#\(\[COLOR_POSITIVE_TEXT\]Snowve \)[0-9][0-9.]*\(\[ENDCOLOR\]\)#\1$VERSION\2#g"

# Verify every spot now carries the new version.
NEW_UNITS=$(grep -A1 '<Name>SNOWVE_VERSION</Name>' "$UNITS" | sed -n 's#.*<Value>\([^<]*\)</Value>.*#\1#p' | head -1)
[ "$NEW_UNITS" = "$VERSION" ] || die "SNOWVE_VERSION update failed (got '$NEW_UNITS')"
N_NEW=$(grep -c "\[COLOR_POSITIVE_TEXT\]Snowve $VERSION\[ENDCOLOR\]" "$MONGOL" || true)
[ "$N_NEW" = "$N_LABELS" ] || die "only $N_NEW of $N_LABELS version labels updated in $MONGOL"

echo "SNOWVE_VERSION:  $OLD_UNITS -> $VERSION   ($UNITS)"
echo "Version labels:  ${OLD_MONGOL% } -> $VERSION   ($N_LABELS in $MONGOL)"

if "${GIT[@]}" diff --quiet HEAD -- "$UNITS" "$MONGOL"; then
	echo "Files already at $VERSION; tagging HEAD without a new commit."
else
	"${GIT[@]}" add -- "$UNITS" "$MONGOL"
	"${GIT[@]}" commit -m "$VERSION" -- "$UNITS" "$MONGOL"
fi
"${GIT[@]}" tag "$VERSION"

echo
echo "Created tag $VERSION on $("${GIT[@]}" rev-parse --short HEAD) ($("${GIT[@]}" rev-parse --abbrev-ref HEAD))."
echo "Push with:  git push origin $("${GIT[@]}" rev-parse --abbrev-ref HEAD) $VERSION"
