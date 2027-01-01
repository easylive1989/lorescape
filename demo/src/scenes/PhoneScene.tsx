import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { Caption } from "../Caption";
import { Phone, Screen } from "../Phone";
import { copy } from "../copy";
import { easeInOut, tween, usePortrait } from "../motion";
import { colors, type Locale } from "../theme";

// 觀景窗在相機畫面裡的位置（邏輯像素），以及廟宇照片鋪滿它時的大小。
const FINDER = { top: 108.7, height: 556 };
const TEMPLE = { left: -52.3, top: 46.9, width: 494.6 };

const SHUTTER = [168, 200];
const STORY = 262;
export const PHONE_SCENE_END = 400;

/// 開場、拍照、聽故事。鏡頭一路往後退：滿版的廟其實是手機的觀景窗。
export const PhoneScene: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const portrait = usePortrait();
  const t = copy[locale];

  const wide = portrait ? 1080 / 390 : 1920 / 390;
  const rest = portrait ? 1.16 : 1.11;
  const pull = tween(frame, [84, 138], [0, 1], easeInOut);
  const push = tween(frame, [0, 90], [1, 1.07], (x) => x);
  const scale = Math.exp(
    Math.log(wide * push) * (1 - pull) + Math.log(rest) * pull,
  );
  const mix = (a: number, b: number) => a + (b - a) * pull;
  const exit = tween(frame, [376, 400], [0, 1], (x) => x * x * x);

  const night = tween(frame, [STORY - 8, STORY + 22], [100, 0], easeInOut);
  const story = tween(frame, [STORY, STORY + 26], [844, 0], easeInOut);
  const shots = SHUTTER.filter((f) => frame >= f + 2).length;
  const flash = Math.max(
    ...SHUTTER.map((f) =>
      frame < f ? 0 : tween(frame, [f, f + 9], [0.9, 0], (x) => x),
    ),
  );
  const press = Math.max(
    ...SHUTTER.map((f) =>
      frame < f
        ? tween(frame, [f - 5, f], [0, 1], (x) => x)
        : tween(frame, [f, f + 8], [1, 0]),
    ),
  );

  return (
    <AbsoluteFill style={{ background: colors.paper }}>
      <AbsoluteFill
        style={{
          background: colors.night,
          clipPath: `inset(${night}% 0 0 0)`,
        }}
      >
        <Img
          src={staticFile("photos/temple-cut.webp")}
          style={{
            position: "absolute",
            width: portrait ? 1700 : 1900,
            left: portrait ? -560 : -420,
            top: portrait ? 60 : -400,
            opacity: 0.3,
            transform: `translateY(${tween(frame, [STORY, 400], [120, 0], (x) => x)}px)`,
          }}
        />
      </AbsoluteFill>

      <Phone
        fx={195}
        fy={mix(portrait ? 352 : 280, 422)}
        x={mix(portrait ? 540 : 960, portrait ? 540 : 1380)}
        y={
          mix(portrait ? 675 : 540, portrait ? 940 : 540) -
          exit * (portrait ? 1600 : 1200)
        }
        scale={scale}
      >
        <Screen src={`${locale}-${["camera0", "camera1", "camera"][shots]}`} />
        <div
          style={{
            position: "absolute",
            left: 0,
            right: 0,
            top: FINDER.top,
            height: FINDER.height,
            overflow: "hidden",
            opacity: tween(frame, [140, 156], [1, 0], (x) => x),
            background: "linear-gradient(#244f9f 0%, #3f72c2 42%, #6c9bd8 70%)",
          }}
        >
          <div
            style={{
              position: "absolute",
              left: 0,
              right: 0,
              top: (portrait ? 158 : 181) - FINDER.top,
              textAlign: "center",
              fontSize: locale === "zh" ? 88 : 70,
              lineHeight: 1.15,
              fontWeight: 700,
              letterSpacing: "-0.01em",
              whiteSpace: "nowrap",
              color: "#ffffff",
              opacity: tween(frame, [88, 112], [1, 0], (x) => x),
              transform: `translateY(${
                tween(frame, [4, 44], [110, 0]) -
                tween(frame, [44, 112], [0, 10], (x) => x)
              }px)`,
            }}
          >
            {t.cover}
          </div>
          <Img
            src={staticFile("photos/temple-cut.webp")}
            style={{
              position: "absolute",
              maxWidth: "none",
              left: TEMPLE.left,
              top: TEMPLE.top - FINDER.top,
              width: TEMPLE.width,
              transform: `scale(${tween(frame, [0, 100], [1.06, 1], (x) => x)})`,
              transformOrigin: "50% 80%",
            }}
          />
        </div>
        <div
          style={{
            position: "absolute",
            left: 195 - 41,
            top: 761 - 41,
            width: 82,
            height: 82,
            borderRadius: 82,
            background: colors.record,
            opacity: 0.85 * press,
            transform: `scale(${1 - 0.14 * press})`,
          }}
        />
        <AbsoluteFill style={{ background: "#fff", opacity: flash }} />
        <AbsoluteFill style={{ transform: `translateY(${story}px)` }}>
          <Screen src={`${locale}-story0`} />
          <Screen
            src={`${locale}-story1`}
            opacity={tween(frame, [306, 312], [0, 1])}
          />
          <Screen
            src={`${locale}-story2`}
            opacity={tween(frame, [350, 356], [0, 1])}
          />
        </AbsoluteFill>
      </Phone>

      <Caption
        copy={t.record}
        from={130}
        to={254}
        color={colors.ink}
        subColor={colors.ink2}
      />
      <Caption
        copy={t.story}
        from={276}
        to={384}
        color={colors.onDark}
        subColor={colors.onDark2}
      />
    </AbsoluteFill>
  );
};
