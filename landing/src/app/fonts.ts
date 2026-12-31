import { Figtree, Noto_Sans_TC } from "next/font/google";

/// 和 App 相同：內文 Noto Sans TC，時間、數字與英文頁用 Figtree。
export const notoSansTc = Noto_Sans_TC({
  subsets: ["latin"],
  weight: ["400", "500", "700"],
  variable: "--font-noto-sans-tc",
  display: "swap",
});

export const figtree = Figtree({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700"],
  variable: "--font-figtree",
  display: "swap",
});
