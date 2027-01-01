import { Easing, interpolate, useVideoConfig } from "remotion";

export const easeOut = Easing.bezier(0.16, 1, 0.3, 1);
export const easeInOut = Easing.bezier(0.7, 0, 0.2, 1);

/// 在 [from, to] 之間從 a 走到 b，兩端停住。
export const tween = (
  frame: number,
  [from, to]: [number, number],
  [a, b]: [number, number],
  easing: (t: number) => number = easeOut,
) =>
  interpolate(frame, [from, to], [a, b], {
    easing,
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

export const usePortrait = () => {
  const { width, height } = useVideoConfig();
  return height > width;
};
