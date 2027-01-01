// 把 app-store-screenshots.json 的每一張匯出成商店要的尺寸。
// 先 `npx next dev -p 3111`（或 build 後 start），再
//   node capture/export.mjs <輸出資料夾> [裝置…]
// 兩家商店都收 JPEG，照片多時檔案只有 PNG 的五分之一。
// 需要全域 playwright 與 ffmpeg。
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";

const { chromium } = createRequire(import.meta.url)("playwright");
const SIZES = {
  iphone: ["ios/iphone", [1320, 2868], [1284, 2778], [1206, 2622], [1125, 2436]],
  ipad: ["ios/ipad", [2064, 2752], [2048, 2732]],
  android: ["android/android", [1080, 1920]],
  "android-7": ["android/android-7", [1200, 1920]],
  "android-10": ["android/android-10", [1600, 2560]],
  "feature-graphic": ["android/feature-graphic", [1024, 500]],
};
const [out, ...only] = process.argv.slice(2);
const base = process.env.BASE || "http://localhost:3111";
const state = JSON.parse(fs.readFileSync("app-store-screenshots.json", "utf8"));
const browser = await chromium.launch();

for (const device of only.length ? only : Object.keys(SIZES)) {
  const [dir, [w, h], ...smaller] = SIZES[device];
  const slides = state.slidesByDevice[device];
  for (const locale of state.locales) {
    const page = await browser.newPage({ viewport: { width: w * slides.length, height: h } });
    await page.goto(`${base}/render?device=${device}&locale=${locale}`, { waitUntil: "networkidle" });
    await page.evaluate(async () => {
      await document.fonts.ready;
      await Promise.all([...document.images].map((i) => i.decode()));
    });
    await page.addStyleTag({ content: "nextjs-portal{display:none}" });
    for (const [i, slide] of slides.entries()) {
      const name = `${String(i + 1).padStart(2, "0")}-${slide.id.replace(`${device}-`, "")}.jpg`;
      const file = path.join(out, dir, `${w}x${h}`, locale, name);
      fs.mkdirSync(path.dirname(file), { recursive: true });
      await page.screenshot({ path: file, type: "jpeg", quality: 92, clip: { x: i * w, y: 0, width: w, height: h } });
      for (const [sw, sh] of smaller) {
        const small = path.join(out, dir, `${sw}x${sh}`, locale, name);
        fs.mkdirSync(path.dirname(small), { recursive: true });
        execFileSync("ffmpeg", ["-v", "error", "-y", "-i", file, "-vf", `format=yuvj444p,scale=${sw}:${sh}:force_original_aspect_ratio=increase:flags=lanczos,crop=${sw}:${sh}`, "-q:v", "2", small]);
      }
    }
    await page.close();
  }
}
await browser.close();
