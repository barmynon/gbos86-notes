# gbOS86 notes

Field notes for running Google's Googlebook OS (gbOS86) on non-Google hardware: what breaks, what
the evidence looks like, and which of the published fixes an image actually carries.

## 1. Reports

Each report is one machine. From 5th December 2026 the 7070 Micro is published as two pages — a guide and
the test record behind it — and the earlier single-page edition stays online, kept level with the pair,
where links already point at it. The dates below are therefore all revisions of the same day rather than
the day each page first appeared: the split itself landed on 5th December, and both halves have been revised
since.

| Report | Machine | Contents | Date |
|---|---|---|---|
| [Install guide](gbos86-7070-micro-guide.html) | Dell OptiPlex 7070 Micro (1L) | BIOS, the installer, the three desktop quirks and their fixes, `gbos.cfg`, certification, security, recovery | 8th December 2026 |
| [Test record](gbos86-7070-micro-test-record.html) | Dell OptiPlex 7070 Micro (1L) | 75 graded checks, the evidence behind them, three appendices, changelog | 8th December 2026 |
| [Single-page edition (6.57, superseded)](gbos86-dell7070-micro-guide.html) | Dell OptiPlex 7070 Micro (1L) | The one-page install guide and test record — superseded by the pair above, but kept current with it | 8th December 2026 |
| [Test record: X1 Carbon Gen 9](gbos86-x1c9-test-record.html) | Lenovo ThinkPad X1 Carbon Gen 9 | A new project: clean 286.R2 image with none of the 7070 workarounds, and the Synaptics fingerprint HAL it needs | 9th December 2026 |

The edition's filename still carries the older `dell7070-micro` form and the pair use `7070-micro`; that is
deliberate, because the edition's address predates the split and is left alone so existing links keep working.

## 2. How these are built

The prose is authored in markdown outside this repository; `scripts/build.sh` writes the sanitised
copy into `docs/`, renders the page with `tools/md2html.py`, and fails the build if a private
identifier (LAN address, home path, hostname, MAC) survives, if the document-version header is
missing, or if the renderer drops the section numbers the prose cites. Nothing here is hand-written
HTML.
