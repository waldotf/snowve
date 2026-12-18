#!/usr/bin/env bash
# Usage: ./scripts/create-release.sh <version>     e.g. ./scripts/create-release.sh 9.4.1
#
# Builds the release commit "<version>" on the snowve branch from the tip of snowve-dev, and tags
# it "<version>". Stops first if the DLL has not been rebuilt since its source last changed
# (scripts/dll-stale.sh).
#
# The commit holds snowve-dev's files, except:
#   - files matching scripts/snowve.gitignore (DLL source, PDB, tests, tooling, dev notes) are
#     left out, and that list is the release's .gitignore
#   - the version is bumped: the SNOWVE_VERSION define in Override/GlobalDefines.xml (reported to
#     Sentry) and every "[COLOR_POSITIVE_TEXT]Snowve X.Y.Z[ENDCOLOR]" label in
#     Override/CIV5Units_Mongol.xml
# Its only parent is the previous release, so pulling snowve fast-forwards and doesn't download
# snowve-dev's history. The "Source:" line in its message names the snowve-dev commit it came
# from; CI's fetch-pdb job reads it to find the PDB.
#
# Only commits count: uncommitted changes are not released. The commit is built in a temporary
# index, so the working tree and the checked-out branch are not touched.
# Never merge or rebase snowve-dev onto snowve: that would delete the left-out files there.
# Nothing is pushed - the push command is printed at the end.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: $0 <version>   (e.g. 9.4.1)"
VERSION="${1#v}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like 9.4.1, got '$1'"

cd "$(git rev-parse --show-toplevel)"

DEV=snowve-dev
REL=snowve
EXCLUDES=scripts/snowve.gitignore
DEFINES=Override/GlobalDefines.xml
MONGOL=Override/CIV5Units_Mongol.xml

SOURCE=$(git rev-parse -q --verify "refs/heads/$DEV^{commit}") || die "no local branch $DEV"
PARENT=$(git rev-parse -q --verify "refs/heads/$REL^{commit}") || die "no local branch $REL (git branch $REL origin/$REL)"

if git rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
	die "tag $VERSION already exists"
fi

# The shipped DLL has to match its source. dll-stale.sh: 0 stale, 1 up to date, 2 error.
rc=0
git show "$SOURCE:scripts/dll-stale.sh" | sh -s -- "$SOURCE" || rc=$?
case $rc in
1) ;;
0) die "the DLL on $DEV has not been rebuilt. Push $DEV, run its pipeline (glab ci run -b $DEV), pull the \"recompile dll\" commit and try again" ;;
*) die "could not tell whether the DLL is up to date (dll-stale.sh exit $rc)" ;;
esac

# Moving a branch that is checked out would leave that working tree on the old files.
if git worktree list --porcelain | grep -qx "branch refs/heads/$REL"; then
	die "$REL is checked out; switch that working tree to $DEV first"
fi
if git rev-parse -q --verify "refs/remotes/origin/$REL" >/dev/null &&
	! git merge-base --is-ancestor "refs/remotes/origin/$REL" "$PARENT"; then
	die "local $REL is missing commits from origin/$REL; update it first (git fetch origin $REL:$REL)"
fi

TMP="$(git rev-parse --absolute-git-dir)/snowve-release"
rm -rf "$TMP"
mkdir "$TMP"
trap 'rm -rf "$TMP"' EXIT
export GIT_INDEX_FILE="$TMP/index"
git read-tree "$SOURCE"

# Put file $2 in the release's index as $1, byte for byte (no line ending conversion).
stage() {
	local blob; blob=$(git hash-object -w --no-filters "$2")
	git update-index --add --cacheinfo "100644,$blob,$1"
}

# Leave out everything the list matches, then make the list the release's .gitignore.
git show "$SOURCE:$EXCLUDES" > "$TMP/gitignore" || die "$EXCLUDES is not committed on $DEV"
git ls-files -z --cached --ignored --exclude-from="$TMP/gitignore" > "$TMP/left-out"
[ -s "$TMP/left-out" ] || die "$EXCLUDES matches no files"
git update-index -z --force-remove --stdin < "$TMP/left-out"
stage .gitignore "$TMP/gitignore"

# Bump the version with sed script $2 in file $1. The regexes never touch line ends; stop if the
# number of CRLF lines changed anyway.
crlf_count() { grep -c $'\r$' "$1" || true; }
bump() {
	git show "$SOURCE:$1" > "$TMP/old"
	sed -e "$2" "$TMP/old" > "$TMP/new"
	[ "$(crlf_count "$TMP/old")" = "$(crlf_count "$TMP/new")" ] || die "line endings changed while editing $1"
	stage "$1" "$TMP/new"
}

bump "$DEFINES" "/<Name>SNOWVE_VERSION<\/Name>/{n;s#<Value>[^<]*</Value>#<Value>$VERSION</Value>#;}"
grep -A1 '<Name>SNOWVE_VERSION</Name>' "$TMP/new" | grep -qF "<Value>$VERSION</Value>" ||
	die "SNOWVE_VERSION define not found in $DEFINES"

bump "$MONGOL" "s#\(\[COLOR_POSITIVE_TEXT\]Snowve \)[0-9][0-9.]*\(\[ENDCOLOR\]\)#\1$VERSION\2#g"
LABELS=$(grep -cF "[COLOR_POSITIVE_TEXT]Snowve $VERSION[ENDCOLOR]" "$TMP/new" || true)
[ "$LABELS" -gt 0 ] || die "no 'Snowve X.Y.Z' version labels found in $MONGOL"

TREE=$(git write-tree)
COMMIT=$(git commit-tree "$TREE" -p "$PARENT" -m "$VERSION" -m "Source: $DEV $SOURCE")
git update-ref -m "release $VERSION" "refs/heads/$REL" "$COMMIT" "$PARENT"
git tag "$VERSION" "$COMMIT"

echo
echo "Left out of the release:"
tr '\0' '\n' < "$TMP/left-out" | awk -F/ '{ n[NF > 1 ? $1 "/" : $1]++ } END { for (k in n) printf "  %5d  %s\n", n[k], k }' | sort -k2
echo "Version $VERSION set in $DEFINES and $LABELS labels in $MONGOL."
echo "Created $(git rev-parse --short "$COMMIT") on $REL from $DEV $(git rev-parse --short "$SOURCE"), tagged $VERSION."
echo "Push with:  git push origin $DEV $REL $VERSION"
