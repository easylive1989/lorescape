import type { Dict } from "@/i18n/dictionaries";
import StoreButtons from "./StoreButtons";

/// 結尾：滿版照片加商店按鈕。
export default function FinalCTA({
  d,
  store,
}: {
  d: Dict["finalCTA"];
  store: Dict["storeButtons"];
}) {
  return (
    <section className="final" id="download">
      <img src="/images/agra.webp" alt={d.imageAlt} loading="lazy" />
      <div className="wrap final__in">
        <h2>{d.h2}</h2>
        <p>{d.body}</p>
        <div className="stores">
          <StoreButtons location="final_cta" labels={store} />
        </div>
      </div>
    </section>
  );
}
