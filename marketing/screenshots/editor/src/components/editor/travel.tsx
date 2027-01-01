"use client";
// 旅遊紀錄風格：大色塊或照片當底、去背景點當前景、深色細框手機、
// 標題第二行換重點色。配色與字體跟 App、官網一致。
import * as React from "react";
import type { Device, Orientation, Slide } from "@/lib/types";
import { img } from "@/lib/image-cache";

export const TRAVEL_FONT = '"Figtree", "Noto Sans TC", "PingFang TC", sans-serif';
export const NIGHT = "#12122a";
export const INDIGO = "#3b3fa6";
export const LIME = "#d9f06b";

const BEZEL = 0.026; // 佔外框寬度

/// App 擷取畫面的寬高比，必須跟 public/screenshots/lorescape 的圖一致。
function screenAspect(device: Device): number {
  if (device === "ipad") return 834 / 1112;
  if (device === "android") return 390 / 867;
  if (device === "android-7" || device === "android-10") return 800 / 1280;
  return 390 / 844;
}

export function travelFrameAspect(device: Device): number {
  const inner = 1 - BEZEL * 2;
  return 1 / (inner / screenAspect(device) + BEZEL * 2);
}

export function travelRects(
  slide: Slide,
  device: Device,
  _orientation: Orientation,
  cW: number,
  cH: number,
) {
  const aspect = travelFrameAspect(device);
  const caption = {
    x: cW * 0.07,
    y: cH * 0.05,
    width: cW * 0.88,
    height: cW * 0.36,
    align: "left" as const,
  };
  if (slide.layout === "no-device") return { caption };
  const gap = cW * 0.05;
  // hero 整支露出；device-bottom 大一點、底部出血；device-top 頂部出血。
  const room = cH - caption.y - caption.height - gap;
  if (slide.layout === "hero") {
    const height = Math.min(room - cH * 0.02, (cW * 0.8) / aspect);
    const width = height * aspect;
    return {
      caption,
      device: { x: (cW - width) / 2, y: cH - height - cH * 0.02, width, height },
    };
  }
  const width = Math.min(cW * 0.82, room * 1.16 * aspect);
  const height = width / aspect;
  if (slide.layout === "device-top") {
    return {
      caption: { ...caption, y: cH - caption.height - cH * 0.03 },
      device: {
        x: (cW - width) / 2,
        y: cH - caption.height - cH * 0.03 - gap - height,
        width,
        height,
      },
    };
  }
  return {
    caption,
    device: {
      x: (cW - width) / 2,
      y: caption.y + caption.height + gap,
      width,
      height,
    },
  };
}

export function TravelBackground({ slide, cW, cH }: { slide: Slide; cW: number; cH: number }) {
  const cut = slide.cutout;
  return (
    <div style={{ position: "absolute", inset: 0, overflow: "hidden", background: slide.bgColor }}>
      {slide.photo ? (
        <img
          src={img(slide.photo)}
          alt=""
          draggable={false}
          style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover" }}
        />
      ) : null}
      {cut ? (
        <img
          src={img(cut.src)}
          alt=""
          draggable={false}
          style={{
            position: "absolute",
            left: cut.x * cW,
            bottom: cut.bottom * cH,
            width: cut.width * cW,
            maxWidth: "none",
            filter: cut.filter,
          }}
        />
      ) : null}
      {slide.shade ? <div style={{ position: "absolute", inset: 0, background: slide.shade }} /> : null}
    </div>
  );
}

