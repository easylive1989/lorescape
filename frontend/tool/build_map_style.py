#!/usr/bin/env python3
"""把 OpenFreeMap 的 positron 樣式重新上色成 Lorescape 的淺色與深色兩份。

產出 `assets/map/lorescape_style_light.json` 與 `lorescape_style_dark.json`，由
`mapStyleProvider` 讀取（見 `lib/features/explore/providers.dart`）。色票與
`lib/app/config/lorescape_tokens.dart` 同源。

用法（只需 stdlib）：

    python3 tool/build_map_style.py

上游 positron 更新後重跑即可。若上游新增了未列在 `COLOUR_MAP` 的顏色，腳本會
**直接失敗**並列出來——寧可噴錯，也不要默默留下一塊冷灰色破壞整頁調性。

選型與授權義務見 `docs/adr/0005-map-tile-provider.md`。
"""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

SOURCE_STYLE_URL = "https://tiles.openfreemap.org/styles/positron"
OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets/map"
VARIANTS = ("light", "dark")
# 深色版的文字光暈：上游與道路內線同一個白，深色下光暈要跟著底色走。
DARK_TEXT_HALO = "rgba(18,18,42,0.85)"

# positron 的原色 →（淺色, 深色）。
# 註解寫的是該顏色在地圖上的角色，方便日後調整時知道動到什麼。
COLOUR_MAP: dict[str, tuple[str, str]] = {
    # --- 底與地表 ---
    "rgb(242,243,240)": ("#F4F4FA", "#12122A"),  # background / 棧橋
    "rgb(194, 200, 202)": ("#BFCBF0", "#2A3170"),  # 水體
    "hsl(195,17%,78%)": ("#BFCBF0", "#2A3170"),  # 河道線
    "rgb(230, 233, 229)": ("#D3E4D6", "#1D3A34"),  # 公園
    "rgb(220,224,220)": ("#CDE0D1", "#1A332F"),  # 林地
    "hsl(0,0%,98%)": ("#FFFFFF", "#33335C"),  # 冰川 / 冰棚
    "rgb(234, 234, 230)": ("#EDEDF6", "#17172F"),  # 住宅區
    # --- 建築 ---
    "rgb(234, 234, 229)": ("#E6E6F2", "#23234A"),  # 建築填色
    "rgb(219, 219, 218)": ("#D8D9EA", "#2D2E60"),  # 建築外框
    # --- 道路 ---
    # 注意：對應表是「顏色 → 顏色」而非「角色 → 顏色」，所以同一個字面值在不同
    # 角色上只能給同一個結果。`#fff` 同時是道路內線與文字光暈，深色版的光暈因此
    # 另外由 `DARK_TEXT_HALO` 覆寫。
    "#fff": ("#FFFFFF", "#33335C"),  # 道路內線 / 文字光暈
    "rgba(255, 255, 255, 1)": ("#FFFFFF", "#33335C"),  # 機坪 / 跑道
    "rgb(213, 213, 213)": ("#D0D1E4", "#1B1B3A"),  # 主要道路外框
    "hsl(0,0%,88%)": ("#DCDDEC", "#26264C"),  # 次要道路 / 滑行道
    "rgb(234,234,234)": ("#EEEEF7", "#26264C"),  # 隧道內線
    "rgb(234, 234, 234)": ("#EEEEF7", "#26264C"),  # 步道（上游同色不同寫法）
    "hsla(0,0%,85%,0.53)": ("rgba(176,178,212,0.53)", "rgba(74,75,128,0.53)"),  # 低 zoom 快速道路
    "hsla(0,0%,85%,0.69)": ("rgba(176,178,212,0.69)", "rgba(74,75,128,0.69)"),  # 低 zoom 主要道路
    "#dddddd": ("#D0D1E4", "#383968"),  # 鐵路
    "#fafafa": ("#F7F7FC", "#23234A"),  # 鐵路虛線
    # --- 界線 ---
    "hsl(0,0%,70%)": ("#A6A8CC", "#5A5C96"),  # 國界 / 行政界
    # --- 文字 ---
    "#000": ("#1B1B33", "#F1F1FC"),  # 城市 / 國家標籤
    "#333": ("#55567A", "#B0B1D4"),  # 州 / 其他標籤
    "#666": ("#62638A", "#A4A5CC"),  # 道路 / 機場標籤
    "hsl(0,0%,66%)": ("#6B78B4", "#8E9BE0"),  # 河道標籤
    "hsl(30,0%,62%)": ("#62638A", "#9A9BC4"),  # 步道標籤
    "#495e91": ("#4F5DA6", "#9AA6EC"),  # 水域名稱
    # --- 文字外光暈 ---
    "rgba(255,255,255,0.7)": ("rgba(244,244,250,0.75)", "rgba(18,18,42,0.75)"),  # paper 半透明
    "#f8f4f0": ("#F4F4FA", "#12122A"),  # 步道標籤光暈
    "#ffffff": ("#F4F4FA", "#12122A"),  # 機場標籤光暈
}

