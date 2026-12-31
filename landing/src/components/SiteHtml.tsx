import type React from "react";
import { GoogleAnalytics } from "@next/third-parties/google";
import { figtree, notoSansTc } from "@/app/fonts";

const gaId = process.env.NEXT_PUBLIC_GA_ID;

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Lorescape",
  applicationCategory: "TravelApplication",
  operatingSystem: "iOS, Android",
  description:
    "旅遊紀錄 App：到一個地方按一下、拍照就記好，回家再挑照片、寫心得，也能聽眼前景點的 AI 語音導覽。",
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
};

export default function SiteHtml({
  lang,
  children,
}: {
  lang: string;
  children: React.ReactNode;
}) {
  return (
    <html lang={lang} className={`${notoSansTc.variable} ${figtree.variable}`}>
      <head>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
        />
      </head>
      <body>
        {children}
        {gaId ? <GoogleAnalytics gaId={gaId} /> : null}
      </body>
    </html>
  );
}
