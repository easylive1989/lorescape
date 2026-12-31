import type { Config } from "tailwindcss";

// 樣式都在 src/app/globals.css，這裡只用 Tailwind 的 reset。
const config: Config = {
  content: ["./src/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: { extend: {} },
  plugins: [],
};
export default config;
