import AppShot from "./AppShot";
import StoreButtons from "./StoreButtons";
import type { Dict } from "@/i18n/dictionaries";
import type { Locale } from "@/i18n/config";

/// 滿版照片，跟 App 首頁同一個開場；手機畫面壓在照片下緣。
export default function Hero({
  d,
  store,
  locale,
}: {
  d: Dict["hero"];
  store: Dict["storeButtons"];
  locale: Locale;
}) {
  return (
    <section className="hero" id="top">
      <div className="hero__photo">
        <img src="/images/park.webp" alt="" fetchPriority="high" />
      </div>
      <div className="wrap hero__in">
        <div className="hero__text">
          <h1>
            {d.h1.map((line) => (
              <span key={line}>{line} </span>
            ))}
          </h1>
          <p className="hero__lede">{d.lede}</p>
          <div className="stores">
            <StoreButtons location="hero" labels={store} />
          </div>
          <p className="hero__note">{d.note}</p>
        </div>
        <div className="hero__shot">
          <AppShot locale={locale} name="home" alt={d.screenAlt} eager />
        </div>
      </div>
    </section>
  );
}
