#!/usr/bin/env python3
"""Build a static screenshot gallery from `xcresulttool export attachments` output.

Reads <attachments>/manifest.json, copies screenshot files to <output>/ with
stable names derived from the XCTAttachment name, and writes gallery.html.
"""
from __future__ import annotations

import argparse
import html
import json
import re
import shutil
from pathlib import Path


def walk_attachment_records(node, records):
    if isinstance(node, dict):
        if "exportedFileName" in node and isinstance(node["exportedFileName"], str):
            records.append(node)
        for value in node.values():
            walk_attachment_records(value, records)
    elif isinstance(node, list):
        for item in node:
            walk_attachment_records(item, records)


def pretty_name(record: dict, exported: Path) -> str:
    raw = (
        record.get("suggestedHumanReadableName")
        or record.get("name")
        or record.get("attachmentName")
        or exported.stem
    )
    raw = Path(str(raw)).name
    # XCTest often appends suffixes like "_0_3F2A....png".
    raw = re.sub(r"_\d+_[0-9A-Fa-f-]{8,}(?=\.[A-Za-z0-9]+$)", "", raw)
    raw = re.sub(r"[^A-Za-z0-9._-]+", "-", raw).strip("-") or exported.name
    if Path(raw).suffix.lower() not in {".png", ".jpg", ".jpeg", ".heic"}:
        raw += exported.suffix or ".png"
    return raw


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--attachments", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--html", required=True)
    args = parser.parse_args()

    attachments_dir = Path(args.attachments)
    output_dir = Path(args.output)
    manifest_path = attachments_dir / "manifest.json"
    output_dir.mkdir(parents=True, exist_ok=True)

    records = []
    if manifest_path.exists():
        walk_attachment_records(json.loads(manifest_path.read_text(encoding="utf-8")), records)

    selected = []
    seen = set()
    for record in records:
        exported = attachments_dir / record["exportedFileName"]
        if not exported.is_file() or exported.suffix.lower() not in {".png", ".jpg", ".jpeg"}:
            continue
        if exported.name in seen:
            continue
        seen.add(exported.name)
        selected.append((pretty_name(record, exported), exported))

    if not selected:
        # Fallback: use every image in the export directory, newest names last.
        for exported in sorted(attachments_dir.glob("*")):
            if exported.suffix.lower() in {".png", ".jpg", ".jpeg"}:
                selected.append((exported.name, exported))

    selected.sort(key=lambda item: item[0])
    images = []
    for index, (name, source) in enumerate(selected, start=1):
        destination_name = f"{index:02d}-{name}"
        destination = output_dir / destination_name
        shutil.copy2(source, destination)
        images.append((name, destination_name))

    cards = "\n".join(
        f'<figure><img src="screenshots/gallery/{html.escape(dst)}" alt="{html.escape(name)}">'
        f"<figcaption>{html.escape(name)}</figcaption></figure>"
        for name, dst in images
    )
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>FocusGarden screenshot gallery</title>
<style>
  :root {{ color-scheme: light dark; }}
  body {{ font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; margin: 0; padding: 32px; background: #f5f5f7; color: #1d1d1f; }}
  h1 {{ font-size: 24px; margin: 0 0 8px; }}
  p {{ color: #6e6e73; margin: 0 0 24px; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(260px, 1fr)); gap: 24px; }}
  figure {{ margin: 0; background: #fff; border-radius: 18px; padding: 16px; box-shadow: 0 6px 24px rgba(0,0,0,.08); }}
  img {{ width: 100%; height: auto; border-radius: 10px; display: block; }}
  figcaption {{ margin-top: 12px; font-size: 14px; color: #1d1d1f; word-break: break-word; }}
  @media (prefers-color-scheme: dark) {{
    body {{ background: #111; color: #f5f5f7; }}
    figure {{ background: #1c1c1e; }}
    figcaption {{ color: #f5f5f7; }}
    p {{ color: #98989d; }}
  }}
</style>
</head>
<body>
<h1>FocusGarden simulator screenshots</h1>
<p>{len(images)} screenshot(s). Generated from the XCUITest .xcresult attachments.</p>
<div class="grid">
{cards}
</div>
</body>
</html>
"""
    Path(args.html).write_text(page, encoding="utf-8")
    print(f"Wrote {len(images)} screenshot(s) to {output_dir} and {args.html}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
