import { promises as fs } from "fs";
import path from "path";
import { DeckCanvas } from "@/components/editor/slide-canvas";
import { themeById } from "@/lib/constants";
import type { Device, ProjectState } from "@/lib/types";

export const dynamic = "force-dynamic";

/// 給 capture/export.mjs 用：把整副截圖照原尺寸畫出來，由 Playwright 逐張裁切。
export default async function RenderPage({
  searchParams,
}: {
  searchParams: Promise<{ device: Device; locale: string }>;
}) {
  const { device, locale } = await searchParams;
  const file = path.join(process.cwd(), "app-store-screenshots.json");
  const state = JSON.parse(await fs.readFile(file, "utf8")) as ProjectState;
  return (
    <div id="deck" style={{ position: "absolute", left: 0, top: 0 }}>
      <DeckCanvas
        slides={state.slidesByDevice[device]}
        device={device}
        orientation="portrait"
        theme={themeById(state.themeId)}
        locale={locale}
        appName={state.appName}
        appIcon={state.appIcon}
        connectedCanvas={state.connectedCanvas}
        hideEmpty
      />
    </div>
  );
}
