const STORAGE_KEY = "dd-driver-tracker-web-v1";

const expenseCategories = [
  "Gas",
  "Maintenance",
  "Tires",
  "Car Wash",
  "Parking",
  "Tolls",
  "Phone/Accessories",
  "Delivery Supplies",
  "Other"
];

const defaultSettings = {
  mileageRate: 0.725,
  googleSheetId: "",
  strongEarningsPerMile: 2,
  strongEarningsPerHour: 25,
  okayEarningsPerMile: 1.5,
  okayEarningsPerHour: 18,
  longShiftReminderHours: 8
};

let state = loadState();
let activeTab = "today";
let dashboardPeriod = "week";
let modal = null;
let toast = "";
let photoCache = {};

const app = document.querySelector("#app");

function loadState() {
  const saved = localStorage.getItem(STORAGE_KEY);
  if (!saved) {
    return { shifts: [], expenses: [], settings: { ...defaultSettings } };
  }

  try {
    const parsed = JSON.parse(saved);
    return {
      shifts: Array.isArray(parsed.shifts) ? parsed.shifts : [],
      expenses: Array.isArray(parsed.expenses) ? parsed.expenses : [],
      settings: { ...defaultSettings, ...(parsed.settings || {}) }
    };
  } catch {
    return { shifts: [], expenses: [], settings: { ...defaultSettings } };
  }
}

function saveState() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
}

