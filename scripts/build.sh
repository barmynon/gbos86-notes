#!/bin/sh
# Build the published pages from the master sources kept outside the repo.
#
#   GBOS_REPORT_SRC   master markdown for the Dell report (default: $HOME/docs/gbos86-dell7070-audio-report.md)
#
# Two outputs: docs/dell7070-silent-audio.md is the sanitised copy that is committed, and
# dell7070-silent-audio.html is rendered from it. index.html is rendered from docs/index.md.
# The leak gate runs on BOTH the sanitised markdown and the rendered HTML and exits non-zero,
# because a warning is skipped under time pressure.
set -eu

REPO=$(cd "$(dirname "$0")/.." && pwd)
cd "$REPO"

SRC=${GBOS_REPORT_SRC:-$HOME/docs/gbos86-dell7070-audio-report.md}
SLUG=dell7070-micro
OLD_SLUG=dell7070-silent-audio
TITLE="Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)"

[ -f "$SRC" ] || { echo "missing source: $SRC" >&2; exit 1; }

# 1. sanitise. Private identifiers only: LAN addresses, the adb port that rides with one, and
#    home paths. Product provenance (chassis, BIOS, codec ids, timings) is deliberately kept.
sed -E \
  -e 's/192\.168\.[0-9]+\.[0-9]+:[0-9]+/the box address (withheld)/g' \
  -e 's/adb the box address \(withheld\)/adb (address withheld)/g' \
  -e 's/192\.168\.[0-9]+\.[0-9]+/the LAN address (withheld)/g' \
  -e "s#$HOME/[^ ]*#a working copy#g" \
  "$SRC" > "docs/$SLUG.md"

# 2. one version number, two places that must agree: the header line and the newest history row.
HDR=$(sed -n 's/^\*\*Document version: \([0-9][0-9.]*\)\*\*.*/\1/p' "docs/$SLUG.md" | head -1)
HIST=$(awk '/^\| Version \| Date \| Change \|/{f=1;next} f&&/^\|---/{next} f&&/^\|/{gsub(/ /,"",$2);print $2; exit}' "docs/$SLUG.md")
if [ -z "$HDR" ] || [ "$HDR" != "$HIST" ]; then
  echo "version mismatch: header='$HDR' newest-history-row='$HIST'" >&2
  exit 1
fi

# 3. render both pages with the same renderer the site uses.
python3 tools/md2html.py "docs/$SLUG.md" "$SLUG.html" "$TITLE"
python3 tools/md2html.py docs/index.md index.html "gbOS86 notes"

# 3b. the old slug is a published URL, so it stays as a generated redirect stub. Not hand-written HTML.
cat > "$OLD_SLUG.html" <<EOF
<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<title>Moved: $TITLE</title>
<link rel="canonical" href="$SLUG.html">
<meta http-equiv="refresh" content="0; url=$SLUG.html">
</head><body><p>This page has moved to <a href="$SLUG.html">$TITLE</a>.</p></body></html>
EOF

# 4. navigation gate: index links the report, the report links the index.
grep -q "href=\"$SLUG.html\"" index.html || { echo "index does not link $SLUG.html" >&2; exit 1; }
grep -q 'href="index.html"' "$SLUG.html" || { echo "report does not link back to index.html" >&2; exit 1; }

# 5. leak gate. grep -q alone decides; never a pipeline's exit status.
for f in "docs/$SLUG.md" "$SLUG.html" "$OLD_SLUG.html" index.html; do
  for pat in '192\.168\.' '/home/' 'mss1-max' '35839' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
    if grep -qE "$pat" "$f"; then
      echo "LEAK in $f: $pat" >&2
      exit 1
    fi
  done
done

# 6. structure gate: the renderer must have kept the section numbers the prose cites.
SECTIONS=$(grep -c '^## [0-9]' "docs/$SLUG.md")
NUMBEREAD=$(grep -c '<h2 id="s[0-9]*">[0-9]\+\. ' "$SLUG.html")
[ "$SECTIONS" = "$NUMBEREAD" ] || { echo "heading numbers lost: source $SECTIONS, page $NUMBEREAD" >&2; exit 1; }

echo "ok: $SLUG.html ($(wc -c < "$SLUG.html") bytes), index.html ($(wc -c < index.html) bytes), $SECTIONS numbered sections"
