# gbOS86 notes

Field notes for running Google's Googlebook OS (gbOS86) on non-Google hardware: what breaks, what
the evidence looks like, and which of the published fixes an image actually carries.

## 1. Reports

Each report is one machine: what breaks on it, the counters that decided it, and a section on what
the evidence cannot support.

| Report | Machine | Contents | Date |
|---|---|---|---|
| [Getting gbOS86 working — install and test record](gbos86-dell7070-micro-guide.html) | Dell OptiPlex 7070 Micro (1L) | Install guide, `gbos.cfg` reference, three-state fault checklist, certification, recovery | 1st December 2026 |
| [Getting gbOS86 working — previous edition](dell7070-micro.html) | Dell OptiPlex 7070 Micro (1L) | Fault checklist: audio, fake battery, sleep and wake, windows, network, Play, AI, root | 1st December 2026 |

## 2. How these are built

The prose is authored in markdown outside this repository; `scripts/build.sh` writes the sanitised
copy into `docs/`, renders both pages with `tools/md2html.py`, and fails the build if a private
identifier (LAN address, home path, hostname, MAC) survives, if the document-version header is
missing, or if the renderer drops the section numbers the prose cites. Nothing here is hand-written
HTML.
