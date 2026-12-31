import type { Dict } from "@/i18n/dictionaries";
import type { Locale } from "@/i18n/config";
import { listPlaces } from "@/lib/places";

/// 故事：左邊照播放畫面的樣子放一段，正在唸的那句放大。
export default function Stories({
  d,
  locale,
}: {
  d: Dict["stories"];
  locale: Locale;
}) {
  const [said, saying, next] = d.lines;
  return (
    <section className="stories" id="stories">
      <div className="wrap stories__in">
        <figure className="reading">
          <img
            src="/images/stpeters.webp"
            alt={d.imageAlt}
            width={1800}
            height={1282}
            loading="lazy"
          />
          <figcaption>{d.place}</figcaption>
          <blockquote>
            <p>{said}</p>
            <p className="reading__now">{saying}</p>
            <p>{next}</p>
          </blockquote>
        </figure>
        <div>
          <h2 className="h2">{d.h2}</h2>
          {d.body.map((p) => (
            <p className="stories__body" key={p}>
              {p}
            </p>
          ))}
          <h3 className="stories__label">{d.placesLabel}</h3>
          <ul className="places">
            {listPlaces(locale).map((place) => (
              <li key={place.slug}>
                <a href={`/${locale}/place/${place.slug}`}>{place.name}</a>
              </li>
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}
