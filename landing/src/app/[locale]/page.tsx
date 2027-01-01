import Navbar from "@/components/Navbar";
import Hero from "@/components/Hero";
import PromoVideo from "@/components/PromoVideo";
import Day from "@/components/Day";
import Points from "@/components/Points";
import Stories from "@/components/Stories";
import Pricing from "@/components/Pricing";
import FinalCTA from "@/components/FinalCTA";
import Footer from "@/components/Footer";
import { getDictionary } from "@/i18n/dictionaries";
import { isLocale } from "@/i18n/config";
import { notFound } from "next/navigation";

export default function Home({ params }: { params: { locale: string } }) {
  const { locale } = params;
  if (!isLocale(locale)) notFound();
  const d = getDictionary(locale);
  return (
    <>
      <Navbar d={d} homeHref="" onPhoto />
      <main>
        <Hero d={d.hero} store={d.storeButtons} locale={locale} />
        <PromoVideo d={d.video} locale={locale} />
        <Day d={d.day} locale={locale} />
        <Points h2={d.ease.h2} items={d.ease.items} sunk />
        <Stories d={d.stories} locale={locale} />
        <Points h2={d.privacy.h2} items={d.privacy.items}>
          <a className="textlink" href="/privacy">
            {d.privacy.link}
          </a>
        </Points>
        <Pricing d={d.pricing} />
        <FinalCTA d={d.finalCTA} store={d.storeButtons} />
      </main>
      <Footer d={d} homeHref="" locale={locale} />
    </>
  );
}
