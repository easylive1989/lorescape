import DownloadLink from "./DownloadLink";
import { showDownloadLinks } from "@/lib/downloadLinks";
import BrandSeal from "./BrandSeal";
import type { Dict } from "@/i18n/dictionaries";
import type { Locale } from "@/i18n/config";
import { listPlaces } from "@/lib/places";

/// 頁尾：品牌一句話，加上產品、地方故事、關於三欄連結。
export default function Footer({
  d,
  homeHref,
  locale = "en",
}: {
  d: Dict;
  homeHref: string;
  locale?: Locale;
}) {
  return (
    <footer className="foot">
      <div className="wrap foot__top">
        <div>
          <p className="brand">
            <BrandSeal />
            Lorescape
          </p>
          <p className="foot__tag">{d.footer.tag}</p>
          <p className="foot__copy">{d.footer.copyright}</p>
        </div>
        <div className="foot__col">
          <h2>{d.footer.colProduct}</h2>
          {d.nav.links.map((link) => (
            <a key={link.anchor} href={`${homeHref}${link.anchor}`}>
              {link.label}
            </a>
          ))}
          {showDownloadLinks && (
            <>
              <DownloadLink platform="ios" location="footer">
                App Store
              </DownloadLink>
              <DownloadLink platform="android" location="footer">
                Google Play
              </DownloadLink>
            </>
          )}
        </div>
        <div className="foot__col">
          <h2>{d.footer.colPlaces}</h2>
          {listPlaces(locale).map((place) => (
            <a key={place.slug} href={`/${locale}/place/${place.slug}`}>
              {place.name}
            </a>
          ))}
        </div>
        <div className="foot__col">
          <h2>{d.footer.colAbout}</h2>
          <a href="/support">{d.footer.contact}</a>
          <a href="/privacy">{d.footer.privacy}</a>
          <a href="/terms">{d.footer.terms}</a>
          <a href="/credits">{d.footer.credits}</a>
        </div>
      </div>
    </footer>
  );
}
