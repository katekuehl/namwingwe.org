import { HONEYPOT_FIELD } from "./formGuard";

/**
 * A field hidden from people and screen readers. Bots that fill in every field
 * fill this one too, and their submission is quietly dropped.
 */
export const HoneypotField = ({ value, onChange }: { value: string; onChange: (value: string) => void }) => (
  <div aria-hidden="true" style={{ position: "absolute", left: "-10000px", width: 1, height: 1, overflow: "hidden" }}>
    <label htmlFor={`${HONEYPOT_FIELD}-field`}>Leave this empty</label>
    <input
      id={`${HONEYPOT_FIELD}-field`}
      name={HONEYPOT_FIELD}
      type="text"
      tabIndex={-1}
      autoComplete="off"
      value={value}
      onChange={(e) => onChange(e.target.value)}
    />
  </div>
);
