#!/bin/bash
# =====================================================================
# docs/make_pdf.sh - convert docs/Project_Report.md into
#                    docs/Project_Report.pdf
#
# How it works:
#   1. A Python virtual environment is created in the hidden folder .venv
#      (in the project folder, ignored by git).
#   2. The packages "markdown" (Markdown -> HTML) and "weasyprint"
#      (HTML + CSS -> PDF) are installed into it with pip.
#   3. A small Python program (below, between the two PY lines) builds
#      the HTML: a title page, a table of contents and the report, styled
#      with CSS (A4, page numbers, monospace code and tables), and saves
#      the PDF. Screenshots from docs/screenshots/ are shown if they exist.
#
# The script never uses sudo. If a system package is missing it prints
# the exact "sudo apt install ..." command for you to run yourself.
#
# Usage:  bash docs/make_pdf.sh      (or ./docs/make_pdf.sh)
# =====================================================================

# Go to the project folder (the parent of docs/), wherever we start from.
cd "$(dirname "$0")/.." || exit 1

VENV=".venv"
INPUT="docs/Project_Report.md"
OUTPUT="docs/Project_Report.pdf"

# ---------------------------------------------------------------------
# Step 1: check the system requirements (no sudo here, only checks).
# ---------------------------------------------------------------------
if ! command -v python3 > /dev/null 2>&1; then
    echo "Error: python3 is not installed."
    echo "Run:   sudo apt install python3"
    exit 1
fi

if [ ! -f "$INPUT" ]; then
    echo "Error: $INPUT not found."
    exit 1
fi

# WeasyPrint draws text with the Pango library.
if ! ldconfig -p | grep -q "libpango-1.0.so"; then
    echo "Error: the Pango library (needed by WeasyPrint) is missing."
    echo "Run:   sudo apt install libpango-1.0-0 libpangoft2-1.0-0"
    exit 1
fi

# ---------------------------------------------------------------------
# Step 2: create the virtual environment once.
# On Ubuntu "python3 -m venv" needs the package python3-venv
# (it provides "ensurepip", which puts pip into the new environment).
# ---------------------------------------------------------------------
if [ ! -x "$VENV/bin/pip" ]; then
    rm -rf "$VENV"                       # remove a half-made .venv, if any
    echo "Creating virtual environment in $VENV ..."
    if ! python3 -m venv "$VENV" > /dev/null 2>&1; then
        rm -rf "$VENV"
        echo "Error: could not create a Python virtual environment."
        echo "Run:   sudo apt install python3-venv"
        echo "Then run this script again."
        exit 1
    fi
fi

# ---------------------------------------------------------------------
# Step 3: install the Python packages once (only if they are missing).
# ---------------------------------------------------------------------
if ! "$VENV/bin/python" -c "import markdown, weasyprint" > /dev/null 2>&1; then
    echo "Installing markdown and weasyprint into $VENV ..."
    if ! "$VENV/bin/pip" install --quiet --disable-pip-version-check markdown weasyprint; then
        echo "Error: pip could not install the packages (check the internet connection)."
        exit 1
    fi
fi

# ---------------------------------------------------------------------
# Step 4: build the PDF with Python.
# The text between <<'PY' and PY is a Python program given to the
# Python of the virtual environment. The quotes around 'PY' mean Bash
# does not change anything inside it.
# ---------------------------------------------------------------------
echo "Building $OUTPUT ..."
"$VENV/bin/python" - "$INPUT" "$OUTPUT" <<'PY'
import html
import os
import re
import sys

import markdown
from weasyprint import HTML

md_file, pdf_file = sys.argv[1], sys.argv[2]
text = open(md_file, encoding="utf-8").read()


def table_value(label):
    """Read a value from the info table in section 1, e.g. '| **Course** | ... |'."""
    m = re.search(r"\|\s*\*\*" + re.escape(label) + r"\*\*\s*\|\s*(.+?)\s*\|", text)
    return m.group(1).strip() if m else ""


# ----- Title page values, taken from the report itself -----
title = "OS Simulator"
subtitle = "A GUI-based Operating System Simulator using Bash, Zenity, Python 3 and Linux Commands"
info = [(label, table_value(label)) for label in
        ("Student Name", "Student ID", "Course", "Semester", "University", "Lab", "Version")]

# The report starts with "# Project Report ..." - the title page replaces it.
body_md = re.sub(r"\A# .*\n", "", text)

# ----- Markdown -> HTML -----
# tables       : Markdown tables
# fenced_code  : ``` code blocks
# toc          : gives every heading an id (used by the table of contents)
md = markdown.Markdown(extensions=["tables", "fenced_code", "toc", "sane_lists"])
body_html = md.convert(body_md)


def show_screenshot(match):
    """Replace a screenshot file name with the image, if the file exists."""
    path = html.unescape(match.group(1))
    if os.path.isfile(path):
        return ('<img class="shot" src="%s" alt="%s"><br><code>%s</code>'
                % (os.path.abspath(path), path, path))
    return '<code>%s</code><br><span class="missing">(screenshot not added yet)</span>' % path


body_html = re.sub(r"<code>(docs/screenshots/[\w.-]+\.png)</code>", show_screenshot, body_html)

# Images written as ![..](screenshots/x.png) are relative to docs/, but the
# PDF is built from the project folder, so add "docs/" and the "shot" style.
body_html = body_html.replace('src="screenshots/', 'class="shot" src="docs/screenshots/')

# "**Figure n: ...**" followed by an image becomes one <figure>, so the
# caption and the image always stay together on the same page.
body_html = re.sub(r"<p><strong>(Figure [^<]+)</strong></p>\s*<p>(<img [^>]+>)</p>",
                   r"<figure>\2<figcaption>\1</figcaption></figure>", body_html)


