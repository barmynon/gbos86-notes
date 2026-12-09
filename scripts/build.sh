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
GUIDE2_SLUG=gbos86-7070-micro-guide
RECORD_SLUG=gbos86-7070-micro-test-record
X1C9_SLUG=gbos86-x1c9-test-record

build_report() {
  SRC=$1
  SLUG=$2
  DESC=$3
  CANON=$4
  TITL=${5:-$TITLE}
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

  # 3. render with the same renderer the site uses, carrying the page's description and canonical URL.
  python3 tools/md2html.py "docs/$SLUG.md" "$SLUG.html" "$TITL" "$DESC" "$CANON"

  # 3b. a bullet's "{#anchor}" marker is renderer syntax: it becomes id="…" on the <li> and has no business
  #     in the committed markdown, where GitHub would print it. Strip it after the render, not before.
  sed -i -E 's/ \{#[A-Za-z0-9_-]+\}//g' "docs/$SLUG.md"

  # 4. leak gate. grep -q alone decides; never a pipeline's exit status. The wireless-debugging port the
  #    page quotes is deliberately published — it is random per dialog and useless without the address,
  #    which is withheld — so it is not a pattern here.
  for pat in '192\.168\.' '/home/' 'mss1-max' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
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

  # 6. tally gate: the headline is a claim about the rows beneath it — the pass count, the per-status
  #    counts, the percentage and the dagger count — so it is counted rather than trusted. A verdict
  #    change that leaves the headline behind is the one error a reader cannot see, and it has happened.
  ROWS=$(grep -cE '^- (✅|⚠|❌|☐|N/A)' "docs/$SLUG.md" || true)
  PASS=$(grep -cE '^- ✅' "docs/$SLUG.md" || true)
  python3 tools/tally-gate.py row "docs/$SLUG.md" || { echo "tally gate failed in $SLUG" >&2; exit 1; }

  echo "ok: $SLUG.html ($(wc -c < "$SLUG.html") bytes), $SECTIONS numbered sections, $PASS of $ROWS checks, version $HDR"
}

# The previous edition is retired as of 5.3: everything it held now lives in the guide, which is the
# only report. Its URL stays in the build as a stub so bookmarks and inbound links still resolve.
build_report "${GBOS_GUIDE_SRC:-$HOME/docs/gbos86-dell7070-guide.md}" "$GUIDE_SLUG" \
  "One OptiPlex 7070 Micro running gbOS86, a third-party Googlebook OS build: 75 measured checks, the audio and battery workarounds, and what stays broken." \
  "https://barmynon.github.io/gbos86-notes/$GUIDE_SLUG.html"

# 7.0 split: the guide and the test record, built from their own masters, beside the unchanged 6.44 page.
build_report "${GBOS_GUIDE2_SRC:-$HOME/docs/gbos86-7070-guide.md}" "$GUIDE2_SLUG" \
  "Install gbOS86 on a Dell OptiPlex 7070 Micro: BIOS, the installer, the lidless-audio and battery workarounds, gbos.cfg, certification, security and recovery." \
  "https://barmynon.github.io/gbos86-notes/$GUIDE2_SLUG.html" \
  "gbOS86 on a Dell OptiPlex 7070 Micro: the install guide"
build_report "${GBOS_RECORD_SRC:-$HOME/docs/gbos86-7070-record.md}" "$RECORD_SLUG" \
  "The 75-check test record behind the 7070 Micro install guide: what passed, what failed, what the hardware cannot do, and the measurements." \
  "https://barmynon.github.io/gbos86-notes/$RECORD_SLUG.html" \
  "gbOS86 on a Dell OptiPlex 7070 Micro: the test record"