_COLOUR_LITERAL = re.compile(r"^(#[0-9a-fA-F]{3,8}|rgb\(|rgba\(|hsl\(|hsla\()")


def _is_colour(value: str) -> bool:
    return bool(_COLOUR_LITERAL.match(value.strip()))


def recolour(node, unmapped: set[str], variant: int):
    """遞迴替換顏色字面值。

    走訪整棵樹而不是只看 `paint`，是因為顏色可能藏在 `["interpolate", ...]`
    這類運算式的葉節點裡（例如 highway_motorway_inner 就是）。
    """
    if isinstance(node, str):
        text = node.strip()
        if not _is_colour(text):
            return node
        if text in COLOUR_MAP:
            return COLOUR_MAP[text][variant]
        unmapped.add(text)
        return node
    if isinstance(node, list):
        return [recolour(item, unmapped, variant) for item in node]
    if isinstance(node, dict):
        return {key: recolour(value, unmapped, variant) for key, value in node.items()}
    return node


def main() -> int:
    print(f"讀取上游樣式：{SOURCE_STYLE_URL}")
    # 用 curl 而非 urllib：macOS 上 python.org 版的 Python 沒有系統 CA bundle，
    # urllib 會直接 CERTIFICATE_VERIFY_FAILED。curl 兩邊都有，也不必多裝 certifi。
    result = subprocess.run(
        ["curl", "-fsSL", SOURCE_STYLE_URL],
        capture_output=True,
        text=True,
        timeout=30,
    )
    if result.returncode != 0:
        print(f"下載失敗（curl exit {result.returncode}）：{result.stderr}", file=sys.stderr)
        return 1
    style = json.loads(result.stdout)

    # ne2_shaded 是 Natural Earth 的 raster 圖層來源，positron 並未用到任何
    # 引用它的圖層；留著只會讓 vector_map_tiles 多解析一個沒用的 source。
    dropped = [
        name
        for name, source in style.get("sources", {}).items()
        if source.get("type") == "raster"
    ]
    for name in dropped:
        del style["sources"][name]
    style["layers"] = [
        layer for layer in style["layers"] if layer.get("source") not in dropped
    ]

    unmapped: set[str] = set()
    recoloured = [
        recolour(style["layers"], unmapped, variant) for variant in range(len(VARIANTS))
    ]

    if unmapped:
        print("\n上游出現未對應的顏色，請補進 COLOUR_MAP 後重跑：", file=sys.stderr)
        for colour in sorted(unmapped):
            print(f"  {colour}", file=sys.stderr)
        return 1

    for layer in recoloured[1]:
        if "text-halo-color" in layer.get("paint", {}):
            layer["paint"]["text-halo-color"] = DARK_TEXT_HALO

    # 內容雜湊當版本號，兩份共用同一個。`vector_map_tiles` 的磁碟快取 key 只有
    # `{z}_{x}_{y}_{source}.pbf`、不含樣式身分，且預設 TTL 30 天——樣式改版後
    # 既有使用者會繼續吃到舊配色（2026-07-21 實測確認）。App 端以版本號加上淺
    # 色／深色隔離快取目錄，改樣式即自動換一份乾淨快取。
    digest = hashlib.sha256(
        json.dumps(recoloured, sort_keys=True, ensure_ascii=False).encode()
    ).hexdigest()[:12]

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, layers in zip(VARIANTS, recoloured):
        output = {
            **style,
            "layers": layers,
            "name": f"Lorescape {name}",
            "id": f"lorescape-{name}",
            "metadata": {"version": digest},
        }
        path = OUTPUT_DIR / f"lorescape_style_{name}.json"
        path.write_text(
            json.dumps(output, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
        print(f"已寫出 {path}")
    print(f"  圖層 {len(style['layers'])} 個，移除的 raster source：{dropped or '無'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
