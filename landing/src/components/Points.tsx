import type { ReactNode } from "react";

/// 標題在左、幾條說明在右的段落。
export default function Points({
  h2,
  items,
  sunk = false,
  children,
}: {
  h2: string;
  items: { title: string; body: string }[];
  sunk?: boolean;
  children?: ReactNode;
}) {
  return (
    <section className={sunk ? "section section--sunk" : "section"}>
      <div className="wrap points">
        <div>
          <h2 className="h2">{h2}</h2>
          {children}
        </div>
        <ul className="points__list">
          {items.map((item) => (
            <li key={item.title}>
              <h3>{item.title}</h3>
              <p>{item.body}</p>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
