import type { Locale } from "./config";

export interface Dict {
  nav: {
    links: { label: string; anchor: string }[];
    downloadApp: string;
    switchTo: string; // 切換鈕顯示文字（指向另一語言）
  };
  storeButtons: { ios: string; android: string };
  hero: {
    h1: string[];
    lede: string;
    note: string;
    screenAlt: string;
  };
  /// 一天的時間軸。`shot` 對應 public/images/app/<locale>/<shot>-<theme>.webp。
  day: {
    h2: string;
    steps: {
      time: string;
      title: string;
      body: string;
      shot: "camera" | "story" | "visit" | "trip";
      alt: string;
    }[];
  };
  ease: { h2: string; items: { title: string; body: string }[] };
  stories: {
    h2: string;
    body: string[];
    place: string;
    imageAlt: string;
    lines: [string, string, string]; // 唸過的、正在唸的、還沒唸的
    placesLabel: string;
  };
  privacy: {
    h2: string;
    items: { title: string; body: string }[];
    link: string;
  };
  pricing: {
    h2: string;
    plans: { name: string; price: string; period: string; desc: string }[];
    note: string;
  };
  finalCTA: { h2: string; body: string; imageAlt: string };
  footer: {
    tag: string;
    colProduct: string;
    colPlaces: string;
    colAbout: string;
    contact: string;
    privacy: string;
    terms: string;
    credits: string;
    copyright: string;
  };
  metadata: {
    title: string;
    description: string;
    keywords: string[];
    ogTitle: string;
    ogDescription: string;
  };
  story: {
    eyebrow: string;
    continueCta: string;
    notFoundTitle: string;
    notFoundBody: string;
  };
}

