#!/usr/bin/env python3
"""md2html.py — dependency-free markdown -> standalone HTML renderer for report delivery.

Handles the subset a long technical report actually uses: headings, fenced code, pipe tables,
ordered/unordered lists, horizontal rules, bold/italic/inline code, paragraphs. ASCII diagrams go
into <pre> with white-space:pre and overflow-x:auto so box characters stay aligned and scroll
rather than wrap. Produces one file — inline styles only, with repo-relative image assets (a line that is just
`![caption](path)` becomes a captioned figure), a contents panel built
from the ## headings, and a print stylesheet that drops the panel so Ctrl-P yields a clean PDF.

  usage: md2html.py input.md output.html "Document title" ["description"] ["canonical url"]

Serve the result from a directory an existing web service already exposes rather than opening a new
port; on mss1-max that is ~/mss1-max-hwinfo/static/, which is already allowed to the tailnet on :8090.
"""
import html
import os
import re
import sys

CSS = """
:root { --fg:#e8e6e3; --bg:#14161a; --dim:#9aa4b2; --acc:#7fb0ff; --line:#2a2f38; --code:#0f1115; }
@media (prefers-color-scheme: light) {
  :root { --fg:#1c1f24; --bg:#fbfbfa; --dim:#5b6472; --acc:#1a56b8; --line:#d8dce3; --code:#f3f4f6; }
}
* { box-sizing: border-box; }
body { margin:0; background:var(--bg); color:var(--fg);
  font:16px/1.62 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; }
main { max-width: 980px; margin: 0 auto; padding: 28px 22px 96px; }
h1 { font-size:1.85em; line-height:1.2; margin:.2em 0 .5em; letter-spacing:-.01em; }
h2 { font-size:1.32em; margin:2.1em 0 .6em; padding-top:.55em; border-top:1px solid var(--line); }
h3 { font-size:1.08em; margin:1.7em 0 .45em; color:var(--acc); }
p { margin:.72em 0; }
code { font-family:"SF Mono",ui-monospace,Menlo,Consolas,monospace; font-size:.88em;
  background:var(--code); padding:.12em .35em; border-radius:4px; overflow-wrap:anywhere; }
pre { background:var(--code); border:1px solid var(--line); border-radius:8px; padding:14px 16px;
  overflow-x:auto; margin:1.1em 0; }
pre code { background:none; padding:0; font-size:.8em; line-height:1.5; white-space:pre; }
table { border-collapse:collapse; width:100%; margin:1.2em 0; font-size:.9em; display:block; overflow-x:auto; }
th,td { border:1px solid var(--line); padding:.5em .7em; text-align:left; vertical-align:top; }
th { background:var(--code); font-weight:600; }
hr { border:0; border-top:1px solid var(--line); margin:2.2em 0; }
details { border:1px solid var(--line); border-radius:8px; padding:.55em .95em; margin:.9em 0;
  background:var(--code); }
details summary { cursor:pointer; color:var(--dim); font-size:.92em; }
details[open] summary { margin-bottom:.5em; }
details p { margin:.5em 0; }
ul,ol { margin:.6em 0 .9em; padding-left:1.45em; }
li { margin:.28em 0; }
em { color:var(--dim); font-style:italic; }
nav { border:1px solid var(--line); border-radius:8px; padding:14px 18px; margin:1.4em 0 2.2em;
  background:var(--code); font-size:.9em; }
nav a { color:var(--acc); text-decoration:none; }
nav a:hover { text-decoration:underline; }
nav ol { margin:.4em 0 0; padding-left:1.3em; }
nav li.sub { margin-left:1.05em; list-style-type:circle; font-size:.95em; }
a { color:var(--acc); }
figure { margin:1.5em 0; }
figure img { display:block; width:100%; max-width:600px; height:auto; margin:0 auto; background:#fff;
  border:1px solid var(--line); border-radius:10px; padding:8px; }
figcaption { color:var(--dim); font-size:.88em; text-align:center; margin:.55em auto 0; max-width:600px; }
footer.views { margin-top:3.4em; padding-top:1.1em; border-top:1px solid var(--line);
  color:var(--dim); font-size:.85em; display:flex; flex-wrap:wrap; gap:.5em; align-items:baseline; }
footer.views[hidden] { display:none; }
footer.views b { color:var(--fg); font-weight:600; font-variant-numeric:tabular-nums; }
@media print { body{background:#fff;color:#000} nav,footer.views{display:none} h2{page-break-after:avoid}
  pre,table,figure{page-break-inside:avoid} main{max-width:none} }
"""

