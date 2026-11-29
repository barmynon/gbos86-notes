# gbOS86 notes

Field notes for running Google's Googlebook OS (gbOS86) on non-Google hardware: what breaks, what
the evidence looks like, and which of the published fixes an image actually carries.

## 1. Reports

Each report is one machine and one symptom, with the counters that decided it and a section on what
the evidence cannot support.

| Report | Machine | Symptom | Date |
|---|---|---|---|
| [Silent audio](dell7070-silent-audio.html) | Dell OptiPlex 7070 All-in-One | No sound on any output at boot | 29th November 2026 |

## 2. How these are built

The prose is authored in markdown outside this repository; `scripts/build.sh` writes the sanitised
copy into `docs/`, renders both pages with `tools/md2html.py`, and fails the build if a private
identifier (LAN address, home path, hostname, MAC) survives, if the header version disagrees with
the newest history row, or if the renderer drops the section numbers the prose cites. Nothing here
is hand-written HTML.
