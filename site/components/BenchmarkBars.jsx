const TYPE_LABELS = {
  "post-trained": "Post-trained",
  frontier: "Closed frontier",
  open: "Open base",
};

const parseRows = (data) =>
  String(data || "")
    .split(";")
    .map((entry) => entry.trim())
    .filter(Boolean)
    .map((entry) => {
      const [label, value, display, type] = entry.split("|").map((p) => (p || "").trim());
      return { label, value: Number(value), display, type: type || "frontier" };
    })
    .filter((r) => r.label && Number.isFinite(r.value));

export const BenchmarkBars = ({ data, lowerIsBetter }) => {
  const rows = parseRows(data);
  if (!rows.length) return null;
  const max = Math.max(...rows.map((r) => r.value));
  const best = lowerIsBetter
    ? Math.min(...rows.map((r) => r.value))
    : max;
  const types = [...new Set(rows.map((r) => r.type))];

  return (
    <div className="bj-bars" role="img" aria-label={rows.map((r) => `${r.label} ${r.display}`).join(", ")}>
      {rows.map((r) => (
        <div className="bj-bar-row" key={r.label}>
          <div className="bj-bar-label">{r.label}</div>
          <div className="bj-bar-track">
            <div
              className={`bj-bar-fill bj-bar-${r.type}${r.value === best ? " bj-bar-best" : ""}`}
              style={{ width: `${Math.max((r.value / max) * 100, 1.5)}%` }}
            />
            <span className="bj-bar-value">{r.display}</span>
          </div>
        </div>
      ))}
      <div className="bj-bar-legend">
        {types.map((t) => (
          <span className="bj-bar-key" key={t}>
            <span className={`bj-bar-swatch bj-bar-${t}`} />
            {TYPE_LABELS[t] || t}
          </span>
        ))}
        {lowerIsBetter ? <span className="bj-bar-note">Shorter is better</span> : null}
      </div>
    </div>
  );
};

export const toMarkdown = ({ data }) =>
  parseRows(data)
    .map((r) => `- ${r.label}: ${r.display} (${TYPE_LABELS[r.type] || r.type})`)
    .join("\n");