# The view counter. Kept out of the markdown so it never enters the sanitised copy or the leak gate, and
# printed on every page the renderer writes (the guide and the index), each with its own key so the counts
# do not mix. Abacus is a dependency-free hit counter with CORS open: one GET increments, one GET reads,
# no account, no cookie.
#
# Two rules keep the number honest and the owner out of it. A tab counts once (sessionStorage), so a reload
# does not inflate it; and any browser that has ever loaded the page with ?noview=1 keeps a localStorage
# flag, reads the count and never increments — so the owner's own reading of his page does not appear in it,
# on every device he sets the flag on. If the service is unreachable the line stays hidden rather than
# showing a number it cannot stand behind.
VIEWS = """<footer class="views" id="views-footer" hidden><b id="views">0</b><span>page views · no cookies · counted once per visit</span></footer>
<script>
(function () {
  var KEY = "__KEY__";
  var foot = document.getElementById("views-footer");
  var num = document.getElementById("views");
  if (!foot || !num || !window.fetch) { return; }
  var seen = false, optout = false;
  try {
    seen = sessionStorage.getItem("gv:" + KEY) === "1";
    if (/[?&]noview=1(&|$)/.test(location.search)) { localStorage.setItem("gv:optout", "1"); }
    optout = localStorage.getItem("gv:optout") === "1";
  } catch (e) {}
  fetch("https://abacus.jasoncameron.dev/" + (seen || optout ? "get" : "hit") + "/gbos86-notes/" + KEY,
        { mode: "cors", cache: "no-store" })
    .then(function (r) { return r.ok ? r.json() : null; })
    .then(function (j) {
      if (!j || typeof j.value !== "number") { return; }
      num.textContent = j.value.toLocaleString("en-GB");
      foot.hidden = false;
      try { sessionStorage.setItem("gv:" + KEY, "1"); } catch (e) {}
    })
    .catch(function () {});
})();
</script>"""


def inline(text: str) -> str:
    """Escape, then apply inline code, links, bold and italic without touching code-span contents.

    Links and autolinks are stashed before escaping so their hrefs survive html.escape; the label is
    formatted with the same inline rules, and code placeholders are restored last because a label may
    legitimately contain a code span.
    """
    held = []
    links = []

    def stash(m):
        held.append(m.group(1))
        return f"\x00{len(held)-1}\x00"

    def stash_link(m):
        links.append(("md", m.group(1), m.group(2)))
        return f"\x01{len(links)-1}\x01"

    def stash_auto(m):
        links.append(("auto", m.group(1), m.group(1)))
        return f"\x02{len(links)-1}\x02"

    text = re.sub(r"`([^`]+)`", stash, text)
    text = re.sub(r"\[\s*([^\]]+?)\s*\]\(\s*([^)\s]+)\s*\)", stash_link, text)
    text = re.sub(r"<((?:https?|mailto):[^>\s]+)>", stash_auto, text)
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![\w*])\*([^*\n]+)\*(?![\w*])", r"<em>\1</em>", text)
    for i, (kind, label, href) in enumerate(links):
        shown = href if kind == "auto" else inline(label)
        text = text.replace(f"\x01{i}\x01", f'<a href="{html.escape(href)}">{shown}</a>')
        text = text.replace(f"\x02{i}\x02", f'<a href="{html.escape(href)}">{shown}</a>')
    for i, code in enumerate(held):
        text = text.replace(f"\x00{i}\x00", f"<code>{html.escape(code, quote=False)}</code>")
    return text


