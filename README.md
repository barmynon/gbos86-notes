# gbOS86 notes

Published pages: <https://barmynon.github.io/gbos86-notes/>

Source of truth for each report lives outside this repository (under `~/docs/` on the authoring
machine); this repository holds the sanitised markdown in `docs/` and the rendered HTML at the root.

    scripts/build.sh      sanitise + render + gates (leak, version, navigation, heading numbers)
    tools/md2html.py      dependency-free markdown renderer, keeps the N. in each heading
    docs/*.md             sanitised sources, committed as built
    *.html                rendered pages served by GitHub Pages
