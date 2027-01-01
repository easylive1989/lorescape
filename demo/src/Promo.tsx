import React, { useEffect, useState } from "react";
import {
  AbsoluteFill,
  Audio,
  Sequence,
  cancelRender,
  continueRender,
  delayRender,
  interpolate,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import { EndScene, END_SCENE_LENGTH } from "./scenes/EndScene";
import { PhoneScene, PHONE_SCENE_END } from "./scenes/PhoneScene";
import { PickScene, PICK_SCENE_LENGTH } from "./scenes/PickScene";
import { TripScene, TRIP_SCENE_LENGTH } from "./scenes/TripScene";
import { copy } from "./copy";
import { easeInOut, tween } from "./motion";
import { fontFor, type Locale } from "./theme";

// 相鄰兩幕重疊這麼多格：新的一幕由下往上蓋過去。
const OVERLAP = 20;

const PICK_AT = PHONE_SCENE_END - OVERLAP;
const TRIP_AT = PICK_AT + PICK_SCENE_LENGTH - OVERLAP;
const END_AT = TRIP_AT + TRIP_SCENE_LENGTH - OVERLAP;
export const PROMO_LENGTH = END_AT + END_SCENE_LENGTH;

const Wipe: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const frame = useCurrentFrame();
  const top = tween(frame, [0, OVERLAP], [100, 0], easeInOut);
  return (
    <AbsoluteFill style={{ clipPath: `inset(${top}% 0 0 0)` }}>
      {children}
    </AbsoluteFill>
  );
};

/// 等這支影片用到的字都載好再開始算圖。
const useFonts = (locale: Locale) => {
  const [handle] = useState(() => delayRender("fonts"));
  useEffect(() => {
    const text = JSON.stringify(copy[locale]) + "Lorescape 9:41 App Store";
    Promise.all(
      [500, 700].map((weight) =>
        document.fonts.load(`${weight} 40px ${fontFor(locale)}`, text),
      ),
    ).then(() => continueRender(handle), cancelRender);
  }, [handle, locale]);
};

export const Promo: React.FC<{ locale: Locale }> = ({ locale }) => {
  useFonts(locale);
  const { durationInFrames } = useVideoConfig();
  return (
    <AbsoluteFill style={{ fontFamily: fontFor(locale) }}>
      <Audio
        src={staticFile("bgm.mp3")}
        volume={(f) =>
          interpolate(
            f,
            [0, 12, durationInFrames - 40, durationInFrames],
            [0, 0.7, 0.7, 0],
            { extrapolateRight: "clamp" },
          )
        }
      />
      <Sequence durationInFrames={PHONE_SCENE_END}>
        <PhoneScene locale={locale} />
      </Sequence>
      <Sequence from={PICK_AT} durationInFrames={PICK_SCENE_LENGTH}>
        <Wipe>
          <PickScene locale={locale} />
        </Wipe>
      </Sequence>
      <Sequence from={TRIP_AT} durationInFrames={TRIP_SCENE_LENGTH}>
        <Wipe>
          <TripScene locale={locale} />
        </Wipe>
      </Sequence>
      <Sequence from={END_AT} durationInFrames={END_SCENE_LENGTH}>
        <Wipe>
          <EndScene locale={locale} />
        </Wipe>
      </Sequence>
    </AbsoluteFill>
  );
};