def render(md: str) -> str:
    lines = md.splitlines()
    out, i, in_list = [], 0, None
    while i < len(lines):
        line = lines[i]

        if m := re.match(r"^```\{details\}\s*(.*)$", line):
            summary = m.group(1).strip()
            i += 1
            buf = []
            while i < len(lines) and not lines[i].strip().startswith("```"):
                buf.append(lines[i])
                i += 1
            i += 1
            blocks, cur = [], []
            for bl in buf:
                if bl.strip():
                    cur.append(bl.strip())
                elif cur:
                    blocks.append(" ".join(cur)); cur = []
            if cur:
                blocks.append(" ".join(cur))
            inner = "".join(f"<p>{inline(b)}</p>" for b in blocks)
            out.append(f"<details><summary>{inline(summary)}</summary>\n{inner}</details>")
            continue

        if line.strip().startswith("```"):
            i += 1
            buf = []
            while i < len(lines) and not lines[i].strip().startswith("```"):
                buf.append(lines[i])
                i += 1
            i += 1
            out.append("<pre><code>" + html.escape("\n".join(buf), quote=False) + "</code></pre>")
            continue

        if m := re.fullmatch(r'!\[([^\]]*)\]\(([^)\s]+)(?:\s+"([^"]*)")?\)', line.strip()):
            alt, src, title = m.group(1), m.group(2), m.group(3)
            caption_text = title if title is not None else alt
            cap = f"<figcaption>{inline(caption_text)}</figcaption>" if caption_text else ""
            out.append(
                f'<figure><img src="{html.escape(src)}" alt="{html.escape(alt, quote=True)}"'
                f' loading="lazy">{cap}</figure>'
            )
            i += 1
            continue

        if line.startswith("|") and i + 1 < len(lines) and re.match(r"^\|[\s:|-]+\|$", lines[i + 1].strip()):
            header = [c.strip() for c in line.strip().strip("|").split("|")]
            i += 2
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            t = ["<table><thead><tr>"] + [f"<th>{inline(c)}</th>" for c in header] + ["</tr></thead><tbody>"]
            for r in rows:
                t.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>")
            t.append("</tbody></table>")
            out.append("".join(t))
            continue

        if m := re.match(r"^(#{1,4})\s+(.*)$", line):
            lvl = len(m.group(1))
            out.append(f"<h{lvl}>{inline(m.group(2))}</h{lvl}>")
            i += 1
            continue

        if re.match(r"^-{3,}\s*$", line.strip()):
            out.append("<hr>")
            i += 1
            continue

        if m := re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", line):
            kind = "ol" if m.group(2)[0].isdigit() else "ul"
            if in_list != kind:
                if in_list:
                    out.append(f"</{in_list}>")
                out.append(f"<{kind}>")
                in_list = kind
            item, i = [m.group(3)], i + 1
            # A wrapped bullet is indented continuation text, not a new block. Emitting one <li> per
            # source line splits every multi-line bullet into a one-line item plus a stray paragraph,
            # and bold/italic that crossed the wrap prints its literal markers on the page.
            while i < len(lines):
                nxt = lines[i]
                if not nxt.strip() or not nxt.startswith((" ", "\t")):
                    break
                s = nxt.strip()
                if re.match(r"^([-*]|\d+\.)\s", s) or s.startswith(("|", "```", "#")) \
                        or re.match(r"^-{3,}\s*$", s):
                    break
                item.append(s)
                i += 1
            # A bullet may name its own anchor: "- ❌ {#adb-root} Root from adb: ..." gives the row a
            # stable id, so prose elsewhere can cite the row instead of the chapter it sits in. The
            # status glyph stays first in the source so the checklist still counts by marker.
            lid = ""
            if am := re.match(r"^((?:[✅❌⚠☐]\ufe0f?\s+)?)\{#([\w-]+)\}\s+(.*)$", item[0]):
                lid, item = f' id="{am.group(2)}"', [am.group(1) + am.group(3)] + item[1:]
            out.append(f"<li{lid}>{inline(' '.join(item))}</li>")
            continue
        elif in_list:
            out.append(f"</{in_list}>")
            in_list = None

        if not line.strip():
            i += 1
            continue

        buf = [line]
        i += 1
        while i < len(lines) and lines[i].strip() and not re.match(
                r"^(#{1,4}\s|\||```|-{3,}\s*$|(\s*)([-*]|\d+\.)\s)", lines[i]):
            buf.append(lines[i])
            i += 1
        out.append("<p>" + inline(" ".join(b.strip() for b in buf)) + "</p>")

    if in_list:
        out.append(f"</{in_list}>")
    return "\n".join(out)


