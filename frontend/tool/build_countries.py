"""把 Natural Earth 50m 國家 GeoJSON 壓成 App 用的緊湊國界檔。

足跡頁用它從座標算出「走過幾個國家」，不需要連網。

用法：
    curl -sL -o /tmp/ne50.geojson \\
      https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_admin_0_countries.geojson
    python3 tool/build_countries.py /tmp/ne50.geojson assets/geo/countries_50m.json

輸出格式：{"<ADM0_A3>": [[lng, lat, lng, lat, ...], ...]}，每條是一個外環。
先用 Douglas–Peucker 簡化再取到小數 2 位（約 1 公里）。只用來判斷座標落在哪
一國，邊境幾公里內的誤差可以接受。
"""

import json
import sys

TOLERANCE = 0.03


def simplify(points: list[list[float]]) -> list[list[float]]:
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        (ax, ay), (bx, by) = points[first][:2], points[last][:2]
        dx, dy = bx - ax, by - ay
        length = (dx * dx + dy * dy) ** 0.5
        farthest, distance = 0, 0.0
        for i in range(first + 1, last):
            px, py = points[i][:2]
            gap = (
                abs(dy * (px - ax) - dx * (py - ay)) / length
                if length
                else ((px - ax) ** 2 + (py - ay) ** 2) ** 0.5
            )
            if gap > distance:
                farthest, distance = i, gap
        if distance > TOLERANCE:
            keep[farthest] = True
            stack += [(first, farthest), (farthest, last)]
    return [point for point, kept in zip(points, keep) if kept]


def build(geojson: dict) -> dict:
    countries: dict[str, list[list[float]]] = {}
    for feature in geojson["features"]:
        geometry = feature["geometry"]
        polygons = (
            [geometry["coordinates"]]
            if geometry["type"] == "Polygon"
            else geometry["coordinates"]
        )
        rings = countries.setdefault(feature["properties"]["ADM0_A3"], [])
        for polygon in polygons:
            ring = simplify(polygon[0])
            # 小島簡化到剩不到三角形時保留原樣，不然那個國家會消失。
            if len(ring) < 4:
                ring = polygon[0]
            rings.append([round(v, 2) for point in ring for v in point[:2]])
    return countries


if __name__ == "__main__":
    source, target = sys.argv[1], sys.argv[2]
    with open(source, encoding="utf-8") as handle:
        countries = build(json.load(handle))
    with open(target, "w", encoding="utf-8") as handle:
        json.dump(countries, handle, separators=(",", ":"))
    print(f"寫入 {target}：{len(countries)} 個國家或地區")
