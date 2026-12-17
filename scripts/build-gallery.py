#!/usr/bin/env python3
"""Build a static screenshot/video gallery from xcresulttool attachment exports.

Reads <attachments>/manifest.json, keeps the named, successful XCTest
attachments (plus the host-side simctl-home.png if present), ignores XCTest's
automatic failure diagnostics (they stay in xcattachments/), copies media to
<output>/ with stable names, and writes gallery.html.
"""
from __future__ import annotations

import argparse
import html
import json
import re
import shutil
from pathlib import Path

IMAGE_SUFFIXES = {".png", ".jpg", ".jpeg"}
VIDEO_SUFFIXES = {".mp4", ".mov", ".m4v"}
IGNORED_PREFIXES = ("App Screenshot", "Element Screenshot", "Complete Issue Description", "Screenshot_")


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
    if Path(raw).suffix.lower() not in IMAGE_SUFFIXES | VIDEO_SUFFIXES:
        raw += exported.suffix or ".png"
    return raw


def human_title(name: str) -> str:
    stem = Path(name).stem
    stem = re.sub(r"^\d+-", "", stem)
    stem = stem.replace("_", " ").replace("-", " ").strip()
    return stem.title() if stem else name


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

    images = []
    videos = []
    seen = set()
    for record in records:
        exported = attachments_dir / record["exportedFileName"]
        if not exported.is_file() or exported.name in seen:
            continue
        suffix = exported.suffix.lower()
        if suffix not in IMAGE_SUFFIXES | VIDEO_SUFFIXES:
            continue
        suggested = str(record.get("suggestedHumanReadableName") or record.get("name") or "")
        if record.get("isAssociatedWithFailure") or suggested.startswith(IGNORED_PREFIXES):
            continue
        seen.add(exported.name)
        name = pretty_name(record, exported)
        if suffix in IMAGE_SUFFIXES:
            images.append((name, exported))
        else:
            videos.append((name, exported))

    if not images and not videos:
        # Fallback: use every image in the export directory, sorted by name.
        for exported in sorted(attachments_dir.glob("*")):
            if exported.suffix.lower() in IMAGE_SUFFIXES:
                images.append((exported.name, exported))

    images.sort(key=lambda item: item[0])
    videos.sort(key=lambda item: item[0])

    image_items = []
    host_shot = attachments_dir.parent / "simctl-home.png"
    if host_shot.is_file():
        destination = output_dir / "00-simctl-home.png"
        shutil.copy2(host_shot, destination)
        image_items.append(("simctl-home", "00-simctl-home.png"))

    for name, source in images:
        # Keep the test's own "01-home-idle" ordering; prefix only unnamed shots.
        destination_name = name if name[:1].isdigit() else f"{len(image_items):02d}-{name}"
        shutil.copy2(source, output_dir / destination_name)
        image_items.append((name, destination_name))

    video_items = []
    if videos:
        video_dir = output_dir / "videos"
        video_dir.mkdir(parents=True, exist_ok=True)
        for index, (name, source) in enumerate(videos, start=1):
            destination_name = f"{index:02d}-{name}"
            shutil.copy2(source, video_dir / destination_name)
            video_items.append((name, f"videos/{destination_name}"))

    host_video = attachments_dir.parent / "simctl-home.mp4"
    if host_video.is_file():
        video_dir = output_dir / "videos"
        video_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(host_video, video_dir / "00-simctl-home.mp4")
        video_items.insert(0, ("simctl-home-demo", "videos/00-simctl-home.mp4"))

    cards = "\n".join(
        f'<figure><img src="screenshots/gallery/{html.escape(dst)}" alt="{html.escape(name)}" loading="lazy">'
        f"<figcaption>{html.escape(human_title(name))} <code>{html.escape(name)}</code></figcaption></figure>"
        for name, dst in image_items
    )
    video_cards = "\n".join(
        f'<figure class="video"><video controls preload="metadata" src="screenshots/gallery/{html.escape(dst)}"></video>'
        f"<figcaption>{html.escape(human_title(name))} <code>{html.escape(name)}</code></figcaption></figure>"
        for name, dst in video_items
    )
    video_section = (
        f'<h2>Screen recordings</h2><div class="grid">{video_cards}</div>' if video_items else ""
    )
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>FocusGarden simulator gallery</title>
<style>
  :root {{ color-scheme: light dark; }}
  * {{ box-sizing: border-box; }}
  body {{ font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; margin: 0; padding: 32px; background: #f5f5f7; color: #1d1d1f; }}
  h1 {{ font-size: 26px; margin: 0 0 8px; }}
  h2 {{ font-size: 20px; margin: 36px 0 16px; }}
  p {{ color: #6e6e73; margin: 0 0 24px; line-height: 1.45; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 24px; align-items: start; }}
  figure {{ margin: 0; background: #fff; border-radius: 18px; padding: 14px; box-shadow: 0 6px 24px rgba(0,0,0,.08); }}
  img, video {{ width: 100%; height: auto; border-radius: 10px; display: block; background: #000; }}
  figcaption {{ margin-top: 12px; font-size: 14px; line-height: 1.35; }}
  code {{ display: block; margin-top: 4px; font-size: 12px; color: #6e6e73; word-break: break-word; }}
  @media (prefers-color-scheme: dark) {{
    body {{ background: #111; color: #f5f5f7; }}
    figure {{ background: #1c1c1e; }}
    p, code {{ color: #98989d; }}
  }}
</style>
</head>
<body>
<h1>FocusGarden simulator gallery</h1>
<p>{len(image_items)} screenshot(s) and {len(video_items)} screen recording(s). Named XCTest attachments from a successful run; automatic failure diagnostics remain in <code>screenshots/xcattachments/</code>.</p>
<div class="grid">
{cards}
</div>
{video_section}
</body>
</html>
"""
    Path(args.html).write_text(page, encoding="utf-8")
    print(f"Wrote {len(image_items)} image(s) and {len(video_items)} video(s) to {output_dir} and {args.html}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
