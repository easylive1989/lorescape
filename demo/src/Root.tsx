import "./index.css";
import { Composition } from "remotion";
import { Promo, PROMO_LENGTH } from "./Promo";

const SIZES = {
  Wide: { width: 1920, height: 1080 },
  Tall: { width: 1080, height: 1350 },
};

/// 四支：中文／英文各一支橫式（電腦）和 4:5 直式（手機、社群）。
export const RemotionRoot: React.FC = () => (
  <>
    {(["zh", "en"] as const).flatMap((locale) =>
      (["Wide", "Tall"] as const).map((size) => (
        <Composition
          key={`${locale}${size}`}
          id={`Promo-${locale}-${size}`}
          component={Promo}
          durationInFrames={PROMO_LENGTH}
          fps={30}
          {...SIZES[size]}
          defaultProps={{ locale }}
        />
      )),
    )}
  </>
);
