"use client";

import { useEffect, useRef, useState } from "react";
import type { Dict } from "@/i18n/dictionaries";
import type { Locale } from "@/i18n/config";

const PHONE = "(max-width: 760px)";

/// 宣傳影片，原始檔在 repo 的 demo/。手機放 4:5 直式、電腦放橫式。
/// 捲到才載入並靜音播放；系統設定減少動態時不自動播放，由按鈕開始。
export default function PromoVideo({
  d,
  locale,
}: {
  d: Dict["video"];
  locale: Locale;
}) {
  const ref = useRef<HTMLVideoElement>(null);
  const [playing, setPlaying] = useState(false);

  const play = (video: HTMLVideoElement) => {
    if (!video.src) {
      const size = window.matchMedia(PHONE).matches ? "tall" : "wide";
      video.src = `/videos/promo-${locale}-${size}.mp4`;
    }
    // 瀏覽器可能擋下自動播放（例如省電模式），這時留著封面和播放鈕。
    video.play().catch(() => setPlaying(false));
  };

  useEffect(() => {
    const video = ref.current;
    if (!video) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting && !video.dataset.stopped) play(video);
        else if (!entry.isIntersecting) video.pause();
      },
      { threshold: 0.35 },
    );
    observer.observe(video);
    return () => observer.disconnect();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const toggle = () => {
    const video = ref.current;
    if (!video) return;
    if (video.paused) {
      delete video.dataset.stopped;
      play(video);
    } else {
      video.dataset.stopped = "1";
      video.pause();
    }
  };

  return (
    <section className="promo" aria-label={d.label}>
      <div className="wrap">
        <div className="promo__frame">
          <picture>
            <source
              media={PHONE}
              srcSet={`/videos/promo-${locale}-tall.webp`}
              width={864}
              height={1080}
            />
            <img
              src={`/videos/promo-${locale}-wide.webp`}
              alt={d.alt}
              width={1600}
              height={900}
              loading="lazy"
              decoding="async"
            />
          </picture>
          <video
            ref={ref}
            muted
            loop
            playsInline
            preload="none"
            aria-hidden="true"
            onPlay={() => setPlaying(true)}
            onPause={() => setPlaying(false)}
          />
          <button type="button" className="promo__toggle" onClick={toggle}>
            <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
              <path
                d={
                  playing
                    ? "M7 5h3.5v14H7zM13.5 5H17v14h-3.5z"
                    : "M8 5v14l11-7z"
                }
              />
            </svg>
            <span className="sr-only">{playing ? d.pause : d.play}</span>
          </button>
        </div>
      </div>
    </section>
  );
}
