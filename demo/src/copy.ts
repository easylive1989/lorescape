import type { Locale } from "./theme";

export type CaptionCopy = { title: string[]; sub: string };

export const copy: Record<
  Locale,
  {
    cover: string;
    record: CaptionCopy;
    story: CaptionCopy;
    pick: CaptionCopy;
    trip: CaptionCopy;
    end: string[];
  }
> = {
  zh: {
    cover: "記下這裡",
    record: {
      title: ["到了，", "拍一張就記好"],
      sub: "打開就是相機，地名會自己找好。",
    },
    story: {
      title: ["好奇來歷，", "就聽一段"],
      sub: "以公開資料為本，直接唸給你聽。",
    },
    pick: {
      title: ["晚上，清楚的", "已經挑好"],
      sub: "連拍和拍糊的先放一邊，想改點一下。",
    },
    trip: {
      title: ["回到家，", "整趟都排好了"],
      sub: "照片、心得和故事，照時間放在一起。",
    },
    end: ["下一次出門，", "從這裡開始記。"],
  },
  en: {
    cover: "Right here",
    record: {
      title: ["You arrive.", "One photo saves it."],
      sub: "The app finds the place name for you.",
    },
    story: {
      title: ["Curious?", "Hear its story."],
      sub: "Drawn from public sources, read aloud to you.",
    },
    pick: {
      title: ["Sharp shots,", "already picked."],
      sub: "Repeats and blurry ones are set aside. Tap to change.",
    },
    trip: {
      title: ["Back home,", "it’s all in order."],
      sub: "Photos, notes and stories, sorted by time.",
    },
    end: ["Next time you head out,", "start here."],
  },
};