def fit_code_block(match):
    """
    Code blocks are never wrapped (wrapping would break diagrams and
    Gantt charts). If the longest line is too wide for the page, the font
    is made just small enough to fit: the text area is about 466 pt wide
    and one DejaVu Sans Mono character is 0.602 x the font size.
    """
    code = html.unescape(re.sub(r"<[^>]+>", "", match.group(0)))
    longest = max(len(line) for line in code.split("\n"))
    size = min(8.5, 466 / (0.602 * max(longest, 1)))
    return match.group(0).replace("<pre>", '<pre style="font-size: %.1fpt">' % size, 1)


body_html = re.sub(r"<pre>.*?</pre>", fit_code_block, body_html, flags=re.S)

# ----- Table of contents: one line per "## n. Section" heading -----
toc_items = []
for anchor, name in re.findall(r'<h2 id="([^"]+)">(.*?)</h2>', body_html):
    toc_items.append('<li><a href="#%s">%s</a></li>' % (anchor, name))
toc_html = "<h1 class='toc-title'>Table of Contents</h1><ul class='toc'>%s</ul>" % "".join(toc_items)

rows = "".join("<tr><th>%s</th><td>%s</td></tr>" % (k, html.escape(v)) for k, v in info if v)
title_html = """
<section class="title-page">
  <div class="course">CSC-203 Operating Systems &middot; Fall 2026 &middot; UIT University</div>
  <h1 class="main-title">%s</h1>
  <div class="subtitle">%s</div>
  <div class="kind">Project Report</div>
  <table class="info">%s</table>
</section>
""" % (title, subtitle, rows)

# ----- Page layout and styles (CSS) -----
css = """
@page {
    size: A4;
    margin: 2.2cm 2cm 2.2cm 2cm;
    @bottom-center { content: "Page " counter(page) " of " counter(pages);
                     font: 9pt "DejaVu Sans"; color: #666; }
    @top-right     { content: "OS Simulator - Project Report";
                     font: 9pt "DejaVu Sans"; color: #999; }
}
@page :first { @bottom-center { content: none; } @top-right { content: none; } }

body  { font-family: "DejaVu Serif", serif; font-size: 11.5pt; line-height: 1.45; color: #222; }
h1, h2, h3 { font-family: "DejaVu Sans", sans-serif; color: #1a3d6d; break-after: avoid; }
h2    { font-size: 16pt; border-bottom: 2px solid #1a3d6d; padding-bottom: 3pt; margin-top: 22pt; }
h3    { font-size: 13pt; margin-top: 16pt; }
hr    { display: none; }
a     { color: #1a3d6d; text-decoration: none; }
blockquote { margin: 8pt 0; padding: 6pt 10pt; background: #eef3fa; border-left: 4px solid #1a3d6d; }

/* Code: monospace, light background, never split across pages */
pre   { font-family: "DejaVu Sans Mono", monospace; font-size: 8.5pt; line-height: 1.3;
        background: #f5f5f5; border: 1px solid #ddd; border-radius: 4px; padding: 8pt;
        white-space: pre; break-inside: avoid; }
code  { font-family: "DejaVu Sans Mono", monospace; font-size: 9.5pt; }
pre code { font-size: inherit; }   /* code blocks use the size set on <pre> */

/* Tables: monospace, borders, header row coloured */
table { border-collapse: collapse; width: 100%; margin: 8pt 0;
        font-family: "DejaVu Sans Mono", monospace; font-size: 8.5pt; }
th, td { border: 1px solid #bbb; padding: 4pt 6pt; text-align: left; vertical-align: top; }
th    { background: #1a3d6d; color: white; }
tr:nth-child(even) td { background: #f3f6fa; }
tr    { break-inside: avoid; }

img.shot { max-width: 100%; max-height: 9cm; border: 1px solid #ccc; }
figure   { margin: 12pt 0; text-align: center; break-inside: avoid; }
figcaption { font-family: "DejaVu Sans", sans-serif; font-size: 10pt; font-weight: bold;
             color: #1a3d6d; margin-top: 4pt; }
.missing { color: #999; font-style: italic; font-family: "DejaVu Sans", sans-serif; }

/* Title page */
.title-page { text-align: center; padding-top: 3cm; break-after: page; }
.course     { font-family: "DejaVu Sans", sans-serif; color: #666; font-size: 11pt; }
.main-title { font-size: 34pt; margin: 1.2cm 0 0.4cm 0; }
.subtitle   { font-size: 13pt; color: #444; margin: 0 1.5cm; }
.kind       { font-family: "DejaVu Sans", sans-serif; font-size: 16pt; color: #1a3d6d;
              margin: 1.2cm 0; letter-spacing: 2pt; text-transform: uppercase; }
table.info  { width: 70%; margin: 1cm auto 0 auto; font-family: "DejaVu Sans", sans-serif; font-size: 11pt; }
table.info th { background: #eef3fa; color: #1a3d6d; width: 40%; }
table.info td { background: white; }

/* Table of contents with page numbers */
.toc-title { font-size: 20pt; }
ul.toc     { list-style: none; padding: 0; font-family: "DejaVu Sans", sans-serif; font-size: 11.5pt; }
ul.toc li  { margin: 5pt 0; border-bottom: 1px dotted #bbb; }
ul.toc a::after { content: target-counter(attr(href), page); float: right; }
.toc-page  { break-after: page; }
"""

page = """<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>OS Simulator - Project Report</title>
<style>%s</style></head>
<body>%s<section class="toc-page">%s</section>%s</body></html>
""" % (css, title_html, toc_html, body_html)

# base_url lets WeasyPrint find files relative to the project folder.
HTML(string=page, base_url=os.getcwd()).write_pdf(pdf_file)
print("PDF created: " + os.path.abspath(pdf_file))
PY
