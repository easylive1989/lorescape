import React from "react";
import { useCurrentFrame } from "remotion";
import type { CaptionCopy } from "./copy";
import { tween, usePortrait } from "./motion";

/// 一段字幕：逐行往上進場，離場時一起往上走，方向跟整支影片一致。
export const Caption: React.FC<{
  copy: CaptionCopy;
  from: number;
  to: number;
  color: string;
  subColor: string;
  /// 橫式時字幕可以用的寬度。
  width?: number;
}> = ({ copy, from, to, color, subColor, width = 860 }) => {
  const frame = useCurrentFrame();
  const portrait = usePortrait();
  if (frame < from || frame > to) return null;
  const out = tween(frame, [to - 12, to], [0, 1], (t) => t * t);
  const line = (i: number) => ({
    display: "block",
    opacity: tween(frame, [from + i * 5, from + i * 5 + 16], [0, 1]),
    transform: `translateY(${tween(frame, [from + i * 5, from + i * 5 + 26], [56, 0])}px)`,
  });
  return (
    <div
      style={{
        position: "absolute",
        left: portrait ? 72 : 140,
        top: portrait ? 84 : 0,
        bottom: portrait ? undefined : 0,
        width: portrait ? 940 : width,
        display: "flex",
        flexDirection: "column",
        justifyContent: "center",
        opacity: 1 - out,
        transform: `translateY(${-40 * out}px)`,
      }}
    >
      <div
        style={{
          fontSize: portrait ? 88 : width < 800 ? 100 : 104,
          fontWeight: 700,
          lineHeight: 1.26,
          letterSpacing: "-0.01em",
          whiteSpace: "nowrap",
          color,
        }}
      >
        {copy.title.map((text, i) => (
          <span key={text} style={line(i)}>
            {text}
          </span>
        ))}
      </div>
      <div
        style={{
          marginTop: portrait ? 20 : 30,
          fontSize: portrait ? 36 : 40,
          fontWeight: 500,
          lineHeight: 1.5,
          color: subColor,
          ...line(copy.title.length),
        }}
      >
        {copy.sub}
      </div>
    </div>
  );
};
