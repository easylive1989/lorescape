import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { Caption } from "../Caption";
import { Phone, Screen } from "../Phone";
import { copy } from "../copy";
import { easeInOut, tween, usePortrait } from "../motion";
import { colors, type Locale } from "../theme";

export const TRIP_SCENE_LENGTH = 160;

/// 旅程回顧：手機往上進場，畫面從封面一路捲到最後一張照片。
export const TripScene: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const portrait = usePortrait();
  const enter = tween(frame, [0, 34], [1, 0]);
  const scroll = tween(frame, [44, 136], [0, -1290], easeInOut);
  return (
    <AbsoluteFill style={{ background: colors.night }}>
      <Img
        src={staticFile("photos/forest.webp")}
        style={{
          position: "absolute",
          width: "100%",
          height: "112%",
          top: "-6%",
          objectFit: "cover",
          transform: `scale(${tween(frame, [0, TRIP_SCENE_LENGTH], [1.02, 1.14], (x) => x)})`,
        }}
      />
      <AbsoluteFill
        style={{
          background: portrait
            ? "linear-gradient(rgba(18,18,42,.86) 20%, rgba(18,18,42,.25) 75%)"
            : "linear-gradient(90deg, rgba(18,18,42,.86) 25%, rgba(18,18,42,.2) 80%)",
        }}
      />
      <Phone
        x={portrait ? 540 : 1380}
        y={(portrait ? 940 : 540) + enter * 1300}
        scale={portrait ? 1.16 : 1.11}
        darkStatus={scroll < -490}
      >
        <Screen src={`${locale}-trip`} y={scroll} />
      </Phone>
      <Caption
        copy={copy[locale].trip}
        from={16}
        to={TRIP_SCENE_LENGTH + 20}
        color={colors.onDark}
        subColor={colors.onDark2}
      />
    </AbsoluteFill>
  );
};
