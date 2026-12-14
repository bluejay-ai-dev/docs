import { useState } from "react";

export const render = "hydrate";
export const toMarkdown = ({ value }) => "`" + value + "`";

export const Cmd = ({ value }) => {
  const [copied, setCopied] = useState(false);
  const copy = () =>
    navigator.clipboard?.writeText(value).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    });
  return (
    <span className="bj-cmd">
      <code>{value}</code>
      <button type="button" onClick={copy} aria-label={copied ? "Copied" : "Copy command"} title={copied ? "Copied" : "Copy"}>
        <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          {copied ? <path d="M20 6 9 17l-5-5" /> : <><rect x="9" y="9" width="13" height="13" rx="2" /><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1" /></>}
        </svg>
      </button>
    </span>
  );
};
