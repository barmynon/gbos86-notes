#!/usr/bin/env python3
"""Tally gate.

The headline of a report is a claim about the rows beneath it:

    **44 of 74 checks pass — 59%** · ✅ 44 proved · ⚠ 5 partial · ❌ 10 known failures ·
    N/A 4 out of scope · ☐ 11 not tested

and a sentence claiming how many of those rows carry the dagger. Nothing in the prose stops a row
changing verdict while the headline stays where it was, and that is the one error a reader cannot
catch by reading the page. This counts the rows and fails on any disagreement: each status, the
total, the percentage, and the dagger count.

    tally-gate.py row  <report.md>              one document against its own headline
    tally-gate.py pair <guide.md> <record.md>   the guide's summary counts against the record's rows

Exit status is non-zero on any mismatch, with the arithmetic printed, because a warning here is
skipped under time pressure.
"""
import re
import sys
import pathlib

MARKERS = ["✅", "⚠", "❌", "☐", "N/A"]
LABEL = {"✅": "proved", "⚠": "partial", "❌": "known failures", "☐": "not tested", "N/A": "out of scope"}
ROW_RE = re.compile(r"^- (✅|⚠|❌|☐|N/A)")

ONES = ("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen "
        "fifteen sixteen seventeen eighteen nineteen").split()
TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()


def words(n):
    """Spell a small number the way the prose does: thirty-one, nine, seventy-four."""
    if n < 20:
        return ONES[n]
    if n < 100:
        tens, one = divmod(n, 10)
        return TENS[tens] + ("-" + ONES[one] if one else "")
    return str(n)


def count_rows(path):
    counts = dict.fromkeys(MARKERS, 0)
    daggers = 0
    for line in pathlib.Path(path).read_text(encoding="utf-8").splitlines():
        m = ROW_RE.match(line)
        if m:
            counts[m.group(1)] += 1
            if "†" in line:
                daggers += 1
    return counts, daggers


