"use strict";

const survey = window.surveySummaries;

if (survey) {
  const behavior = document.querySelector("#behavior");
  const outcome = document.querySelector("#outcome");
  const answer = document.querySelector("#answer");
  const chart = document.querySelector("#chart");
  const chartRow = document.querySelector("#chart-row");
  const count = new Intl.NumberFormat("en-US");
  const decimal = new Intl.NumberFormat("en-US", {
    minimumFractionDigits: 1,
    maximumFractionDigits: 1
  });

  function addMeasureOptions(select, measures) {
    for (const [key, measure] of Object.entries(measures)) {
      select.add(new Option(measure.title, key));
    }
  }

  function updateAnswerOptions() {
    // Outcome scales have different wording. Start at the strongest answer.
    const labels = survey.outcomes[outcome.value].answers;
    answer.replaceChildren(...labels.map((label, index) => new Option(label, index)));
    answer.selectedIndex = labels.length - 1;
  }

  function render() {
    const activity = survey.behaviors[behavior.value];
    const measure = survey.outcomes[outcome.value];
    const selectedAnswer = Number(answer.value);
    const chosen = measure.answers[selectedAnswer];
    const groups = survey.results[outcome.value][behavior.value];
    const total = groups.reduce((sum, group) => sum + group.n, 0);

    document.querySelector("#chart-title").textContent = `Share answering “${chosen}”`;
    document.querySelector("#chart-subtitle").textContent = `${measure.title} · ${activity.title}`;
    document.querySelector("#sample").textContent =
      `${count.format(total)} respondents answered both questions. Percentages use survey weights.`;
    document.querySelector("#behavior-note").textContent = activity.note;
    document.querySelector("#outcome-note").textContent = measure.note;

    const rows = groups.map((group, index) => {
      const row = chartRow.content.cloneNode(true);
      const share = group.percentages[selectedAnswer];
      row.querySelector(".group-label").textContent = activity.answers[index];
      row.querySelector(".group-share").textContent = share === null ? "Unavailable" : `${decimal.format(share)}%`;
      row.querySelector(".group-count").textContent = `${count.format(group.n)} responses`;
      row.querySelector(".bar").style.width = `${share ?? 0}%`;
      return row;
    });
    chart.replaceChildren(...rows);

    // Compare the most frequent group with the least frequent group.
    // Subtract the full-precision shares before rounding the gap.
    const last = groups.length - 1;
    const least = groups[0].percentages[selectedAnswer];
    const most = groups[last].percentages[selectedAnswer];
    const gap = document.querySelector("#gap");
    const unit = document.querySelector("#gap-unit");
    const description = document.querySelector("#gap-description");
    if (least === null || most === null) {
      gap.textContent = "Unavailable";
      unit.hidden = true;
      description.textContent = "The least and most frequent groups both need valid answers to calculate a gap.";
    } else {
      const difference = most - least;
      const displayed = Number(difference.toFixed(1));
      gap.textContent = `${displayed > 0 ? "+" : ""}${decimal.format(displayed || 0)}`;
      unit.hidden = false;
      description.textContent = `“${activity.answers[last]}” compared with “${activity.answers[0]}”.`;
    }
    document.querySelector("#announcement").textContent =
      `${activity.title}, ${measure.title}, ${chosen}. ${count.format(total)} responses. Difference: ${gap.textContent}${unit.hidden ? "" : " percentage points"}.`;
  }

  addMeasureOptions(behavior, survey.behaviors);
  addMeasureOptions(outcome, survey.outcomes);
  outcome.value = "jimport";
  updateAnswerOptions();
  document.querySelector("#explorer-controls").addEventListener("submit", event => event.preventDefault());
  behavior.addEventListener("change", render);
  answer.addEventListener("change", render);
  outcome.addEventListener("change", () => {
    updateAnswerOptions();
    render();
  });
  render();
  document.querySelector("#explorer-content").hidden = false;
} else {
  document.querySelector("#data-error").hidden = false;
}
