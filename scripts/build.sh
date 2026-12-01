#!/bin/sh
# Build the published pages from the master sources kept outside the repo.
#
#   GBOS_REPORT_SRC   previous edition  (default: $HOME/docs/gbos86-dell7070-audio-report.md)
#                     -> docs/dell7070-micro.md + dell7070-micro.html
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

build_report "${GBOS_REPORT_SRC:-$HOME/docs/gbos86-dell7070-audio-report.md}" "$PREV_SLUG"
build_report "${GBOS_GUIDE_SRC:-$HOME/docs/gbos86-dell7070-guide.md}" "$GUIDE_SLUG"

# 6. index, then the dead-slug stub pointing at the reviewed edition.
python3 tools/md2html.py docs/index.md index.html "gbOS86 notes"

cat > "$OLD_SLUG.html" <<EOF
<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<title>Moved: $TITLE</title>
<link rel="canonical" href="$GUIDE_SLUG.html">
<meta http-equiv="refresh" content="0; url=$GUIDE_SLUG.html">
</head><body><p>This page has moved to <a href="$GUIDE_SLUG.html">$TITLE</a>.</p></body></html>
EOF

# 7. navigation gate: the index links every report, every report links back, the stub resolves.
for slug in "$PREV_SLUG" "$GUIDE_SLUG"; do
  grep -q "href=\"$slug.html\"" index.html || { echo "index does not link $slug.html" >&2; exit 1; }
  grep -q 'href="index.html"' "$slug.html" || { echo "$slug.html does not link back to index.html" >&2; exit 1; }
done
grep -q "url=$GUIDE_SLUG.html" "$OLD_SLUG.html" || { echo "stub does not point at $GUIDE_SLUG.html" >&2; exit 1; }

for f in "$OLD_SLUG.html" index.html; do
  for pat in '192\.168\.' '/home/' 'mss1-max' '35839' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
    if grep -qE "$pat" "$f"; then
      echo "LEAK in $f: $pat" >&2
      exit 1
    fi
  done
done

echo "ok: index.html ($(wc -c < index.html) bytes), stub $OLD_SLUG.html -> $GUIDE_SLUG.html"
