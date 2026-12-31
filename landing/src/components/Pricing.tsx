import type { Dict } from "@/i18n/dictionaries";

/// 費用：一張價目表，免費的那一列在最上面。
export default function Pricing({ d }: { d: Dict["pricing"] }) {
  return (
    <section className="section section--sunk" id="pricing">
      <div className="wrap">
        <h2 className="h2">{d.h2}</h2>
        <ul className="plans">
          {d.plans.map((plan) => (
            <li key={plan.name}>
              <h3>{plan.name}</h3>
              <p className="plans__desc">{plan.desc}</p>
              <p className="plans__price">
                <strong>{plan.price}</strong>
                {plan.period && <span> {plan.period}</span>}
              </p>
            </li>
          ))}
        </ul>
        <p className="plans__note">{d.note}</p>
      </div>
    </section>
  );
}