const zh: Dict = {
  nav: {
    links: [
      { label: "怎麼用", anchor: "#day" },
      { label: "聽故事", anchor: "#stories" },
      { label: "費用", anchor: "#pricing" },
    ],
    downloadApp: "下載 App",
    switchTo: "EN",
  },
  storeButtons: { ios: "下載", android: "下載" },
  hero: {
    h1: ["下一次出門，", "從這裡開始記。"],
    lede: "Lorescape 是旅遊紀錄 App。到一個地方，按一下、拍照，就記好了。照片和心得，回家再慢慢整理。",
    note: "免費，不用先註冊",
    screenAlt: "Lorescape 首頁：兩天一夜旅程的照片和時間軸",
  },
  day: {
    h2: "出門一天，它怎麼幫你記",
    steps: [
      {
        time: "14:20",
        title: "到了，按「記下這裡」",
        body: "打開就是相機。地名會自己找好，照片也自動歸到這趟旅程。不想拍照，直接按完成也會記下來。",
        shot: "camera",
        alt: "拍照畫面：地名已經找好，下面有快門和完成",
      },
      {
        time: "14:30",
        title: "好奇這裡的來歷，就聽一段",
        body: "挑一個想聽的題目，大約 15 秒寫好，直接唸給你聽。眼睛可以留給眼前的風景。",
        shot: "story",
        alt: "故事播放畫面：正在唸屋頂剪黏的由來",
      },
      {
        time: "21:00",
        title: "晚上，看一眼今天的照片",
        body: "連拍的只留最清楚的一張，拍糊的先放一邊。選得不對，點一下就改。想寫，再補一句心得。",
        shot: "visit",
        alt: "挑照片畫面：九張照片裡留下五張，下面是心得",
      },
      {
        time: "回家後",
        title: "整趟旅程已經排好了",
        body: "路線、照片、心得和聽過的故事，按時間放在同一頁。想給朋友看，就分享成長圖。",
        shot: "trip",
        alt: "旅程回顧畫面：路線地圖，接著是第一天的照片和心得",
      },
    ],
  },
  ease: {
    h2: "這些都不用你做",
    items: [
      {
        title: "不用先建旅程",
        body: "記下第一個地點，旅程就開始了。三天沒有新紀錄，就當作結束。",
      },
      {
        title: "不用打地名",
        body: "依你的位置列出附近的地點，選錯了隨時能換。",
      },
      {
        title: "不用怕忘了記",
        body: "回頭從相簿選照片，會依拍照時間分好，勾要的加進來就行。",
      },
    ],
  },
  stories: {
    h2: "站在它面前，聽它的來歷",
    body: [
      "每個故事都以維基百科這類公開資料為本，聽完看得到出處。",
      "找不到可靠的資料時，App 會直接跟你說這裡還沒有故事，不會編一個給你。",
    ],
    place: "聖彼得大殿，梵蒂岡",
    imageAlt: "黃昏時的聖彼得大殿正面",
    lines: [
      "聖彼得大殿是世界上最大的教堂。",
      "可是，它並不是教宗的主教座堂。",
      "真正的那一座在羅馬城的另一頭，叫拉特朗聖若望大殿。",
    ],
    placesLabel: "先讀幾個地方的故事",
  },
  privacy: {
    h2: "照片是你的",
    items: [
      {
        title: "沒登入，就只在手機上",
        body: "紀錄、照片和心得都留在這台手機，不會上傳。",
      },
      {
        title: "登入才備份",
        body: "只備份你留下的照片。上傳前會壓縮，並拿掉照片檔裡的位置資訊。",
      },
      {
        title: "只有你讀得到",
        body: "備份只有你的帳號能開。照片預設等到有 Wi-Fi 才傳，出國也省網路。",
      },
    ],
    link: "看完整的隱私政策",
  },
  pricing: {
    h2: "記錄旅行不用錢",
    plans: [
      {
        name: "免費",
        price: "NT$0",
        period: "",
        desc: "記地點、拍照、寫心得、分享都不限次數，每天可以聽 1 個故事。",
      },
      {
        name: "每週",
        price: "NT$33",
        period: "/ 週",
        desc: "故事不限次數，一趟旅行剛好。",
      },
      { name: "每月", price: "NT$150", period: "/ 月", desc: "故事不限次數。" },
      {
        name: "每年",
        price: "NT$660",
        period: "/ 年",
        desc: "故事不限次數，平均一個月 NT$55。",
      },
    ],
    note: "以上是台灣的價格，其他地區以商店顯示為準。訂閱到期會自動續訂，隨時可以在 App Store 或 Google Play 取消。",
  },
  finalCTA: {
    h2: "下一趟，想去哪？",
    body: "先把 App 裝好，到了再打開。",
    imageAlt: "通往阿格拉紅堡城門的路",
  },
  footer: {
    tag: "旅途中記下來，回家慢慢看。",
    colProduct: "產品",
    colPlaces: "地方的故事",
    colAbout: "關於",
    contact: "聯絡我們",
    privacy: "隱私政策",
    terms: "使用條款",
    credits: "圖片來源",
    copyright: "© 2026 Lorescape",
  },
  metadata: {
    title:
      "Lorescape 讀景｜旅遊紀錄 App：記地點、拍照、寫心得，也能聽景點語音導覽",
    description:
      "Lorescape 讀景是免費的旅遊紀錄 App。到一個地方按一下、拍照就記好，回家再挑照片、寫心得，整趟旅程自動排成時間軸。還能聽眼前景點的 AI 語音導覽，每天免費一個。",
    keywords: [
      "旅遊紀錄 app",
      "旅行日記 app",
      "旅遊日記",
      "旅行手帳 app",
      "旅遊相簿",
      "語音導覽 app",
      "景點導覽 app",
      "AI 導覽",
      "Lorescape",
      "讀景",
    ],
    ogTitle: "Lorescape：下一次出門，從這裡開始記",
    ogDescription:
      "到一個地方，按一下、拍照，就記好了。照片和心得，回家再慢慢整理。",
  },
  story: {
    eyebrow: "Lorescape 地方故事",
    continueCta: "下載 Lorescape，走到哪都能聽一段，也把你的旅程記下來。",
    notFoundTitle: "找不到這則故事",
    notFoundBody: "這個網址沒有故事。下載 Lorescape，走到哪都能聽那裡的來歷。",
  },
};