def main():
    src, dst, title = sys.argv[1], sys.argv[2], sys.argv[3]
    desc = sys.argv[4] if len(sys.argv) > 4 else ""
    canon = sys.argv[5] if len(sys.argv) > 5 else ""
    md = open(src, encoding="utf-8").read()
    body = render(md)

    def slug(text):
        return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "section"

    def toc_entry(m):
        num, text = m.group(1), m.group(2)
        if num:
            return f'<li><a href="#s{num}">{num}. {html.escape(text)}</a></li>'
        return f'<li><a href="#{slug(text)}">{html.escape(text)}</a></li>'

    # Every second-level heading gets an entry, numbered or not: the appendix and the changelog are
    # sections a reader jumps to, and a contents list that stops at the last numbered chapter reads as
    # if the page ends there. A numbered third-level heading gets a nested entry, because a subsection
    # the prose cites by number is otherwise reachable only by scrolling.
    toc = []
    for line in md.splitlines():
        if m := re.match(r"^## (?:(\d+)\. )?(.+)$", line):
            toc.append(toc_entry(m))
        elif m := re.match(r"^### (\d+)\.(\d+)\s+(.+)$", line):
            a, b, text = m.groups()
            toc.append(f'<li class="sub"><a href="#s{a}-{b}">{a}.{b} {html.escape(text)}</a></li>')
        elif m := re.match(r"^### ([A-Z])\.(\d+)\s+(.+)$", line):
            # An appendix subsection ("### B.1 Ethernet to Wi-Fi failover") is cited by number in prose
            # and the checklist, so it belongs in the contents list beside the chapter subsections.
            whole = f"{m.group(1)}.{m.group(2)} {m.group(3)}"
            toc.append(f'<li class="sub"><a href="#{slug(whole)}">{html.escape(whole)}</a></li>')

    def h2(m):
        num, text = m.group(1), m.group(2)
        if num:
            return f'<h2 id="s{num}">{num}. {text}</h2>'
        return f'<h2 id="{slug(text)}">{text}</h2>'

    body = re.sub(r"<h2>(?:(\d+)\. )?(.*?)</h2>", h2, body)
    # A numbered subsection ("### 2.2 No battery") gets its own anchor, so a checklist line can cite 2.2
    # instead of the whole chapter.
    body = re.sub(r"<h3>(\d+)\.(\d+)\s+(.*?)</h3>",
                  lambda m: f'<h3 id="s{m.group(1)}-{m.group(2)}">{m.group(1)}.{m.group(2)} {m.group(3)}</h3>', body)
    # Any remaining third-level heading — the appendix subsections, "### B.1 …" — gets an anchor derived
    # from its own text, so the contents list and the prose can both link to it. Tags are stripped before
    # slugging so a heading containing a code span still yields a stable id.
    body = re.sub(r"<h3>(.*?)</h3>",
                  lambda m: f'<h3 id="{slug(re.sub(r"<[^>]+>", "", m.group(1)))}">{m.group(1)}</h3>', body)

    # title first, then the contents panel
    if h1 := re.search(r"<h1>(.*?)</h1>", body, re.S):
        body = body.replace(h1.group(0), "", 1)
        titleblock = f"<h1>{h1.group(1)}</h1>"
    else:
        titleblock = f"<h1>{html.escape(title)}</h1>"

    # Counter key per page. The long guide slug is mapped to a short key that was created through the
    # counter's /create endpoint (so it carries an admin key and can be reset); a page with no mapping gets
    # a key named after its own file, created on first hit.
    slugkey = re.sub(r"[^a-z0-9]+", "-", os.path.splitext(os.path.basename(dst))[0].lower()).strip("-") or "page"
    key = {"gbos86-dell7070-micro-guide": "guide"}.get(slugkey, slugkey)

    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
{f'<meta name="description" content="{html.escape(desc, quote=True)}">' if desc else ''}
{f'<link rel="canonical" href="{html.escape(canon, quote=True)}">' if canon else ''}
<title>{html.escape(title)}</title><style>{CSS}</style></head>
<body><main>
{titleblock}
<nav><strong>Contents</strong><ul class="toc">{"".join(toc)}</ul></nav>
{body}
{VIEWS.replace("__KEY__", key)}
</main></body></html>"""
    open(dst, "w", encoding="utf-8").write(page)
    print(f"wrote {dst}: {len(page)} bytes, {len(toc)} contents entries")


if __name__ == "__main__":
    main()
