#!/bin/sh
# Build the published pages from the master sources kept outside the repo.
#
#   (the previous edition, $HOME/docs/gbos86-dell7070-audio-report.md -> dell7070-micro.html, is retired:
#   it is no longer built, and that URL is now a stub pointing at the guide)
#   GBOS_GUIDE_SRC    reviewed edition  (default: $HOME/docs/gbos86-dell7070-guide.md)
#                     -> docs/gbos86-dell7070-micro-guide.md + gbos86-dell7070-micro-guide.html
#
# Per report: the sanitised copy that is committed, the rendered page, the leak gate and the structure
# gate. index.html is rendered from docs/index.md and must link every report; every report links back.
# The dead slug dell7070-silent-audio.html stays as a generated redirect stub to the reviewed edition.
# The gates exit non-zero, because a warning is skipped under time pressure.
set -eu

REPO=$(cd "$(dirname "$0")/.." && pwd)
cd "$REPO"

TITLE="Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)"
OLD_SLUG=dell7070-silent-audio
PREV_SLUG=dell7070-micro
GUIDE_SLUG=gbos86-dell7070-micro-guide

build_report() {
  SRC=$1
  SLUG=$2
  [ -f "$SRC" ] || { echo "missing source: $SRC" >&2; exit 1; }

  # 1. sanitise. Private identifiers only: LAN addresses, the adb port that rides with one, and
  #    home paths. Product provenance (chassis, BIOS, codec ids, timings) is deliberately kept.
  sed -E \
    -e 's/the same 192\.168\.[0-9]+\.[0-9]+/the same LAN address (withheld)/g' \
    -e 's/192\.168\.[0-9]+\.[0-9]+:[0-9]+/the box address (withheld)/g' \
    -e 's/adb the box address \(withheld\)/adb (address withheld)/g' \
    -e 's/192\.168\.[0-9]+\.[0-9]+/the LAN address (withheld)/g' \
    -e "s#$HOME/[^ ]*#a working copy#g" \
    "$SRC" > "docs/$SLUG.md"

  # 2. the header must carry a document version: one statement of it, not a version plus an edition.
  HDR=$(sed -n 's/^\*\*Document version: \([0-9][0-9.]*\)\*\*.*/\1/p' "docs/$SLUG.md" | head -1)
  [ -n "$HDR" ] || { echo "missing 'Document version:' header in docs/$SLUG.md" >&2; exit 1; }

  # 3. render with the same renderer the site uses.
  python3 tools/md2html.py "docs/$SLUG.md" "$SLUG.html" "$TITLE"

  # 4. leak gate. grep -q alone decides; never a pipeline's exit status.
  for pat in '192\.168\.' '/home/' 'mss1-max' '35839' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
    for f in "docs/$SLUG.md" "$SLUG.html"; do
      if grep -qE "$pat" "$f"; then
        echo "LEAK in $f: $pat" >&2
        exit 1
      fi
    done
  done

  # 5. structure gate: the renderer must have kept the section numbers the prose cites and the TOC uses.
  SECTIONS=$(grep -c '^## [0-9]' "docs/$SLUG.md")
  NUMBEREAD=$(grep -c '<h2 id="s[0-9]*">[0-9]\+\. ' "$SLUG.html")
  [ "$SECTIONS" = "$NUMBEREAD" ] || {
    echo "heading numbers lost in $SLUG: source $SECTIONS, page $NUMBEREAD" >&2
    exit 1
  }

  echo "ok: $SLUG.html ($(wc -c < "$SLUG.html") bytes), $SECTIONS numbered sections, version $HDR"
}

# The previous edition is retired as of 5.3: everything it held now lives in the guide, which is the
# only report. Its URL stays in the build as a stub so bookmarks and inbound links still resolve.
build_report "${GBOS_GUIDE_SRC:-$HOME/docs/gbos86-dell7070-guide.md}" "$GUIDE_SLUG"

# 6. index, then a stub for every retired slug, each pointing at the guide.
python3 tools/md2html.py docs/index.md index.html "gbOS86 notes"

for slug in "$OLD_SLUG" "$PREV_SLUG"; do
cat > "$slug.html" <<EOF
<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<title>Moved: $TITLE</title>
<link rel="canonical" href="$GUIDE_SLUG.html">
<meta http-equiv="refresh" content="0; url=$GUIDE_SLUG.html">
</head><body><p>This page has moved to <a href="$GUIDE_SLUG.html">$TITLE</a>.</p></body></html>
EOF
done

# 7. navigation gate: the index links the one report, the report links back, every stub resolves.
grep -q "href=\"$GUIDE_SLUG.html\"" index.html || { echo "index does not link $GUIDE_SLUG.html" >&2; exit 1; }
grep -q 'href="index.html"' "$GUIDE_SLUG.html" || { echo "$GUIDE_SLUG.html does not link back to index.html" >&2; exit 1; }
if grep -q "href=\"$PREV_SLUG.html\"" index.html; then
  echo "index still lists the retired edition $PREV_SLUG.html" >&2; exit 1
fi
for slug in "$OLD_SLUG" "$PREV_SLUG"; do
  grep -q "url=$GUIDE_SLUG.html" "$slug.html" || { echo "stub $slug.html does not point at $GUIDE_SLUG.html" >&2; exit 1; }
done

for f in "$OLD_SLUG.html" "$PREV_SLUG.html" index.html; do
  for pat in '192\.168\.' '/home/' 'mss1-max' '35839' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
    if grep -qE "$pat" "$f"; then
      echo "LEAK in $f: $pat" >&2
      exit 1
    fi
  done
done

echo "ok: index.html ($(wc -c < index.html) bytes), stubs $OLD_SLUG.html and $PREV_SLUG.html -> $GUIDE_SLUG.html"