const en: Dict = {
  nav: {
    links: [
      { label: "How it works", anchor: "#day" },
      { label: "Stories", anchor: "#stories" },
      { label: "Pricing", anchor: "#pricing" },
    ],
    downloadApp: "Get the app",
    switchTo: "中文",
  },
  storeButtons: { ios: "Download on the", android: "Get it on" },
  hero: {
    h1: ["Next time you", "head out, start here."],
    lede: "Lorescape is a travel journal app. Tap once when you get somewhere, take a photo, and it’s recorded. Sort the photos and write notes when you’re home.",
    note: "Free, no sign-up needed",
    screenAlt:
      "Lorescape home screen: photos and a timeline from a two-day trip",
  },
  day: {
    h2: "How it keeps up with your day",
    steps: [
      {
        time: "14:20",
        title: "You arrive. Tap “Record this place”",
        body: "It opens on the camera. The place name is found for you, and photos go into the current trip. Don’t feel like taking one? Tap Done and the place is still recorded.",
        shot: "camera",
        alt: "Camera screen with the place name already filled in, a shutter and a Done button",
      },
      {
        time: "14:30",
        title: "Curious about it? Hear a story",
        body: "Pick a topic. It’s written in about 15 seconds and read aloud, so your eyes can stay on the view.",
        shot: "story",
        alt: "Story player reading about the temple’s roof decorations",
      },
      {
        time: "21:00",
        title: "In the evening, glance at today’s photos",
        body: "Of each burst, the sharpest shot is kept and blurry ones are set aside. Tap any photo to change that, and add a line if you like.",
        shot: "visit",
        alt: "Photo picking screen: five of nine photos kept, with a note below",
      },
      {
        time: "Home",
        title: "The whole trip is already in order",
        body: "Route, photos, notes and the stories you heard, by time, on one page. Share it with friends as a long image.",
        shot: "trip",
        alt: "Trip page: a route map, then day one with photos and a note",
      },
    ],
  },
  ease: {
    h2: "Things you don’t have to do",
    items: [
      {
        title: "Set up a trip",
        body: "Record your first place and the trip begins. After three days with nothing new, it ends.",
      },
      {
        title: "Type place names",
        body: "Places near you are listed by location. Picked the wrong one? Change it anytime.",
      },
      {
        title: "Remember every stop",
        body: "Pick photos from your album later. They’re grouped by when you took them, so you just check the ones you want.",
      },
    ],
  },
  stories: {
    h2: "Stand in front of it and hear how it came to be",
    body: [
      "Every story draws on public sources such as Wikipedia, and the sources are listed.",
      "When there’s nothing reliable to go on, the app tells you there’s no story here yet. It won’t make one up.",
    ],
    place: "St. Peter’s Basilica, Vatican City",
    imageAlt: "The front of St. Peter’s Basilica at dusk",
    lines: [
      "St. Peter’s is the largest church in the world.",
      "Yet it isn’t the pope’s cathedral.",
      "That one stands across the city: the Archbasilica of St. John Lateran.",
    ],
    placesLabel: "Read a few first",
  },
  privacy: {
    h2: "Your photos are yours",
    items: [
      {
        title: "Not signed in? It stays on your phone",
        body: "Places, photos and notes are kept on the device and never uploaded.",
      },
      {
        title: "Backup starts when you sign in",
        body: "Only the photos you keep are backed up. They’re compressed first, and location data is stripped from the files.",
      },
      {
        title: "Only you can open it",
        body: "Backups can be read by your account alone. By default photos wait for Wi-Fi, so they won’t use roaming data.",
      },
    ],
    link: "Read the full privacy policy",
  },
  pricing: {
    h2: "Recording your trips is free",
    plans: [
      {
        name: "Free",
        price: "NT$0",
        period: "",
        desc: "Unlimited places, photos, notes and sharing, plus one story a day.",
      },
      {
        name: "Weekly",
        price: "NT$33",
        period: "/ week",
        desc: "Unlimited stories. Just right for one trip.",
      },
      {
        name: "Monthly",
        price: "NT$150",
        period: "/ month",
        desc: "Unlimited stories.",
      },
      {
        name: "Yearly",
        price: "NT$660",
        period: "/ year",
        desc: "Unlimited stories, about NT$55 a month.",
      },
    ],
    note: "Prices shown are for Taiwan. Your store shows the price in your region. Subscriptions renew automatically and can be canceled anytime in the App Store or Google Play.",
  },
  finalCTA: {
    h2: "Where to next?",
    body: "Install it now. Open it when you get there.",
    imageAlt: "The road leading to the gate of Agra Fort",
  },
  footer: {
    tag: "Record it on the road. Look back at home.",
    colProduct: "Product",
    colPlaces: "Place stories",
    colAbout: "About",
    contact: "Contact",
    privacy: "Privacy Policy",
    terms: "Terms of Use",
    credits: "Image Credits",
    copyright: "© 2026 Lorescape",
  },
  metadata: {
    title: "Lorescape | Travel Journal App with Photos, Notes and Audio Guides",
    description:
      "Lorescape is a free travel journal app. Tap once, take a photo, and the place is recorded. Sort photos and add notes later, and hear an AI audio guide wherever you are.",
    keywords: [
      "travel journal app",
      "travel diary app",
      "trip journal",
      "travel log app",
      "audio tour guide app",
      "AI tour guide",
      "self-guided tour",
      "Lorescape",
    ],
    ogTitle: "Lorescape: next time you head out, start here",
    ogDescription:
      "Tap once when you get somewhere, take a photo, and it’s recorded. Sort the rest when you’re home.",
  },
  story: {
    eyebrow: "Lorescape place stories",
    continueCta:
      "Get Lorescape to hear stories wherever you go, and keep a record of the trip.",
    notFoundTitle: "We couldn’t find this story",
    notFoundBody:
      "There’s no story at this address. Get Lorescape and hear how the places you visit came to be.",
  },
};

export const dictionaries: Record<Locale, Dict> = { zh, en };

export function getDictionary(locale: Locale): Dict {
  return dictionaries[locale];
}
