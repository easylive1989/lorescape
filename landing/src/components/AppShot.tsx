import type { Locale } from "@/i18n/config";

/// App 的實際畫面，跟著系統的淺色／深色換圖。相機永遠是深色，只有一張。
export default function AppShot({
  locale,
  name,
  alt,
  eager = false,
}: {
  locale: Locale;
  name: "home" | "camera" | "story" | "visit" | "trip";
  alt: string;
  eager?: boolean;
}) {
  const src = (theme: string) => `/images/app/${locale}/${name}-${theme}.webp`;
  return (
    <picture className="shot">
      {name !== "camera" && (
        <source media="(prefers-color-scheme: dark)" srcSet={src("dark")} />
      )}
      <img
        src={src("light")}
        alt={alt}
        width={780}
        height={1688}
        loading={eager ? "eager" : "lazy"}
        decoding="async"
      />
    </picture>
  );
}