function StatusBar({ dark, tablet }: { dark?: boolean; tablet: boolean }) {
  const u = tablet ? 100 / 834 : 100 / 390;
  const q = (n: number) => `${n * u}cqw`;
  return (
    <div
      style={{
        position: "absolute",
        top: 0,
        left: 0,
        right: 0,
        display: "flex",
        justifyContent: "space-between",
        alignItems: "center",
        padding: tablet ? `${q(7)} ${q(20)}` : `${q(17)} ${q(28)} 0 ${q(38)}`,
        color: dark ? NIGHT : "#fff",
        fontFamily: TRAVEL_FONT,
        fontWeight: 600,
        fontSize: q(tablet ? 13 : 16),
        lineHeight: 1.1,
      }}
    >
      <span>9:41</span>
      <svg viewBox="0 0 54 14" style={{ height: q(tablet ? 11 : 13) }} fill="currentColor">
        <rect x="0" y="9" width="3.2" height="5" rx="1" />
        <rect x="5" y="6.5" width="3.2" height="7.5" rx="1" />
        <rect x="10" y="3.5" width="3.2" height="10.5" rx="1" />
        <rect x="15" y="0.5" width="3.2" height="13.5" rx="1" />
        <rect x="26.6" y="1.6" width="22" height="11" rx="3.4" fill="none" stroke="currentColor" strokeOpacity=".5" strokeWidth="1.2" />
        <rect x="28.5" y="3.5" width="18.2" height="7.2" rx="1.8" />
        <rect x="50" y="5" width="1.7" height="4.2" rx=".8" opacity=".5" />
      </svg>
    </div>
  );
}

export function TravelDevice({
  src,
  device,
  statusDark,
  hideEmpty,
}: {
  src: string;
  device: Device;
  statusDark?: boolean;
  hideEmpty?: boolean;
}) {
  const tablet = device === "ipad" || device.startsWith("android-");
  const outer = tablet ? 5 : 15.5;
  const inner = tablet ? 2.6 : 13.8;
  return (
    <div style={{ containerType: "inline-size", width: "100%", height: "100%" }}>
      <div
        style={{
          width: "100%",
          height: "100%",
          padding: `${BEZEL * 100}cqw`,
          borderRadius: `${outer}cqw`,
          background: "#0b0b1c",
          boxShadow: "0 4cqw 9cqw rgba(10,10,32,.38), 0 1cqw 2cqw rgba(10,10,32,.2)",
        }}
      >
        <div
          style={{
            containerType: "inline-size",
            position: "relative",
            width: "100%",
            height: "100%",
            overflow: "hidden",
            borderRadius: `${inner}cqw`,
            background: "#f4f4fa",
          }}
        >
          {src ? (
            <img
              src={img(src)}
              alt=""
              draggable={false}
              style={{ width: "100%", height: "100%", objectFit: "cover", objectPosition: "top" }}
            />
          ) : hideEmpty ? null : (
            <div style={{ padding: 40 }}>Drop a screenshot here</div>
          )}
          <StatusBar dark={statusDark} tablet={tablet} />
        </div>
      </div>
    </div>
  );
}

/// 散在畫面上的照片，座標以畫布寬為 1。可以跨到隔壁張。
export function TravelCards({ slide, cW, screenX }: { slide: Slide; cW: number; screenX: number }) {
  return (
    <>
      {(slide.cards || []).map((c, i) => (
        <div
          key={`${c.src}-${i}`}
          style={{
            position: "absolute",
            left: screenX + c.x * cW,
            top: c.y * cW,
            width: c.size * cW,
            height: (c.height ?? c.size) * cW,
            transform: `rotate(${c.rotation ?? 0}deg)`,
            zIndex: c.zIndex ?? 2,
          }}
        >
          <img
            src={img(c.src)}
            alt=""
            draggable={false}
            style={{
              width: "100%",
              height: "100%",
              objectFit: "cover",
              borderRadius: cW * 0.028,
              opacity: c.dim ? 0.3 : 1,
              boxShadow: c.dim ? "none" : `0 ${cW * 0.014}px ${cW * 0.035}px rgba(10,10,32,.3)`,
            }}
          />
          {c.checked ? (
            <svg
              viewBox="0 0 24 24"
              style={{ position: "absolute", right: "6%", top: cW * 0.016, width: "24%" }}
            >
              <circle cx="12" cy="12" r="12" fill={LIME} />
              <path d="M6.8 12.400l3.6 3.6 7-7.6" fill="none" stroke={NIGHT} strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
            </svg>
          ) : null}
        </div>
      ))}
    </>
  );
}
