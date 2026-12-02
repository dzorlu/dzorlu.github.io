"""Fail the render if the home page lost the posts listed in posts/external.yml.

A partial render (`quarto render <one post>`) in a checkout that never rendered
index.qmd rebuilds _site/index.html without the external.yml entries. Publishing
that _site with --no-render removes those posts from the home page.
"""
import os, re, sys

index = "_site/index.html"
if not os.path.exists(index):
    sys.exit(0)
paths = re.findall(r"^\s*path:\s*(\S+)", open("posts/external.yml").read(), re.M)
html = open(index).read()
missing = [p for p in paths if p not in html]
if missing:
    sys.exit(
        "ERROR: _site/index.html is missing posts from posts/external.yml: "
        + ", ".join(missing)
        + "\nRun `quarto render index.qmd` (or a full `quarto render`) before publishing."
    )
