# Lorescape — App Store / Google Play 截圖

由 `app-store-screenshots` skill 產出的行銷截圖（廣告式，一張一個重點）。

- **風格**：跟 App、官網同一套。大色塊或照片當底，去背的景點當後景，深色細框手機，
  標題第二行換重點色。字體 Figtree ＋ Noto Sans TC。程式裡是 `style: "travel"`。
- **語言**：繁體中文、English。
- **裝置**：iPhone（4 個尺寸）、iPad（2 個尺寸）、Android 手機、7 吋與 10 吋平板、
  Google Play 橫幅。
- 上一版（復古卡通風）在 git 歷史裡；`retro`、`hand-drawn` 兩種風格的程式還留著。

> ⚠️ **iCloud 注意**：本 repo 位於 `~/Documents`，受 iCloud Drive 同步。
> **請勿在 repo 內安裝或執行編輯器**，先複製到 iCloud 外。

## 六張截圖

| # | 底 | 文案 | 畫面 |
|---|---|---|---|
| 1 | 藍天與廟 | 這趟旅行，每一站都記得 | 首頁 |
| 2 | 萊姆 | 到了，拍一張就記好 | 相機 |
| 3 | 靛藍 | 清楚的，已經幫你挑好 | 九張照片，留下與淡掉的 |
| 4 | 淡紫 | 回到家，整趟都排好了 | 旅程時間軸 |
| 5 | 夜色 | 好奇來歷，就聽一段 | 故事朗讀 |
| 6 | 黃昏 | 走過的地方，都在地圖上 | 足跡 |

iPhone 版的第 3、4 張之間有一張照片跨過接縫。

## 目錄

```
export/                          最終截圖（JPEG，可直接上架）
  <ios|android>/<裝置>/<寬x高>/<語言>/NN-<名稱>.jpg
editor/                          編輯器原始碼快照（不含 node_modules）
  app-store-screenshots.json     文案、底色、版面
  src/components/editor/travel.tsx   這版風格
  src/app/render/page.tsx        匯出用的頁面
  capture/export.mjs             一次匯出所有尺寸
  capture/shots_test.dart.txt    擷取 App 畫面的測試
  public/screenshots/lorescape/  App 畫面 <裝置>-<語言>-<畫面>.webp
  public/photos/                 去背景點與照片
```

iPhone 尺寸：`1320x2868`=6.9"、`1284x2778`=6.5"、`1206x2622`=6.3"、`1125x2436`=6.1"。
上架時每個顯示尺寸群組擇一即可，通常 6.9" 就夠。

## 重新產生

```bash
cp -R marketing/screenshots/editor ~/lorescape-screenshots-editor   # 首次
cd ~/lorescape-screenshots-editor && bun install
bun dev -p 3111                          # 在瀏覽器改文案與版面，會自動存檔
node capture/export.mjs ./export         # 另開終端機；可再加裝置名，例如 iphone
```

`export.mjs` 需要全域安裝的 `playwright`（裝好後 `export NODE_PATH=$(npm root -g)`）
與 `ffmpeg`。編輯器裡的 Export bundle 也能用，但中文會改用系統字體，以 `export.mjs` 為準。
改完把 `app-store-screenshots.json`、`src/`、`export/` 同步回這裡。

### 重新擷取 App 畫面

把 `capture/shots_test.dart.txt` 複製成 `frontend/tool_shots/shots_test.dart` 後用
`flutter test` 執行，用環境變數指定語言（`L`）、尺寸（`W`、`H`、`PR`）與輸出資料夾
（`OUT`）。示範照片用本機路徑，需暫時讓 `RemoteImage` 支援 `file://`，這段不要提交。
檔案裡照片、字體、Flutter 的路徑要先改成自己電腦上的。

| 素材 | 邏輯尺寸 |
|---|---|
| `iphone-*` | 390×844 @3 |
| `android-*` | 390×867 @3 |
| `ipad-*` | 834×1112 @2.5 |
| `tab-*`（7 吋與 10 吋共用） | 800×1280 @2.5 |

狀態列是排版時畫上去的。

## 照片授權

廟宇與林道照片是 CC BY-SA 4.0，出處見 `landing/IMAGE_CREDITS.md` 與
https://lorescape.app/credits 。換成自己拍的照片就不必標示。
