import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";

// 手機內部一律用 App 的邏輯像素排版，再整支縮放。
export const SCREEN = { w: 390, h: 844 };
const BEZEL = 11;

/// 擺在畫面上的手機：(x, y) 是手機上的點 (fx, fy) 要落在影片的哪裡。
export const Phone: React.FC<{
  x: number;
  y: number;
  fx?: number;
  fy?: number;
  scale: number;
  rotate?: number;
  darkStatus?: boolean;
  children: React.ReactNode;
}> = ({
  x,
  y,
  fx = SCREEN.w / 2,
  fy = SCREEN.h / 2,
  scale,
  rotate = 0,
  darkStatus = false,
  children,
}) => (
  <div
    style={{
      position: "absolute",
      left: x,
      top: y,
      width: 0,
      height: 0,
      transform: `scale(${scale}) rotate(${rotate}deg)`,
    }}
  >
    <div
      style={{
        position: "absolute",
        left: -fx,
        top: -fy,
        width: SCREEN.w,
        height: SCREEN.h,
      }}
    >
      <div
        style={{
          position: "absolute",
          inset: -BEZEL,
          borderRadius: 62,
          background: "#0b0b1c",
          boxShadow: "0 36px 80px rgba(10, 10, 32, 0.42)",
        }}
      />
      <div
        style={{
          position: "absolute",
          inset: 0,
          borderRadius: 51,
          overflow: "hidden",
          background: "#12122a",
        }}
      >
        {children}
        <StatusBar color={darkStatus ? "#1b1b33" : "#ffffff"} />
      </div>
    </div>
  </div>
);

const StatusBar: React.FC<{ color: string }> = ({ color }) => (
  <div
    style={{
      position: "absolute",
      left: 0,
      right: 0,
      top: 0,
      height: 47,
      padding: "16px 30px 0 38px",
      display: "flex",
      justifyContent: "space-between",
      fontSize: 15,
      fontWeight: 700,
      lineHeight: "20px",
      color,
    }}
  >
    <span>9:41</span>
    <svg width="52" height="14" viewBox="0 0 52 14" fill={color}>
      <rect x="0" y="8" width="3" height="5" rx="1" />
      <rect x="4.5" y="5.5" width="3" height="7.5" rx="1" />
      <rect x="9" y="3" width="3" height="10" rx="1" />
      <rect x="13.5" y="0.5" width="3" height="12.5" rx="1" />
      <rect
        x="25.5"
        y="1.5"
        width="22"
        height="11"
        rx="3.5"
        fill="none"
        stroke={color}
        strokeOpacity="0.5"
      />
      <rect x="27.5" y="3.5" width="16" height="7" rx="2" />
      <rect x="49" y="5" width="1.8" height="4" rx="0.9" fillOpacity="0.6" />
    </svg>
  </div>
);

export const Screen: React.FC<{
  src: string;
  opacity?: number;
  y?: number;
}> = ({ src, opacity = 1, y = 0 }) => (
  <AbsoluteFill style={{ opacity, transform: `translateY(${y}px)` }}>
    <Img src={staticFile(`screens/${src}.webp`)} style={{ width: "100%" }} />
  </AbsoluteFill>
);