function uid() {
  return crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(16).slice(2)}`;
}

function money(value) {
  return Number(value || 0).toLocaleString("en-US", { style: "currency", currency: "USD" });
}

function fixed(value, digits = 1) {
  return Number(value || 0).toLocaleString("en-US", {
    minimumFractionDigits: digits,
    maximumFractionDigits: digits
  });
}

function dateText(iso) {
  return new Date(iso).toLocaleDateString("en-US", { month: "short", day: "numeric" });
}

function timeText(iso) {
  return new Date(iso).toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit" });
}

function dateInputValue(iso = new Date()) {
  return new Date(iso).toISOString().slice(0, 10);
}

function timeInputValue(iso = new Date()) {
  return new Date(iso).toTimeString().slice(0, 5);
}

function combineDateTime(date, time) {
  return new Date(`${date}T${time || "00:00"}`).toISOString();
}

function escapeHtml(value = "") {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

function parseNumber(value) {
  const parsed = Number(String(value || "").replace(/[$,]/g, ""));
  return Number.isFinite(parsed) ? parsed : 0;
}

function activeShift() {
  return state.shifts.find((shift) => !shift.endTime);
}

function findShift(id) {
  return state.shifts.find((shift) => shift.id === id);
}

function findExpense(id) {
  return state.expenses.find((expense) => expense.id === id);
}

function shiftMiles(shift) {
  if (!shift.endOdometer) return 0;
  return Math.max(0, Number(shift.endOdometer) - Number(shift.startOdometer));
}

function shiftHours(shift) {
  const end = shift.endTime ? new Date(shift.endTime) : new Date();
  return Math.max(0, (end - new Date(shift.startTime)) / 36e5);
}

function shiftEarnings(shift) {
  return Number(shift.totalPay || 0) + Number(shift.tips || 0);
}

function periodRange(period) {
  const now = new Date();
  const start = new Date(now);
  start.setHours(0, 0, 0, 0);

  if (period === "week") {
    const day = start.getDay();
    start.setDate(start.getDate() + (day === 0 ? -6 : 1 - day));
  }
  if (period === "month") start.setDate(1);
  if (period === "year") start.setMonth(0, 1);

  const end = new Date(start);
  if (period === "week") end.setDate(start.getDate() + 7);
  if (period === "month") end.setMonth(start.getMonth() + 1);
  if (period === "year") end.setFullYear(start.getFullYear() + 1);
  return { start, end };
}

function inRange(iso, range) {
  const date = new Date(iso);
  return date >= range.start && date < range.end;
}

function metricsFor(shifts, expenses, range) {
  const closed = shifts.filter((shift) => shift.endTime && inRange(shift.date, range));
  const periodExpenses = expenses.filter((expense) => inRange(expense.date, range));
  const totalMiles = closed.reduce((sum, shift) => sum + shiftMiles(shift), 0);
  const totalHours = closed.reduce((sum, shift) => sum + shiftHours(shift), 0);
  const totalPay = closed.reduce((sum, shift) => sum + Number(shift.totalPay || 0), 0);
  const totalTips = closed.reduce((sum, shift) => sum + Number(shift.tips || 0), 0);
  const totalOrders = closed.reduce((sum, shift) => sum + Number(shift.orderCount || 0), 0);
  const totalExpenses = periodExpenses.reduce((sum, expense) => sum + Number(expense.amount || 0), 0);
  const gasExpenses = periodExpenses
    .filter((expense) => expense.category === "Gas")
    .reduce((sum, expense) => sum + Number(expense.amount || 0), 0);
  const totalEarnings = totalPay + totalTips;

  return {
    totalPay,
    totalTips,
    totalEarnings,
    totalMiles,
    totalHours,
    totalOrders,
    totalExpenses,
    gasExpenses,
    netProfit: totalEarnings - totalExpenses,
    mileageDeduction: totalMiles * Number(state.settings.mileageRate || 0),
    earningsPerHour: totalHours ? totalEarnings / totalHours : 0,
    earningsPerMile: totalMiles ? totalEarnings / totalMiles : 0,
    milesPerOrder: totalOrders ? totalMiles / totalOrders : 0,
    earningsPerOrder: totalOrders ? totalEarnings / totalOrders : 0,
    tipPercentage: totalEarnings ? totalTips / totalEarnings : 0
  };
}

function scoreFor(metrics) {
  const s = state.settings;
  if (
    metrics.earningsPerMile >= s.strongEarningsPerMile &&
    metrics.earningsPerHour >= s.strongEarningsPerHour
  ) {
    return { key: "strong", label: "Strong", text: "High earnings per mile and hour." };
  }
  if (
    metrics.earningsPerMile >= s.okayEarningsPerMile &&
    metrics.earningsPerHour >= s.okayEarningsPerHour
  ) {
    return { key: "okay", label: "Okay", text: "Watch mileage and low-value orders." };
  }
  if (metrics.earningsPerMile < s.okayEarningsPerMile) {
    return { key: "weak", label: "Weak", text: "Low earnings per mile is pulling this down." };
  }
  return { key: "weak", label: "Weak", text: "Low hourly earnings is pulling this down." };
}

function weekdayRows(range) {
  const labels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  return labels.map((label, index) => {
    const weekday = index === 6 ? 0 : index + 1;
    const shifts = state.shifts.filter(
      (shift) => shift.endTime && inRange(shift.date, range) && new Date(shift.date).getDay() === weekday
    );
    const expenses = state.expenses.filter(
      (expense) => inRange(expense.date, range) && new Date(expense.date).getDay() === weekday
    );
    return { label, metrics: metricsFor(shifts, expenses, range) };
  });
}

function statusBadge(status = "pending") {
  return `<span class="badge ${status}">${status[0].toUpperCase()}${status.slice(1)}</span>`;
}

function icon(name) {
  const paths = {
    today: '<path d="M13 2 4 14h7l-2 8 9-12h-7l2-8Z"/>',
    shifts: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
    expenses: '<path d="M7 3h10a2 2 0 0 1 2 2v16l-3-2-3 2-3-2-3 2V5a2 2 0 0 1 2-2Z"/><path d="M9 8h6M9 12h6M9 16h4"/>',
    dashboard: '<path d="M4 19V5M10 19V9M16 19V3M22 19H2"/>',
    settings: '<path d="M12 15.5A3.5 3.5 0 1 0 12 8a3.5 3.5 0 0 0 0 7.5Z"/><path d="M19.4 15a1.7 1.7 0 0 0 .34 1.88l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06A1.7 1.7 0 0 0 15 19.4a1.7 1.7 0 0 0-1 .6 1.7 1.7 0 0 0-.4 1.1V21a2 2 0 1 1-4 0v-.09A1.7 1.7 0 0 0 8.6 19.4a1.7 1.7 0 0 0-1.88.34l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.7 1.7 0 0 0 4.6 15a1.7 1.7 0 0 0-.6-1 1.7 1.7 0 0 0-1.1-.4H3a2 2 0 1 1 0-4h.09A1.7 1.7 0 0 0 4.6 8.6a1.7 1.7 0 0 0-.34-1.88l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.7 1.7 0 0 0 9 4.6a1.7 1.7 0 0 0 1-.6 1.7 1.7 0 0 0 .4-1.1V3a2 2 0 1 1 4 0v.09A1.7 1.7 0 0 0 15.4 4.6a1.7 1.7 0 0 0 1.88-.34l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06A1.7 1.7 0 0 0 19.4 9c.18.38.5.7.9.88.23.1.47.14.7.13H21a2 2 0 1 1 0 4h-.09a1.7 1.7 0 0 0-1.51 1Z"/>'
  };
  return `<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${paths[name]}</svg>`;
}

function render() {
  app.innerHTML = `
    <div class="app">
      <div class="shell">
        <header class="topbar">
          <div class="brand">
            <div class="brand-mark">A</div>
            <div>
              <h1>Amanda's Dash Tracker</h1>
              <p>Chrome on iOS web app</p>
            </div>
          </div>
          <span class="sync-chip">${state.shifts.length + state.expenses.length} records</span>
        </header>
        ${screen()}
      </div>
    </div>
    ${bottomNav()}
    ${modal || ""}
    ${toast ? `<div class="toast">${escapeHtml(toast)}</div>` : ""}
  `;
}

function screen() {
  if (activeTab === "today") return todayScreen();
  if (activeTab === "shifts") return shiftsScreen();
  if (activeTab === "expenses") return expensesScreen();
  if (activeTab === "dashboard") return dashboardScreen();
  return settingsScreen();
}

function titleBlock(title, subtitle) {
  return `<div class="screen-title"><h2>${title}</h2><p>${subtitle}</p></div>`;
}

function todayScreen() {
  const active = activeShift();
  const lastShift = state.shifts
    .filter((shift) => shift.endTime)
    .sort((a, b) => new Date(b.startTime) - new Date(a.startTime))[0];

  return `
    ${titleBlock("Today", active ? "Shift running. Review or correct it any time." : "Ready for the next dash.")}
    <main class="stack">
      ${active ? activeShiftCard(active) : noActiveShiftCard()}
      <div class="actions ${active ? "three-actions" : ""}">
        <button class="primary" data-action="open-start">${active ? "New Shift" : "Start Shift"}</button>
        ${active ? `<button class="ghost" data-action="edit-shift" data-id="${active.id}">Edit Active</button>` : ""}
        <button class="secondary" data-action="${active ? "open-end" : "open-expense"}">${active ? "End Shift" : "Add Expense"}</button>
      </div>
      ${warnings()}
      ${lastShift ? lastShiftCard(lastShift) : ""}
    </main>
  `;
}

function noActiveShiftCard() {
  return `
    <section class="card stack">
      <div class="row-head">
        <div class="row-title">
          <strong>No active shift</strong>
          <span class="muted">Start with your odometer. Use the camera button to save a photo backup.</span>
        </div>
        ${statusBadge("pending")}
      </div>
    </section>
  `;
}

function activeShiftCard(shift) {
  const hours = shiftHours(shift);
  return `
    <section class="card stack">
      <div class="row-head">
        <div class="row-title">
          <strong>Active shift</strong>
          <span class="muted">Started ${timeText(shift.startTime)}</span>
        </div>
        ${statusBadge(shift.syncStatus)}
      </div>
      <div class="mini-grid">
        ${mini("Elapsed", `${fixed(hours)}h`)}
        ${mini("Start odo", fixed(shift.startOdometer))}
        ${mini("Photo", shift.startPhoto ? "Saved" : "-")}
      </div>
    </section>
  `;
}

function lastShiftCard(shift) {
  return `
    <section class="card stack">
      <div class="row-head">
        <div class="row-title">
          <strong>Last shift</strong>
          <span class="muted">${dateText(shift.date)} - ${timeText(shift.startTime)}-${timeText(shift.endTime)}</span>
        </div>
        <span class="amount">${money(shiftEarnings(shift))}</span>
      </div>
      <div class="mini-grid">
        ${mini("Hours", fixed(shiftHours(shift)))}
        ${mini("Miles", fixed(shiftMiles(shift)))}
        ${mini("Orders", shift.orderCount || 0)}
      </div>
    </section>
  `;
}

function warnings() {
  const active = activeShift();
  if (!active) return "";
  const hours = shiftHours(active);
  if (hours < Number(state.settings.longShiftReminderHours || 8)) return "";
  return `<section class="warning"><strong>Long active shift</strong><p class="muted">This shift has been running ${fixed(hours)} hours.</p></section>`;
}

function shiftsScreen() {
  const shifts = [...state.shifts].sort((a, b) => new Date(b.startTime) - new Date(a.startTime));
  return `
    ${titleBlock("Shifts", "Review, edit, and correct shift records.")}
    <main class="stack">
      ${shifts.length ? shifts.map(shiftRow).join("") : emptyState("No shifts yet", "Start your first shift from Today.")}
    </main>
  `;
}

function shiftRow(shift) {
  return `
    <article class="row-card">
      <div class="row-head">
        <div class="row-title">
          <strong>${dateText(shift.date)}</strong>
          <span class="muted">${shift.endTime ? `${timeText(shift.startTime)}-${timeText(shift.endTime)}` : `Active since ${timeText(shift.startTime)}`}</span>
        </div>
        ${statusBadge(shift.syncStatus)}
      </div>
      <div class="mini-grid">
        ${mini("Earned", money(shiftEarnings(shift)))}
        ${mini("Miles", fixed(shiftMiles(shift)))}
        ${mini("Photos", `${shift.startPhoto ? 1 : 0}${shift.endPhoto ? "+1" : ""}`)}
      </div>
      <div class="actions">
        <button class="ghost" data-action="edit-shift" data-id="${shift.id}">Edit</button>
        <button class="danger" data-action="delete-shift" data-id="${shift.id}">Delete</button>
      </div>
    </article>
  `;
}

function expensesScreen() {
  const expenses = [...state.expenses].sort((a, b) => new Date(b.date) - new Date(a.date));
  return `
    ${titleBlock("Expenses", "Use the camera for receipts and gas pump screens.")}
    <main class="stack">
      <button class="primary" data-action="open-expense">Add Expense</button>
      ${expenses.length ? expenses.map(expenseRow).join("") : emptyState("No expenses yet", "Capture a receipt or gas pump screen, then confirm the suggested fields.")}
    </main>
  `;
}

function expenseRow(expense) {
  return `
    <article class="row-card">
      <div class="row-head">
        <div class="row-title">
          <strong>${escapeHtml(expense.vendor || expense.category)}</strong>
          <span class="muted">${escapeHtml(expense.category)} - ${dateText(expense.date)}</span>
        </div>
        <span class="amount">${money(expense.amount)}</span>
      </div>
      <div class="mini-grid">
        ${mini("Source", expense.sourceType || "Manual")}
        ${mini("Gallons", expense.gallons ? fixed(expense.gallons, 2) : "-")}
        ${mini("Photo", expense.photo ? "Saved" : "-")}
      </div>
      <div class="actions">
        <button class="ghost" data-action="edit-expense" data-id="${expense.id}">Edit</button>
        <button class="danger" data-action="delete-expense" data-id="${expense.id}">Delete</button>
      </div>
    </article>
  `;
}

function dashboardScreen() {
  const range = periodRange(dashboardPeriod);
  const metrics = metricsFor(state.shifts, state.expenses, range);
  const score = scoreFor(metrics);
  return `
    ${titleBlock("Dashboard", "A quick read on whether the miles were worth it.")}
    <main class="stack">
      <div class="segmented">
        ${["week", "month", "year"].map((period) => `<button class="${dashboardPeriod === period ? "active" : ""}" data-action="set-period" data-period="${period}">${period[0].toUpperCase()}${period.slice(1)}</button>`).join("")}
      </div>
      <section class="score-card">
        <div class="score-main">
          <div>
            <span class="muted">Profitability</span>
            <strong>${score.label}</strong>
            <p class="muted">${score.text}</p>
          </div>
          <span class="badge ${score.key}">${score.label}</span>
        </div>
        <div class="mini-grid">
          ${mini("Earn/mile", money(metrics.earningsPerMile))}
          ${mini("Earn/hour", money(metrics.earningsPerHour))}
          ${mini("Miles/order", fixed(metrics.milesPerOrder))}
        </div>
      </section>
      <section class="grid">
        ${metric("Earnings", money(metrics.totalEarnings))}
        ${metric("Net estimate", money(metrics.netProfit))}
        ${metric("Hours", fixed(metrics.totalHours))}
        ${metric("Miles", `${fixed(metrics.totalMiles)} mi`)}
        ${metric("Orders", metrics.totalOrders)}
        ${metric("Expenses", money(metrics.totalExpenses))}
        ${metric("Gas", money(metrics.gasExpenses))}
        ${metric("Mileage est.", money(metrics.mileageDeduction))}
      </section>
      <section class="card stack">
        <strong>Day of week</strong>
        <div class="table">
          ${weekdayRows(range).map((row) => `
            <div class="table-row">
              <span>${row.label}</span>
              <strong>${money(row.metrics.totalEarnings)}</strong>
              <strong>${fixed(row.metrics.totalMiles)} mi</strong>
              <strong>${money(row.metrics.earningsPerHour)}/h</strong>
            </div>
          `).join("")}
        </div>
      </section>
    </main>
  `;
}

function settingsScreen() {
  const s = state.settings;
  return `
    ${titleBlock("Settings", "Tune Amanda's tracker for Chrome on iPhone.")}
    <main class="stack">
      <section class="card form-grid">
        <strong>Demo Data</strong>
        <button class="primary" data-action="load-sample">Load Sample Week</button>
      </section>
      <section class="card form-grid">
        <strong>Mileage</strong>
        <label>Mileage rate
          <input data-setting="mileageRate" inputmode="decimal" value="${s.mileageRate}">
        </label>
      </section>
      <section class="card form-grid">
        <strong>Google Sheets</strong>
        <label>Sheet ID
          <input data-setting="googleSheetId" autocomplete="off" value="${escapeHtml(s.googleSheetId)}">
        </label>
      </section>
      <section class="card form-grid">
        <strong>Profitability Thresholds</strong>
        <div class="form-two">
          <label>Strong earn/mile <input data-setting="strongEarningsPerMile" inputmode="decimal" value="${s.strongEarningsPerMile}"></label>
          <label>Strong earn/hour <input data-setting="strongEarningsPerHour" inputmode="decimal" value="${s.strongEarningsPerHour}"></label>
        </div>
        <div class="form-two">
          <label>Okay earn/mile <input data-setting="okayEarningsPerMile" inputmode="decimal" value="${s.okayEarningsPerMile}"></label>
          <label>Okay earn/hour <input data-setting="okayEarningsPerHour" inputmode="decimal" value="${s.okayEarningsPerHour}"></label>
        </div>
      </section>
      <section class="card form-grid">
        <strong>Data</strong>
        <button class="danger" data-action="clear-data">Clear Local Data</button>
      </section>
    </main>
  `;
}

function metric(title, value) {
  return `<div class="metric"><span>${title}</span><strong>${value}</strong></div>`;
}

function mini(title, value) {
  return `<div class="mini"><span>${title}</span><strong>${value}</strong></div>`;
}

function emptyState(title, message) {
  return `<section class="card empty"><strong>${title}</strong><p class="muted">${message}</p></section>`;
}

function bottomNav() {
  const items = [
    ["today", "Today"],
    ["shifts", "Shifts"],
    ["expenses", "Expenses"],
    ["dashboard", "Dashboard"],
    ["settings", "Settings"]
  ];
  return `
    <nav class="bottom-nav" aria-label="Main navigation">
      <div class="bottom-nav-inner">
        ${items.map(([key, label]) => `
          <button class="nav-button ${activeTab === key ? "active" : ""}" data-action="tab" data-tab="${key}">
            ${icon(key)}
            <span>${label}</span>
          </button>
        `).join("")}
      </div>
    </nav>
  `;
}

function openModal(title, body) {
  photoCache = {};
  modal = `
    <div class="modal-backdrop" data-modal-backdrop>
      <section class="modal" role="dialog" aria-modal="true" aria-label="${escapeHtml(title)}">
        <div class="modal-content">
          <div class="modal-head">
            <h3>${title}</h3>
            <button class="ghost compact" type="button" data-action="close-modal">Close</button>
          </div>
          ${body}
        </div>
      </section>
    </div>
  `;
  render();
}

function photoCapture(key, label, role, existingPhoto = "", helper = "") {
  const preview = existingPhoto
    ? `<img class="photo-preview" data-preview="${key}" src="${existingPhoto}" alt="${escapeHtml(label)} preview">`
    : `<div class="photo-preview empty-preview" data-preview="${key}">No photo selected</div>`;
  return `
    <section class="photo-box">
      <label>${label}
        <input type="file" accept="image/*" capture="environment" data-photo-key="${key}" data-ocr-role="${role}">
      </label>
      ${preview}
      <p class="muted small" data-photo-status="${key}">${helper || "Take a photo. If text can be detected, the odometer field will be suggested automatically."}</p>
    </section>
  `;
}

function shiftForm(shift = null, mode = "start") {
  const isEdit = Boolean(shift);
  const startDate = dateInputValue(shift?.startTime || new Date());
  const startTime = timeInputValue(shift?.startTime || new Date());
  const endDate = dateInputValue(shift?.endTime || new Date());
  const endTime = timeInputValue(shift?.endTime || new Date());
  const showEnd = mode === "end" || Boolean(shift?.endTime);

  return `
    <form class="form-grid" data-form="${isEdit ? "edit-shift" : mode === "end" ? "end-shift" : "start-shift"}" ${isEdit ? `data-id="${shift.id}"` : ""}>
      <div class="form-two">
        <label>Start date <input name="startDate" type="date" value="${startDate}"></label>
        <label>Start time <input name="startTime" type="time" value="${startTime}"></label>
      </div>
      <label>Starting odometer <input name="startOdometer" inputmode="decimal" required value="${shift?.startOdometer ?? ""}"></label>
      ${photoCapture("startPhoto", "Start odometer photo", "odometer-start", shift?.startPhoto || "")}
      <textarea name="startOcr" data-ocr-text="startPhoto" hidden>${escapeHtml(shift?.startOcr || "")}</textarea>
      ${showEnd ? `
        <div class="form-two">
          <label>End date <input name="endDate" type="date" value="${endDate}"></label>
          <label>End time <input name="endTime" type="time" value="${endTime}"></label>
        </div>
        <label>Ending odometer <input name="endOdometer" inputmode="decimal" value="${shift?.endOdometer ?? ""}"></label>
        ${photoCapture("endPhoto", "End odometer photo", "odometer-end", shift?.endPhoto || "")}
        <textarea name="endOcr" data-ocr-text="endPhoto" hidden>${escapeHtml(shift?.endOcr || "")}</textarea>
        <div class="form-two">
          <label>Total pay <input name="totalPay" inputmode="decimal" value="${shift?.totalPay ?? 0}"></label>
          <label>Tips <input name="tips" inputmode="decimal" value="${shift?.tips ?? 0}"></label>
        </div>
        <label>Orders completed <input name="orderCount" type="number" min="0" step="1" value="${shift?.orderCount ?? 0}"></label>
      ` : ""}
      <label>Notes <textarea name="notes">${escapeHtml(shift?.notes || "")}</textarea></label>
      <button class="primary" type="submit">${isEdit ? "Save Changes" : mode === "end" ? "Save Shift" : "Start Shift"}</button>
    </form>
  `;
}

function startShiftModal() {
  openModal("Start Shift", shiftForm(null, "start"));
}

function endShiftModal() {
  const shift = activeShift();
  if (!shift) return;
  openModal("End Shift", shiftForm(shift, "end"));
}

function editShiftModal(id) {
  const shift = findShift(id);
  if (!shift) return;
  openModal(shift.endTime ? "Edit Shift" : "Edit Active Shift", shiftForm(shift, shift.endTime ? "end" : "start"));
}

function expenseModal(expense = null) {
  const isEdit = Boolean(expense);
  const sourceType = expense?.sourceType || "Manual";
  openModal(isEdit ? "Edit Expense" : "Add Expense", `
    <form class="form-grid" data-form="${isEdit ? "edit-expense" : "expense"}" ${isEdit ? `data-id="${expense.id}"` : ""}>
      <label>Source
        <select name="sourceType" data-expense-source>
          ${["Manual", "Receipt Photo", "Gas Pump Photo"].map((type) => `<option ${sourceType === type ? "selected" : ""}>${type}</option>`).join("")}
        </select>
      </label>
      ${photoCapture("expensePhoto", "Receipt or gas pump photo", "expense", expense?.photo || "", "Chrome on iOS will open the camera or photo picker.")}
      <textarea name="ocrRawText" data-ocr-text="expensePhoto" hidden>${escapeHtml(expense?.ocrRawText || "")}</textarea>
      <label>Date <input name="date" type="date" value="${dateInputValue(expense?.date || new Date())}"></label>
      <label>Vendor <input name="vendor" autocomplete="organization" value="${escapeHtml(expense?.vendor || "")}"></label>
      <label>Category
        <select name="category">
          ${expenseCategories.map((category) => `<option ${expense?.category === category ? "selected" : ""}>${category}</option>`).join("")}
        </select>
      </label>
      <div class="form-two">
        <label>Amount <input name="amount" inputmode="decimal" required value="${expense?.amount ?? ""}"></label>
        <label>Tax <input name="tax" inputmode="decimal" value="${expense?.tax || ""}"></label>
      </div>
      <div class="form-two">
        <label>Gallons <input name="gallons" inputmode="decimal" value="${expense?.gallons || ""}"></label>
        <label>Price per gallon <input name="pricePerGallon" inputmode="decimal" value="${expense?.pricePerGallon || ""}"></label>
      </div>
      <label>Payment method <input name="paymentMethod" autocomplete="off" value="${escapeHtml(expense?.paymentMethod || "")}"></label>
      <label>Notes <textarea name="notes">${escapeHtml(expense?.notes || "")}</textarea></label>
      <button class="primary" type="submit">${isEdit ? "Save Changes" : "Save Expense"}</button>
    </form>
  `);
}

function showToast(message) {
  toast = message;
  if (!modal) {
    render();
  } else {
    document.querySelector(".toast")?.remove();
    document.body.insertAdjacentHTML("beforeend", `<div class="toast">${escapeHtml(toast)}</div>`);
  }
  window.setTimeout(() => {
    toast = "";
    if (!modal) {
      render();
    } else {
      document.querySelector(".toast")?.remove();
    }
  }, 2400);
}

function parseOdometer(text) {
  const matches = String(text || "").match(/\d{4,7}(?:\.\d)?/g) || [];
  if (!matches.length) return 0;
  return Math.max(...matches.map((item) => parseNumber(item)));
}

function parseExpenseText(text, sourceType = "") {
  const raw = String(text || "");
  const lines = raw.split(/\n+/).map((line) => line.trim()).filter(Boolean);
  const lower = raw.toLowerCase();
  const isGas = sourceType.includes("Gas") || /fuel|gallon|gal|pump|gas|shell|bp|exxon|mobil|chevron|marathon|speedway|circle k|wawa|sheetz|sunoco/.test(lower);
  const vendor = lines.find((line) => !/\d{1,2}[/-]\d{1,2}|total|amount|visa|mastercard|gallon|fuel/i.test(line)) || "";
  const totals = [...raw.matchAll(/(?:total|amount|sale|paid|purchase)[^\d$]*(?:\$)?\s*(\d+\.\d{2})/gi)].map((match) => parseNumber(match[1]));
  const moneyValues = [...raw.matchAll(/\$?\s*(\d+\.\d{2})/g)].map((match) => parseNumber(match[1])).filter((value) => value > 0);
  const gallons = firstMatchNumber(raw, /(?:gallons?|gal)\D*(\d+(?:\.\d+)?)/i) || firstMatchNumber(raw, /(\d+(?:\.\d+)?)\s*(?:gallons?|gal)/i);
  const pricePerGallon = firstMatchNumber(raw, /(?:price|ppu|\/gal|per gal)\D*(\d+(?:\.\d+)?)/i) || firstMatchNumber(raw, /\$(\d\.\d{2,3})\s*(?:\/gal|per gal)?/i);
  const tax = firstMatchNumber(raw, /tax\D*(\d+\.\d{2})/i);
  const amount = totals[0] || (moneyValues.length ? Math.max(...moneyValues) : 0);

  return {
    vendor: vendor.slice(0, 48),
    category: isGas ? "Gas" : suggestCategory(lower),
    amount,
    tax,
    gallons,
    pricePerGallon
  };
}

function firstMatchNumber(text, regex) {
  const match = String(text || "").match(regex);
  return match ? parseNumber(match[1]) : 0;
}

function suggestCategory(lower) {
  if (/tire/.test(lower)) return "Tires";
  if (/wash/.test(lower)) return "Car Wash";
  if (/park/.test(lower)) return "Parking";
  if (/toll/.test(lower)) return "Tolls";
  if (/phone|charger|cable|accessor/.test(lower)) return "Phone/Accessories";
  if (/bag|cup|sticker|supply/.test(lower)) return "Delivery Supplies";
  if (/oil|repair|service|maintenance/.test(lower)) return "Maintenance";
  return "Other";
}

async function readPhoto(file) {
  const dataUrl = await resizeImage(file, 1280, 0.78);
  let text = "";
  let status = "Photo saved. Automatic reading is not available in this browser, so confirm the fields manually.";

  if ("TextDetector" in window) {
    try {
      const detector = new TextDetector();
      const image = await imageFromDataUrl(dataUrl);
      const detections = await detector.detect(image);
      text = detections.map((item) => item.rawValue).filter(Boolean).join("\n");
      status = text ? "Photo analyzed. Review the suggested fields before saving." : "Photo saved, but no text was detected.";
    } catch {
      status = "Photo saved. The image could not be read automatically.";
    }
  }

  return { dataUrl, text, status };
}

function imageFromDataUrl(dataUrl) {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = reject;
    image.src = dataUrl;
  });
}

function resizeImage(file, maxSize, quality) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = reject;
    reader.onload = () => {
      const image = new Image();
      image.onerror = reject;
      image.onload = () => {
        const scale = Math.min(1, maxSize / Math.max(image.width, image.height));
        const canvas = document.createElement("canvas");
        canvas.width = Math.round(image.width * scale);
        canvas.height = Math.round(image.height * scale);
        const context = canvas.getContext("2d");
        context.drawImage(image, 0, 0, canvas.width, canvas.height);
        resolve(canvas.toDataURL("image/jpeg", quality));
      };
      image.src = reader.result;
    };
    reader.readAsDataURL(file);
  });
}

function applyOcrToForm(role, targetKey) {
  const textarea = document.querySelector(`[data-ocr-text="${targetKey}"]`);
  const text = textarea?.value || photoCache[targetKey]?.text || "";
  const form = textarea?.closest("form");
  if (!form || !text.trim()) {
    showToast("No readable text found yet");
    return;
  }

  if (role.startsWith("odometer")) {
    const odometer = parseOdometer(text);
    const inputName = role === "odometer-end" ? "endOdometer" : "startOdometer";
    const input = form.elements[inputName];
    if (odometer && input) {
      input.value = odometer;
      showToast("Odometer suggested");
    } else {
      showToast("Could not find an odometer number");
    }
    return;
  }

  const sourceType = form.elements.sourceType?.value || "";
  const result = parseExpenseText(text, sourceType);
  if (result.vendor && !form.elements.vendor.value) form.elements.vendor.value = result.vendor;
  if (result.category) form.elements.category.value = result.category;
  if (result.amount && !form.elements.amount.value) form.elements.amount.value = result.amount.toFixed(2);
  if (result.tax && !form.elements.tax.value) form.elements.tax.value = result.tax.toFixed(2);
  if (result.gallons && !form.elements.gallons.value) form.elements.gallons.value = result.gallons;
  if (result.pricePerGallon && !form.elements.pricePerGallon.value) form.elements.pricePerGallon.value = result.pricePerGallon;
  showToast("Expense fields suggested");
}

function shiftPayloadFromForm(form, existing = {}) {
  const startTime = combineDateTime(form.elements.startDate.value, form.elements.startTime.value);
  const hasEnd = Boolean(form.elements.endDate);
  const payload = {
    ...existing,
    date: new Date(startTime).toISOString(),
    startTime,
    startOdometer: parseNumber(form.elements.startOdometer.value),
    startOcr: form.elements.startOcr?.value || "",
    startPhoto: photoCache.startPhoto?.dataUrl || existing.startPhoto || "",
    notes: form.elements.notes?.value || "",
    syncStatus: "pending",
    updatedAt: new Date().toISOString()
  };

  if (hasEnd) {
    const endTime = combineDateTime(form.elements.endDate.value, form.elements.endTime.value);
    payload.endTime = endTime;
    payload.endOdometer = parseNumber(form.elements.endOdometer.value);
    payload.totalPay = parseNumber(form.elements.totalPay.value);
    payload.tips = parseNumber(form.elements.tips.value);
    payload.orderCount = Math.max(0, parseInt(form.elements.orderCount.value || "0", 10));
    payload.endOcr = form.elements.endOcr?.value || "";
    payload.endPhoto = photoCache.endPhoto?.dataUrl || existing.endPhoto || "";
  }

  return payload;
}

function validateShift(payload) {
  if (payload.startOdometer <= 0) return "Enter a starting odometer";
  if (payload.endTime) {
    if (new Date(payload.endTime) <= new Date(payload.startTime)) return "End time must be after start time";
    if (payload.endOdometer <= payload.startOdometer) return "Ending odometer must be greater";
    if (payload.totalPay < 0 || payload.tips < 0 || payload.orderCount < 0) return "Pay, tips, and orders cannot be negative";
  }
  return "";
}

function expensePayloadFromForm(form, existing = {}) {
  const date = new Date(`${form.elements.date.value}T12:00`).toISOString();
  return {
    ...existing,
    date,
    vendor: form.elements.vendor.value || "",
    category: form.elements.category.value || "Other",
    amount: parseNumber(form.elements.amount.value),
    tax: parseNumber(form.elements.tax.value),
    gallons: parseNumber(form.elements.gallons.value),
    pricePerGallon: parseNumber(form.elements.pricePerGallon.value),
    paymentMethod: form.elements.paymentMethod.value || "",
    sourceType: form.elements.sourceType.value || "Manual",
    ocrRawText: form.elements.ocrRawText?.value || "",
    photo: photoCache.expensePhoto?.dataUrl || existing.photo || "",
    notes: form.elements.notes.value || "",
    syncStatus: "pending",
    updatedAt: new Date().toISOString()
  };
}

function loadSampleWeek() {
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const plans = [
    [-6, 74, 112, 38, 14, 32.4],
    [-5, 41, 68, 19, 8, 0],
    [-4, 58, 91, 27, 11, 24.15],
    [-3, 83, 128, 44, 16, 39.8],
    [-2, 36, 52, 18, 7, 0],
    [-1, 65, 103, 31, 13, 28.2],
    [0, 49, 76, 25, 10, 0]
  ];
  plans.forEach(([offset, miles, pay, tips, orders, gas], index) => {
    const date = new Date(today);
    date.setDate(today.getDate() + offset);
    const start = new Date(date);
    start.setHours(17, 15, 0, 0);
    const end = new Date(start);
    end.setMinutes(end.getMinutes() + 255);
    const startOdometer = 42100 + index * 90;
    state.shifts.push({
      id: uid(),
      date: date.toISOString(),
      startTime: start.toISOString(),
      endTime: end.toISOString(),
      startOdometer,
      endOdometer: startOdometer + miles,
      totalPay: pay,
      tips,
      orderCount: orders,
      startOcr: "",
      endOcr: "",
      startPhoto: "",
      endPhoto: "",
      notes: "Sample shift",
      syncStatus: index % 3 === 0 ? "synced" : "pending",
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    });
    if (gas > 0) {
      state.expenses.push({
        id: uid(),
        date: date.toISOString(),
        vendor: "Fuel Stop",
        category: "Gas",
        amount: gas,
        tax: 0,
        gallons: gas / 3.68,
        pricePerGallon: 3.68,
        paymentMethod: "Card",
        sourceType: "Gas Pump Photo",
        ocrRawText: "Fuel Stop\nGallons " + fixed(gas / 3.68, 3) + "\nPrice 3.68\nTotal " + gas.toFixed(2),
        photo: "",
        notes: "Sample gas expense",
        syncStatus: "pending",
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      });
    }
  });
  saveState();
  showToast("Sample week loaded");
}

document.addEventListener("click", (event) => {
  if (event.target.matches("[data-modal-backdrop]")) {
    modal = null;
    render();
    return;
  }

  const button = event.target.closest("[data-action]");
  if (!button) return;
  const action = button.dataset.action;

  if (action === "tab") {
    activeTab = button.dataset.tab;
    modal = null;
    render();
  }
  if (action === "open-start") startShiftModal();
  if (action === "open-end") endShiftModal();
  if (action === "open-expense") expenseModal();
  if (action === "edit-shift") editShiftModal(button.dataset.id);
  if (action === "edit-expense") expenseModal(findExpense(button.dataset.id));
  if (action === "close-modal") {
    modal = null;
    render();
  }
  if (action === "apply-ocr") applyOcrToForm(button.dataset.role, button.dataset.textTarget);
  if (action === "set-period") {
    dashboardPeriod = button.dataset.period;
    render();
  }
  if (action === "delete-shift") {
    state.shifts = state.shifts.filter((shift) => shift.id !== button.dataset.id);
    saveState();
    render();
  }
  if (action === "delete-expense") {
    state.expenses = state.expenses.filter((expense) => expense.id !== button.dataset.id);
    saveState();
    render();
  }
  if (action === "load-sample") loadSampleWeek();
  if (action === "clear-data" && confirm("Clear all local shifts and expenses?")) {
    state.shifts = [];
    state.expenses = [];
    saveState();
    showToast("Local data cleared");
  }
});

document.addEventListener("change", async (event) => {
  const setting = event.target.closest("[data-setting]");
  if (setting) {
    const key = setting.dataset.setting;
    state.settings[key] = key === "googleSheetId" ? setting.value : parseNumber(setting.value);
    saveState();
    return;
  }

  const input = event.target.closest("[data-photo-key]");
  if (!input || !input.files?.[0]) return;
  const key = input.dataset.photoKey;
  const status = document.querySelector(`[data-photo-status="${key}"]`);
  const preview = document.querySelector(`[data-preview="${key}"]`);
  status.textContent = "Reading photo...";

  try {
    const result = await readPhoto(input.files[0]);
    photoCache[key] = result;
    if (preview) {
      preview.outerHTML = `<img class="photo-preview" data-preview="${key}" src="${result.dataUrl}" alt="Captured photo preview">`;
    }
    const textarea = document.querySelector(`[data-ocr-text="${key}"]`);
    if (textarea && result.text) textarea.value = result.text;
    status.textContent = result.status;
    if (result.text) applyOcrToForm(input.dataset.ocrRole, key);
  } catch {
    status.textContent = "Could not read this photo. Try another image or enter the values manually.";
  }
});

document.addEventListener("submit", (event) => {
  const form = event.target.closest("form[data-form]");
  if (!form) return;
  event.preventDefault();

  if (form.dataset.form === "start-shift") {
    if (activeShift()) {
      showToast("End the active shift first");
      return;
    }
    const payload = shiftPayloadFromForm(form, {
      id: uid(),
      endTime: null,
      endOdometer: null,
      totalPay: 0,
      tips: 0,
      orderCount: 0,
      endOcr: "",
      endPhoto: "",
      createdAt: new Date().toISOString()
    });
    const error = validateShift(payload);
    if (error) {
      showToast(error);
      return;
    }
    state.shifts.push(payload);
    modal = null;
    saveState();
    showToast("Shift started");
  }

  if (form.dataset.form === "end-shift") {
    const shift = activeShift();
    if (!shift) return;
    const payload = shiftPayloadFromForm(form, shift);
    const error = validateShift(payload);
    if (error) {
      showToast(error);
      return;
    }
    Object.assign(shift, payload);
    modal = null;
    saveState();
    showToast("Shift saved");
  }

  if (form.dataset.form === "edit-shift") {
    const shift = findShift(form.dataset.id);
    if (!shift) return;
    const payload = shiftPayloadFromForm(form, shift);
    const error = validateShift(payload);
    if (error) {
      showToast(error);
      return;
    }
    Object.assign(shift, payload);
    modal = null;
    saveState();
    showToast("Shift updated");
  }

  if (form.dataset.form === "expense" || form.dataset.form === "edit-expense") {
    const existing = form.dataset.form === "edit-expense" ? findExpense(form.dataset.id) : null;
    const payload = expensePayloadFromForm(form, existing || {
      id: uid(),
      createdAt: new Date().toISOString()
    });
    if (payload.amount < 0) {
      showToast("Expense cannot be negative");
      return;
    }
    if (existing) Object.assign(existing, payload);
    else state.expenses.push(payload);
    modal = null;
    saveState();
    showToast(existing ? "Expense updated" : "Expense saved");
  }
});

if ("serviceWorker" in navigator && location.protocol !== "file:") {
  navigator.serviceWorker.register("./service-worker.js").catch(() => {});
}

render();
setInterval(() => {
  if (!modal && activeTab === "today" && activeShift()) render();
}, 60000);
