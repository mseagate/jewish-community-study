"use strict";

const adjusted = window.adjustedAssociations;

if (adjusted) {
  const outcome = document.querySelector("#model-outcome");
  const template = document.querySelector("#model-row");
  const figure = document.querySelector("#model-chart");
  const table = document.querySelector("#model-table");
  const count = new Intl.NumberFormat("en-US");
  const decimal = new Intl.NumberFormat("en-US", {
    minimumFractionDigits: 1,
    maximumFractionDigits: 1
  });
  const signed = new Intl.NumberFormat("en-US", {
    minimumFractionDigits: 1,
    maximumFractionDigits: 1,
    signDisplay: "exceptZero"
  });

  // Use one common scale so switching outcomes does not change the visual units.
  const allRows = Object.values(adjusted.outcomes).flatMap(result => result.rows);
  const step = 15;
  const min = step * Math.floor(Math.min(0, ...allRows.map(row => row.lower)) / step);
  const max = step * Math.ceil(Math.max(step, ...allRows.map(row => row.upper)) / step);
  const position = x => 100 * (x - min) / (max - min);
  const scale = document.querySelector("#model-scale");
  for (let mark = min; mark <= max; mark += step) {
    const tick = document.createElement("span");
    tick.textContent = mark;
    scale.append(tick);
  }

  function render() {
    const result = adjusted.outcomes[outcome.value];
    const leader = result.rows.find(row => row.behavior === result.ranking.first);
    const runnerUp = result.rows.find(row => row.behavior === result.ranking.second);
    document.querySelector("#model-sample").textContent =
      `${count.format(result.n)} respondents with all model answers, including ${count.format(result.haredi)} flagged as Haredi.`;
    document.querySelector("#model-chart-title").textContent = `Estimated share answering “${result.topAnswer}”`;
    document.querySelector("#model-table-caption").textContent = `${result.title} sensitivity checks`;
    document.querySelector("#model-takeaway").textContent =
      `${leader.title} had the largest estimated gap in the main model. The predicted share was ${decimal.format(leader.mostPercent)}% for “${leader.most}” and ${decimal.format(leader.leastPercent)}% for “${leader.least}” after averaging over the same respondent profiles.`;

    const ranking = result.ranking;
    const close = ranking.lower <= 0 && ranking.upper >= 0;
    const lead = `The largest gap exceeded the next one (${runnerUp.title}) by an estimated ${decimal.format(ranking.difference)} points.`;
    const range = `The approximate range for that difference is ${decimal.format(ranking.lower)} to ${decimal.format(ranking.upper)} points.`;
    const interpretation = close ? " It includes zero, so the two estimates are difficult to rank." : " The range excludes zero under the model’s uncertainty assumptions. This comparison is exploratory.";
    document.querySelector("#model-ranking").textContent = `${lead} ${range}${interpretation}`;

    figure.replaceChildren(...result.rows.map(row => {
      const item = template.content.cloneNode(true);
      item.querySelector(".model-label").textContent = row.title;
      item.querySelector(".model-estimate").textContent = `${signed.format(row.difference)} points`;
      item.querySelector(".model-endpoints").textContent = `“${row.most}” compared with “${row.least}”`;
      item.querySelector(".model-range").textContent = `Approximate range: ${decimal.format(row.lower)} to ${decimal.format(row.upper)} points`;
      const track = item.querySelector(".model-track");
      track.style.setProperty("--zero", `${position(0)}%`);
      track.style.setProperty("--low", `${position(row.lower)}%`);
      track.style.setProperty("--interval", `${position(row.upper) - position(row.lower)}%`);
      track.style.setProperty("--point", `${position(row.difference)}%`);
      return item;
    }));

    table.replaceChildren(...result.rows.map(row => {
      const record = document.createElement("tr");
      const label = document.createElement("th");
      label.scope = "row";
      label.textContent = row.title;
      record.append(label);
      const values = [
        `${decimal.format(row.leastPercent)}%`, `${decimal.format(row.mostPercent)}%`,
        signed.format(row.unadjustedDifference), signed.format(row.withDenomination),
        signed.format(row.topAnswerOnly)
      ];
      for (const value of values) {
        const cell = document.createElement("td");
        cell.textContent = value;
        record.append(cell);
      }
      return record;
    }));

    document.querySelector("#model-announcement").textContent =
      `${result.title}. ${count.format(result.n)} respondents. ${leader.title} had the largest estimated gap at ${signed.format(leader.difference)} percentage points.`;
  }

  for (const [key, result] of Object.entries(adjusted.outcomes)) {
    outcome.add(new Option(result.title, key));
  }
  outcome.addEventListener("change", render);
  render();
  document.querySelector("#model-content").hidden = false;
} else {
  document.querySelector("#model-error").hidden = false;
}
