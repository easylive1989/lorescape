import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { copy } from "../copy";
import { tween, usePortrait } from "../motion";
import { colors, type Locale } from "../theme";

export const END_SCENE_LENGTH = 124;

const APPLE =
  "M16.4 12.9c0-2.3 1.9-3.4 2-3.5-1.1-1.6-2.8-1.8-3.4-1.8-1.4-.1-2.8.9-3.5.9s-1.8-.8-3-.8c-1.5 0-3 .9-3.8 2.3-1.6 2.8-.4 7 1.2 9.3.8 1.1 1.7 2.4 2.9 2.3 1.2 0 1.6-.7 3-.7s1.8.7 3 .7 2-1.1 2.8-2.2c.9-1.3 1.2-2.5 1.3-2.6-.1 0-2.5-1-2.5-3.8zM14.2 6.2c.6-.8 1.1-1.9.9-3-.9 0-2.1.6-2.8 1.4-.6.7-1.1 1.8-1 2.9 1 .1 2.1-.5 2.9-1.3z";
const PLAY =
  "M14.222 9.374c1.037-.61 1.037-2.137 0-2.748L11.528 5.04 8.32 8l3.207 2.96 2.694-1.586Zm-3.595 2.116L7.583 8.68 1.03 14.73c.201 1.029 1.36 1.61 2.303 1.055l7.294-4.295ZM1 13.396V2.603L6.846 8 1 13.396ZM1.03 1.27l6.553 6.05 3.044-2.81L3.333.215C2.39-.341 1.231.24 1.03 1.27Z";

/// 收尾：下一個地方的傍晚，標題在天空裡，從教堂後面升上來。
export const EndScene: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const portrait = usePortrait();
  const lines = copy[locale].end;
  const enter = tween(frame, [0, 40], [1, 0]);
  const show = (at: number) => ({
    opacity: tween(frame, [at, at + 16], [0, 1]),
    transform: `translateY(${tween(frame, [at, at + 26], [40, 0])}px)`,
  });
  const churchWidth = portrait ? 1560 : 1920;
  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(#5f86c9 0%, #93b2e6 55%, #c9d4ee 100%)",
      }}
    >
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          top: portrait ? 210 : 84,
          textAlign: "center",
          color: colors.ink,
          fontWeight: 700,
          fontSize: portrait ? (locale === "zh" ? 124 : 84) : 124,
          lineHeight: 1.22,
          letterSpacing: "-0.015em",
        }}
      >
        {lines.map((line, i) => (
          <div
            key={line}
            style={{
              transform: `translateY(${tween(frame, [8 + i * 6, 46 + i * 6], [620, 0])}px)`,
            }}
          >
            {line}
          </div>
        ))}
      </div>
      <Img
        src={staticFile("photos/stpeters-cut.webp")}
        style={{
          position: "absolute",
          maxWidth: "none",
          width: churchWidth,
          left: ((portrait ? 1080 : 1920) - churchWidth) / 2,
          top: (portrait ? 400 : 290) + enter * 700,
          transform: `scale(${tween(frame, [0, END_SCENE_LENGTH], [1.06, 1], (x) => x)})`,
          transformOrigin: "50% 100%",
        }}
      />
      <AbsoluteFill
        style={{
          background: "linear-gradient(transparent 52%, rgba(18,18,42,.9) 90%)",
        }}
      />
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          bottom: portrait ? 84 : 72,
          display: "flex",
          flexDirection: portrait ? "column" : "row",
          alignItems: "center",
          justifyContent: "center",
          gap: portrait ? 36 : 56,
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            gap: 24,
            fontSize: 60,
            fontWeight: 700,
            color: "#fff",
            ...show(46),
          }}
        >
          <Img
            src={staticFile("app-icon.png")}
            style={{ width: 92, borderRadius: 24 }}
          />
          Lorescape
        </div>
        <div style={{ display: "flex", gap: 20, ...show(54) }}>
          {(
            [
              ["App Store", APPLE, 24],
              ["Google Play", PLAY, 16],
            ] as const
          ).map(([name, path, box]) => (
            <div
              key={name}
              style={{
                display: "flex",
                alignItems: "center",
                gap: 16,
                padding: "22px 40px 22px 34px",
                borderRadius: 99,
                background: colors.record,
                color: colors.ink,
                fontSize: 36,
                fontWeight: 700,
                lineHeight: 1.2,
                whiteSpace: "nowrap",
              }}
            >
              <svg
                width="38"
                height="38"
                viewBox={`0 0 ${box} ${box}`}
                fill={colors.ink}
              >
                <path d={path} />
              </svg>
              {name}
            </div>
          ))}
        </div>
      </div>
    </AbsoluteFill>
  );
};
