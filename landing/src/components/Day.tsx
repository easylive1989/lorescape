import AppShot from "./AppShot";
import type { Dict } from "@/i18n/dictionaries";
import type { Locale } from "@/i18n/config";

/// 用 App 自己的時間軸，把一天的用法走一遍。
export default function Day({ d, locale }: { d: Dict["day"]; locale: Locale }) {
  return (
    <section className="section" id="day">
      <div className="wrap">
        <h2 className="h2">{d.h2}</h2>
        <ol className="day">
          {d.steps.map((step) => (
            <li className="stop" key={step.shot}>
              <p className="stop__time">{step.time}</p>
              <div className="stop__text">
                <h3>{step.title}</h3>
                <p>{step.body}</p>
              </div>
              <div className={`stop__shot stop__shot--${step.shot}`}>
                <AppShot locale={locale} name={step.shot} alt={step.alt} />
              </div>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
