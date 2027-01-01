# Lorescape 宣傳影片

約 27 秒、30 fps 的 App 宣傳影片，用 Remotion 製作，放在官網首頁。畫面都是 App 的
實際截圖。分層視差的做法參考 Google 的
[demolab](https://github.com/google-gemini/demolab) `nano-banana-parallax`：
天空、標題、前景各一層，用真實照片去背，不用生成圖。

## 版本

| Composition | 尺寸 | 用途 |
|---|---|---|
| `Promo-zh-Wide`、`Promo-en-Wide` | 1920×1080 | 官網電腦版 |
| `Promo-zh-Tall`、`Promo-en-Tall` | 1080×1350 | 官網手機版、社群貼文 |

## 分鏡

1. 標題「記下這裡」壓在廟的屋頂後面，鏡頭拉遠變成手機相機，按下快門
2. 入夜，聽這座廟的故事
3. 九張照片散開再排好，糊的和重複的淡掉
4. 整趟旅程往下捲
5. 黃昏的聖伯多祿大殿與下載按鈕

文案在 `src/copy.ts`，畫面在 `src/scenes/`，App 截圖在 `public/screens/`。

## 指令

```bash
npm install
npm run dev                                              # 預覽
npx remotion render Promo-zh-Wide out/promo-zh-wide.mp4 --crf=20
```

## 放上官網

官網版拿掉聲音並縮小（直式用 `864:1080`），封面取第 2 秒：

```bash
ffmpeg -i out/promo-zh-wide.mp4 -an \
  -vf "scale=1600:900:in_range=full:out_range=tv,format=yuv420p" \
  -c:v libx264 -crf 27 -movflags +faststart ../landing/public/videos/promo-zh-wide.mp4
ffmpeg -ss 2 -i out/promo-zh-wide.mp4 -frames:v 1 -vf scale=1600:900 \
  ../landing/public/videos/promo-zh-wide.webp
```

照片出處見 `landing/IMAGE_CREDITS.md`。
