# Lorescape — Marketing Config

## Product
- **Name:** Lorescape
- **Type:** Mobile app (iOS + Android), freemium with subscription
- **One-liner:** 旅遊紀錄 App：到一個地方按一下、拍照就記好，照片和心得回家再整理；好奇眼前的來歷，也能聽一段以史實為本的故事。（2026-12-31 起由「AI 旅行說書人」改版）
- **URL:** https://lorescape.app
- **App Store:** https://apps.apple.com/tw/app/%E8%AE%80%E6%99%AF/id6751904060
- **Google Play:** https://play.google.com/store/apps/details?id=com.paulchwu.instantexplore

## Audience
- **ICP:** 25–45 歲的深度知性旅人。自由行為主，不滿足於走馬看花，渴望了解城市靈魂與景點背後的文化脈絡。以台灣用戶為核心，兼顧全球華語與英語旅人。
- **Pain:** 旅行時沒空整理，回家後照片堆在相簿，去過哪裡、當下想什麼都忘了。另外，站在古蹟或景點前，查 Google 只有條目式資訊，找導覽團又受限於路線和時間，無法自由深入探索。
- **Alternative:** 手機相簿、備忘錄、紙本手帳、其他旅遊紀錄 App；聽故事這一塊則是 Google 搜索 + Wikipedia 自行查閱、傳統語音導覽（景點附設）、Rick Steves 或 Google Maps 語音導覽。

## Value Proposition
- **Primary:** 旅途中按一下就記好，回家不用從頭整理。
- **Secondary:** 好奇眼前的景點，就聽一段有來源的故事。
- **Differentiators:**
  - 不用先建旅程、不用打地名：記下第一個地點，旅程就開始
  - 自動挑出清楚的照片，拍糊和重複的先放一邊（在手機上完成）
  - 忘了記，事後從相簿選照片補上，會依拍照時間分好
  - 不登入也能用，資料只在手機上；登入才備份，且只備份留下的照片
  - 故事以 Wikipedia 為事實依據（grounding），不是 AI 杜撰
  - 提供 2–3 個故事角度讓用戶自選，而非單一制式內容
  - 語音逐句同步高亮，邊聽邊看
  - 聽過的故事跟照片、心得放在同一趟旅程的時間軸上
- **不再提的功能：** App 端的「每日故事」已於 2026-08-19 隨 v3 改版移除（ADR
  0010），對外文案不要再拿它當賣點；每日故事產線本身仍在跑，但只服務 IG 等社群
  通路。旅程手記的 PDF 匯出已於 2026-08-21 整包移除（`features/export/` 連同 pdf
  / printing 依賴一起刪），同樣不要再提。
  「文化足跡日誌／旅程手記」的書架畫面已在 2026-12-31 改版由旅程時間軸取代（ADR
  0011），文案改說「旅程」。
- **Proof points:** 早期階段（App 2026-06 上線），暫不公開量化數字；行銷以上述質化差異化為主，待數據有意義後再補（下載量、故事生成次數、訂閱轉換率）
- **Source notes:** 所有功能描述來自 README.md 與 landing page copy（landing/src/i18n/）

## Revenue Model
- **Pricing:** Freemium + 訂閱制
- **Key plans:**
  - Free：記地點、拍照、寫心得、分享都不限次數，每天 1 個故事
  - Premium Weekly：每週訂閱（`$rc_weekly`）— NT$33／週
  - Premium Monthly：每月訂閱（`$rc_monthly`）— NT$150／月（≈ USD 4.99）
  - Premium Yearly：每年訂閱（`$rc_annual`）— NT$660／年
- **Platform:** RevenueCat（統一管理 App Store + Google Play 訂閱）
- **Price source:** Google Play Console（台灣定價，2026-06-30 查）；iOS 平行定價，實際金額由各商店本地化決定

## Brand Voice
- **Tone:** 沉靜、知性、有溫度。說白話、句子短，直接講你會怎麼用；講故事時像博學的旅伴，不像觀光手冊，也不像教科書。
- **Do:**
  1. 用第二人稱「你」直接對話，製造親近感
  2. 以情境開場（到了、晚上、回家後），讓人想到自己的旅行
  3. 提到故事時說明「有來源」，建立信任感
- **Don't:**
  1. 不堆砌條目式資訊或功能清單
  2. 不用誇張行銷語氣（「最強！最好！革命性！」）
  3. 不過度使用 emoji，保持克制感（每篇最多 3 個）

## Current Channels
- **Active:**
  - 官網（lorescape.app）— Next.js 雙語（zh/en）落地頁，含 App Store / Google Play 按鈕
  - Instagram — 已發佈品牌啟動貼文，規劃每週一則景點故事系列
  - App Store（iOS）
  - Google Play（Android）
- **Planned:** YouTube Shorts、SEO 部落格（lorescape.app/blog）、TikTok 短影音、旅遊社群 KOL 合作

## Competitive Landscape
- **Direct competitors:**
  - Google Maps 語音導覽（功能整合在地圖 App，但故事深度不足）
  - Rick Steves Audio Tours（高品質但僅限特定歐洲城市，無 AI 即時生成）
  - 景點附設語音導覽（受限景點範圍，無自由探索）
- **Indirect competitors:**
  - Wikipedia / Google 搜尋（文字為主，無故事化敘事與語音）
  - Podcast 旅遊節目（非即時、非定位觸發）
- **Positioning:** Lorescape 是紀錄最省力的旅遊紀錄 App，而且能順手聽到眼前景點有來源的故事。上面的競品表仍是舊定位（語音導覽）的對手，旅遊紀錄 App 的競品尚未研究。

## Brand Positioning（品牌定位框架）
撰寫定位 / 文案 / tagline 時的準則（原 marketing-brand skill 收攏於此；文案品質檢查走 `marketing-gate`）。

- **White space（可獨佔的定位）:** 省力的旅遊紀錄 × 現場聽得到有來源的故事。故事這一塊，競品各缺一塊：Google Maps 語音導覽故事淺、Rick Steves 靜態且限歐洲、景點附設導覽鎖定點、Wikipedia/搜尋無敘事無語音、旅遊 podcast 非即時非定位觸發。
- **定位陳述模板:** For〔自由行的深度旅人〕who〔旅途中沒空記、回家又懶得整理〕，Lorescape is the〔旅遊紀錄 App〕that〔按一下就記好地點和照片，事後幫你挑好排好〕because〔自動開始旅程、自動找地名、自動挑清楚的照片〕。
- **差異化維度（對比競品時用）:** 紀錄步驟數、自動挑照片、事後補記、不登入可用、AI 即時生成、Wikipedia 事實驗證、語音朗讀、多故事角度、定位觸發、訂閱訪問。
- **Tagline 限制:** 每則 < 8 字/words；zh-TW 與 English 並行；貼合「沉靜、知性、有溫度」語氣；禁誇張級（「最強」「最好」「革命性」）；主張須能由本檔或 codebase 佐證。