# 7.1 (9 Dec 2026) a second machine, a second project: the X1 Carbon Gen 9 record. It is built from its
#     own master under the same gates, and it is not part of the 7070 pair, so the pair/figures gates
#     below do not apply to it — its own tally gate runs inside build_report.
build_report "${GBOS_X1C9_SRC:-$HOME/docs/gbos86-x1c9-record.md}" "$X1C9_SLUG" \
  "gbOS86 on a Lenovo ThinkPad X1 Carbon Gen 9: a clean 286.R2 image with none of the 7070 desktop workarounds, and the Synaptics fingerprint HAL project it needs." \
  "https://barmynon.github.io/gbos86-notes/$X1C9_SLUG.html" \
  "gbOS86 on a Lenovo ThinkPad X1 Carbon Gen 9: the test record"

# 6b. cross-document gate: the guide's summary counts ("Broken (10)", "Not tested (11)") are claims about
#     the record's rows, so they are checked against the rows rather than against each other's prose.
python3 tools/tally-gate.py pair "docs/$GUIDE2_SLUG.md" "docs/$RECORD_SLUG.md" \
  || { echo "the guide's summary counts disagree with the record's rows" >&2; exit 1; }

# 6c. figure gate: every watt figure in guide 5.4 must exist in the record's C.2, so a rounded headline number
#     cannot drift away from the samples it summarises (or be invented).
python3 tools/tally-gate.py figures "docs/$GUIDE2_SLUG.md" "docs/$RECORD_SLUG.md" \
  || { echo "a figure in guide 5.4 does not appear in record C.2" >&2; exit 1; }

# 6d. changelog gate: one line per version, 25 words at most. The history grew back once already — eleven review
#     passes each appended a paragraph of reasoning that belongs in git, not on the page.
python3 tools/tally-gate.py changelog "docs/$RECORD_SLUG.md" \
  || { echo "a changelog entry is longer than 25 words" >&2; exit 1; }

# 6. index, then a stub for every retired slug, each pointing at the guide.
python3 tools/md2html.py docs/index.md index.html "gbOS86 notes" \
  "Notes on running gbOS86, a patched build of Google's Googlebook OS, on a Dell OptiPlex 7070 Micro." \
  "https://barmynon.github.io/gbos86-notes/index.html"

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

# 8. navigation gate: the index links every report, every report links back, and the 7.0 pair link each
#    other, so no page is reachable only by URL. Every stub resolves.
for slug in "$GUIDE_SLUG" "$GUIDE2_SLUG" "$RECORD_SLUG" "$X1C9_SLUG"; do
  grep -q "href=\"$slug.html\"" index.html || { echo "index does not link $slug.html" >&2; exit 1; }
  grep -q 'href="index.html"' "$slug.html" || { echo "$slug.html does not link back to index.html" >&2; exit 1; }
done
grep -q "href=\"$RECORD_SLUG.html\"" "$GUIDE2_SLUG.html" || { echo "the guide does not link the test record" >&2; exit 1; }
grep -q "href=\"$GUIDE2_SLUG.html\"" "$RECORD_SLUG.html" || { echo "the test record does not link the guide" >&2; exit 1; }
if grep -q "href=\"$PREV_SLUG.html\"" index.html; then
  echo "index still lists the retired edition $PREV_SLUG.html" >&2; exit 1
fi
for slug in "$OLD_SLUG" "$PREV_SLUG"; do
  grep -q "url=$GUIDE_SLUG.html" "$slug.html" || { echo "stub $slug.html does not point at $GUIDE_SLUG.html" >&2; exit 1; }
done

for f in "$OLD_SLUG.html" "$PREV_SLUG.html" index.html; do
  for pat in '192\.168\.' '/home/' 'mss1-max' '100\.[0-9]+\.[0-9]+\.[0-9]+' '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'; do
    if grep -qE "$pat" "$f"; then
      echo "LEAK in $f: $pat" >&2
      exit 1
    fi
  done
done

echo "ok: index.html ($(wc -c < index.html) bytes), stubs $OLD_SLUG.html and $PREV_SLUG.html -> $GUIDE_SLUG.html"
