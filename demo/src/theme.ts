// 字型由 npm 套件提供，算圖時不用連網。
import "@fontsource/figtree/500.css";
import "@fontsource/figtree/700.css";
import "@fontsource/noto-sans-tc/500.css";
import "@fontsource/noto-sans-tc/700.css";

// 顏色跟 App 的 LorescapeTokens、官網的 globals.css 一致。
export const colors = {
  paper: "#f4f4fa",
  ink: "#1b1b33",
  ink2: "#55567a",
  clay: "#3b3fa6",
  record: "#d9f06b",
  night: "#12122a",
  onDark: "#f1f1fc",
  onDark2: "#c9cae6",
};

// 中文字型的撇號是全形的，英文版由 Figtree 開頭。
export const fontFor = (locale: Locale) =>
  locale === "en" ? '"Figtree", "Noto Sans TC"' : '"Noto Sans TC"';

export type Locale = "zh" | "en";
