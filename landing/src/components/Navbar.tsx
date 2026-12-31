"use client";

import { useEffect, useState } from "react";
import DownloadLink from "./DownloadLink";
import { showDownloadLinks, type DownloadPlatform } from "@/lib/downloadLinks";
import BrandSeal from "./BrandSeal";
import LocaleSwitch from "./LocaleSwitch";
import type { Dict } from "@/i18n/dictionaries";

/// 頂部導覽列。首頁一開始疊在照片上（[onPhoto]），捲下去才有底色。
export default function Navbar({
  d,
  homeHref,
  onPhoto = false,
}: {
  d: Dict;
  homeHref: string;
  onPhoto?: boolean;
}) {
  const [scrolled, setScrolled] = useState(false);
  const [platform, setPlatform] = useState<DownloadPlatform>("ios");

  useEffect(() => {
    if (/android/i.test(navigator.userAgent)) setPlatform("android");
    const onScroll = () => setScrolled(window.scrollY > 24);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  return (
    <header className={`nav${onPhoto && !scrolled ? " nav--photo" : ""}`}>
      <a className="brand" href={homeHref || "#top"}>
        <BrandSeal />
        Lorescape
      </a>
      <nav className="nav__links">
        {d.nav.links.map((link) => (
          <a key={link.anchor} href={`${homeHref}${link.anchor}`}>
            {link.label}
          </a>
        ))}
      </nav>
      <LocaleSwitch label={d.nav.switchTo} />
      {showDownloadLinks && (
        <DownloadLink
          platform={platform}
          location="navbar"
          className="nav__get"
        >
          {d.nav.downloadApp}
        </DownloadLink>
      )}
    </header>
  );
}