def headline(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    m = re.search(r"\*\*(\d+) of (\d+) checks pass — (\d+)%\*\*(.*?)\n\n", text, re.S)
    if not m:
        return None
    head: dict[str, int | None] = {"pass": int(m.group(1)), "total": int(m.group(2)),
                                    "percent": int(m.group(3))}
    body = m.group(4)
    for marker in MARKERS:
        found = re.search(re.escape(marker) + r"\s*(\d+)", body)
        head[marker] = int(found.group(1)) if found else None
    return head


def check_row(path):
    counts, daggers = count_rows(path)
    head = headline(path)
    if head is None:
        if sum(counts.values()) == 0:
            return []                      # a page with no checklist, nothing to claim
        return [f"{path}: rows present but no '* of * checks pass' headline"]
    errors = []
    total_rows = sum(counts.values())
    if total_rows != head["total"]:
        errors.append(f"total: headline says {head['total']}, rows count {total_rows}")
    if counts["✅"] != head["pass"]:
        errors.append(f"pass: headline says {head['pass']}, rows count {counts['✅']}")
    numbered = [m for m in MARKERS if head[m] is not None]
    if numbered and len(numbered) != len(MARKERS):
        missing = ", ".join(m for m in MARKERS if head[m] is None)
        errors.append(f"the headline numbers some markers but not others (missing: {missing})")
    for marker in numbered:
        if head[marker] != counts[marker]:
            errors.append(f"{marker} ({LABEL[marker]}): headline says {head[marker]}, rows count {counts[marker]}")
    if numbered:
        stated = sum(head[m] for m in MARKERS if head[m] is not None)
        if stated != head["total"]:
            errors.append(f"the headline's five counts add to {stated}, but its total is {head['total']}")
    if head["total"]:
        want = round(head["pass"] * 100 / head["total"])
        if want != head["percent"]:
            errors.append(f"percentage: {head['pass']}/{head['total']} is {want}%, headline says {head['percent']}%")
    text = pathlib.Path(path).read_text(encoding="utf-8")
    m = re.search(r"\b([A-Za-z][a-z-]*) rows carry (?:it|the dagger)", text)
    if m and m.group(1).lower() != words(daggers):
        errors.append(f"dagger count: prose says '{m.group(1)}', {daggers} rows carry †")
    return errors


def check_pair(guide, record):
    errors = []
    counts, _ = count_rows(record)
    text = pathlib.Path(guide).read_text(encoding="utf-8")
    pairs = [("Broken", "❌"), ("Partial", "⚠"), ("N/A", "N/A"), ("Not tested", "☐")]
    for label, marker in pairs:
        m = re.search(r"\*\*" + re.escape(label) + r"\*\*\s*\((\d+)\)", text)
        if not m:
            errors.append(f"{guide}: no '{label} (n)' summary line")
            continue
        if int(m.group(1)) != counts[marker]:
            errors.append(f"{label}: guide says {m.group(1)}, record's rows count {counts[marker]} ({marker})")
    return errors



def guide_power_figures(guide, record):
    """Every watt figure in the guide's power section must exist in the record's C.2 table.

    The guide is deliberately rounded (2.6 W, about 15 W, about 90 W); the record holds the samples. So a match is
    a record value within 1 W of the guide's rounded figure, which still catches a guide number that was never
    measured rather than merely re-rounded.
    """
    import re as _re
    gtext = pathlib.Path(guide).read_text(encoding="utf-8")
    m = _re.search(r"### 5\.4 .*?(?=\n## )", gtext, _re.S)
    if not m:
        return ["guide: no section 5.4 to check"]
    rtext = pathlib.Path(record).read_text(encoding="utf-8")
    c2 = _re.search(r"### C\.2 .*?(?=\n### )", rtext, _re.S)
    if not c2:
        return ["record: no section C.2 to check against"]
    claimed = [float(x) for x in _re.findall(r"(\d+(?:\.\d+)?)\s*W\b", m.group(0))]
    measured = [float(x) for x in _re.findall(r"(\d+(?:\.\d+)?)\s*W\b", c2.group(0))]
    errors = []
    for v in claimed:
        if not any(abs(v - x) <= 1.0 for x in measured):
            errors.append(f"guide 5.4 claims {v:g} W, which no reading in C.2 is within 1 W of")
    return errors



def changelog_length(path, limit=25):
    """Fail if any changelog entry exceeds the word limit.

    The history grew back once already: eleven review passes each appended a paragraph of reasoning that belongs
    in git, not on the page. One line per version is the rule, and this is what enforces it. Entries are the
    "- **" line plus its indented continuation; trailing prose (the footer) is not part of the last entry.
    """
    import re as _re
    lines = pathlib.Path(path).read_text(encoding="utf-8").splitlines()
    try:
        start = next(i for i, l in enumerate(lines) if l.strip() == "## Changelog")
    except StopIteration:
        return ["no changelog section found"]
    errors = []
    cur_label, cur_words = None, 0

    def close():
        if cur_label and cur_words > limit:
            errors.append(f"changelog {cur_label}: {cur_words} words, limit {limit}")

    for line in lines[start + 1:]:
        if line.startswith("- **"):
            close()
            m = _re.match(r"- \*\*([^*]+)\*\*\s*(.*)", line)
            cur_label = m.group(1).strip() if m else "?"
            cur_words = len(m.group(2).split()) if m else 0
        elif line.startswith("  ") and cur_label:
            cur_words += len(line.split())
        else:
            close()
            cur_label, cur_words = None, 0
    close()
    return errors

def main(argv):
    if len(argv) >= 3 and argv[1] == "row":
        errors = check_row(argv[2])
    elif len(argv) >= 4 and argv[1] == "pair":
        errors = check_pair(argv[2], argv[3])
    elif len(argv) >= 4 and argv[1] == "figures":
        errors = guide_power_figures(argv[2], argv[3])
    elif len(argv) >= 3 and argv[1] == "changelog":
        errors = changelog_length(argv[2])
    else:
        print((__doc__ or "").strip(), file=sys.stderr)
        return 2
    for e in errors:
        print("tally gate: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
