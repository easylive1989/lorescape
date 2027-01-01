import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { Caption } from "../Caption";
import { copy } from "../copy";
import { easeInOut, tween, usePortrait } from "../motion";
import { colors, type Locale } from "../theme";

// 順序跟 App 的挑照片畫面一樣：前五張留下，後四張是連拍和拍糊的。
const PHOTOS = [4, 1, 6, 7, 9, 3, 2, 8, 5];
const KEPT = 5;

// 每張照片散落時的位置（相對畫面）、角度和遠近。
const SCATTER = [
  { x: 0.56, y: 0.18, r: -7, z: 1.25 },
  { x: 0.88, y: 0.3, r: 6, z: 1 },
  { x: 0.7, y: 0.62, r: 4, z: 1.5 },
  { x: 0.94, y: 0.78, r: -8, z: 1.15 },
  { x: 0.5, y: 0.86, r: 9, z: 0.95 },
  { x: 0.2, y: 0.12, r: 5, z: 0.8 },
  { x: 0.08, y: 0.84, r: -6, z: 1.3 },
  { x: 0.74, y: 0.02, r: 3, z: 0.85 },
  { x: 0.34, y: 0.98, r: -4, z: 0.9 },
];

export const PICK_SCENE_LENGTH = 176;

export const PickScene: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const portrait = usePortrait();
  const w = portrait ? 1080 : 1920;
  const h = portrait ? 1350 : 1080;
  const cell = portrait ? 272 : 284;
  const gap = 16;
  const size = cell * 3 + gap * 2;
  const left = portrait ? (w - size) / 2 : w - size - 150;
  const top = portrait ? h - size - 56 : (h - size) / 2;
  const exit = tween(frame, [158, 176], [0, 1], (x) => x * x);

  return (
    <AbsoluteFill style={{ background: colors.clay }}>
      <Caption
        copy={copy[locale].pick}
        from={62}
        to={170}
        color="#ffffff"
        subColor="#dedff6"
        width={700}
      />
      {PHOTOS.map((photo, i) => {
        const s = SCATTER[i];
        // 近的照片進場快，遠的慢。
        const rise = tween(frame, [0, 46 / s.z + 8], [h * 1.1 * s.z, 0]);
        const settle = tween(frame, [34 + i, 74 + i], [0, 1], easeInOut);
        const gx = left + (i % 3) * (cell + gap) + cell / 2;
        const gy = top + Math.floor(i / 3) * (cell + gap) + cell / 2;
        const x = s.x * w * (1 - settle) + gx * settle;
        const y = (s.y * h - frame * 1.2 * s.z) * (1 - settle) + gy * settle;
        const kept = i < KEPT;
        const judged = 88 + i * 4;
        const aside = kept ? 0 : tween(frame, [judged, judged + 14], [0, 1]);
        const check = kept ? tween(frame, [judged, judged + 12], [0, 1]) : 0;
        return (
          <div
            key={photo}
            style={{
              position: "absolute",
              left: x - cell / 2,
              top: y + rise - cell / 2 - exit * h * (0.9 + 0.25 * s.z),
              width: cell,
              height: cell,
              zIndex: Math.round(s.z * 10),
              transform: `rotate(${s.r * (1 - settle)}deg) scale(${
                s.z * (1 - settle) + settle * (1 - 0.1 * aside)
              })`,
            }}
          >
            <div
              style={{
                width: "100%",
                height: "100%",
                overflow: "hidden",
                borderRadius: 30,
                opacity: 1 - 0.7 * aside,
                boxShadow: `0 24px 50px rgba(10,10,40,${0.35 * (1 - settle)})`,
              }}
            >
              <Img
                src={staticFile(`photos/t${photo}.webp`)}
                style={{ width: "100%", height: "100%", objectFit: "cover" }}
              />
            </div>
            <svg
              viewBox="0 0 24 24"
              style={{
                position: "absolute",
                right: 14,
                top: 14,
                width: 56,
                height: 56,
                transform: `scale(${check})`,
              }}
            >
              <circle cx="12" cy="12" r="11" fill={colors.record} />
              <path
                d="M7.5 12.4l3 3 6-6.4"
                fill="none"
                stroke={colors.ink}
                strokeWidth="2.2"
                strokeLinecap="round"
                strokeLinejoin="round"
              />
            </svg>
          </div>
        );
      })}
    </AbsoluteFill>
  );
};
