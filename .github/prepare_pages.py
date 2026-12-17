"""Подготовить две страницы игры с общим движком и разными пакетами Godot."""

import hashlib
import json
from pathlib import Path
import re


web = Path("build/web")
template = (web / "index.html").read_text(encoding="utf-8")
match = re.search(r"const GODOT_CONFIG = (\{.*?\});", template, re.DOTALL)
if not match:
    raise SystemExit("В экспорте Godot нет GODOT_CONFIG")

for mode, page, pack, link, label in [
    ("3D", "index.html", "index.pck", "2d.html", "Классическая игра в 2D"),
    ("2D", "2d.html", "classic.pck", "./", "Котоград в 3D"),
]:
    data = (web / pack).read_bytes()
    if not data:
        raise SystemExit(f"Пустой пакет {pack}")
    url = f"{pack}?v={hashlib.sha256(data).hexdigest()[:12]}"
    config = json.loads(match[1])
    config["mainPack"] = url
    config["fileSizes"].pop("index.pck")
    config["fileSizes"][url] = len(data)
    config["args"] = ["--", "--pages"]
    html = template[:match.start(1)] + json.dumps(config, separators=(",", ":")) + template[match.end(1):]
    html = html.replace('lang="en"', 'lang="ru"', 1)
    html = html.replace("<title>Котоград</title>", f"<title>Котоград {mode}</title>")
    # Ссылка доступна и на экране загрузки, если браузер не запустил игру.
    html = html.replace('<div id="status">', '<div id="status">'
                        f'<a style="position:absolute;top:16px;right:16px;z-index:1;color:white;'
                        f'font:600 16px system-ui" href="{link}">{label}</a>')
    (web / page).write_text(html, encoding="utf-8")
