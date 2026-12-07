"""Rebuild the standalone deck from source/training/presentation.html.

Writes source/training/dist/presentation-standalone.html (git-ignored) and syncs
the GitHub Pages files (index.html, presentation-standalone.html) at the repo root.

Run on any PC with Python 3 from the repo root:
    python source/training/tools/Build-Standalone.py
"""
import base64
import os
import re
import shutil

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
TRAIN_DIR = os.path.dirname(TOOLS_DIR)
SRC_PATH = os.path.join(TRAIN_DIR, "presentation.html")
DIST_PATH = os.path.join(TRAIN_DIR, "dist", "presentation-standalone.html")
REPO_ROOT = os.path.dirname(os.path.dirname(TRAIN_DIR))
GH_INDEX = os.path.join(REPO_ROOT, "index.html")
GH_STANDALONE = os.path.join(REPO_ROOT, "presentation-standalone.html")

MIME_MAP = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
    ".svg": "image/svg+xml",
    ".gif": "image/gif",
    ".mp4": "video/mp4",
}

def main():
    html = open(SRC_PATH, encoding="utf-8").read()
    cache = {}

    def to_data_uri(rel_path):
        if rel_path in cache:
            return cache[rel_path]
        full = os.path.normpath(os.path.join(TRAIN_DIR, rel_path))
        if not os.path.exists(full):
            raise FileNotFoundError(f"Missing asset: {full}")
        ext = os.path.splitext(full)[1].lower()
        mime = MIME_MAP.get(ext, "application/octet-stream")
        b64 = base64.b64encode(open(full, "rb").read()).decode("ascii")
        uri = f"data:{mime};base64,{b64}"
        cache[rel_path] = uri
        return uri

    standalone = re.sub(
        r'(src|data-lightbox)="(\.\./[^"]+)"',
        lambda m: f'{m.group(1)}="{to_data_uri(m.group(2))}"',
        html,
    )
    for mod in ["01-foundations", "02-ado-and-cli", "03-browser-web-computer-use"]:
        standalone = standalone.replace(
            f"./modules/{mod}.html", f"./modules/{mod}-standalone.html"
        )

    os.makedirs(os.path.dirname(DIST_PATH), exist_ok=True)
    with open(DIST_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write(standalone)
    print(f"Built {DIST_PATH} ({os.path.getsize(DIST_PATH):,} bytes, {len(cache)} assets inlined)")

    if os.path.isdir(os.path.dirname(GH_INDEX)):
        gh_html = standalone.replace(
            "<head>\n", '<head>\n  <meta name="robots" content="noindex, nofollow" />\n', 1
        )
        for p in (GH_INDEX, GH_STANDALONE):
            with open(p, "w", encoding="utf-8", newline="\n") as f:
                f.write(gh_html)
        print("Synced repo-root index.html and presentation-standalone.html")

    # Videos/posters referenced as ./assets/* are too large to inline; copy them next to each built HTML.
    src_assets = os.path.join(TRAIN_DIR, "assets")
    if os.path.isdir(src_assets):
        for dest_root in (os.path.dirname(DIST_PATH), REPO_ROOT):
            dest = os.path.join(dest_root, "assets")
            os.makedirs(dest, exist_ok=True)
            for name in os.listdir(src_assets):
                shutil.copy2(os.path.join(src_assets, name), os.path.join(dest, name))
        print(f"Copied {len(os.listdir(src_assets))} files from {src_assets} to dist/assets and repo-root assets/")

if __name__ == "__main__":
    main()
