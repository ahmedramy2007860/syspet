// SysPet face. Reads the /api/* routes and draws the pet.
const $ = (id) => document.getElementById(id);
const setText = (id, text) => { const el = $(id); if (el) el.textContent = text; };
const isNum = (v) => v !== null && v !== undefined && Number.isFinite(Number(v));
const fmt = (v, digits = 1, suffix = "") => (isNum(v) ? Number(v).toFixed(digits) + suffix : "—");
const setBar = (id, v) => {
  const el = $(id);
  if (el) el.style.width = Math.max(0, Math.min(100, Number(v) || 0)) + "%";
};
const escapeHtml = (s) =>
  String(s).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");

// ONE table holds every mood: face, Egyptian Arabic sentence, and the reason shown on the page.
// To add a mood, add one row here (and one line in style.css).
const MOODS = {
  happy:    { face: "(^_^)",  sentence: "كله تمام يا معلم!",        why: "Everything is below its warning level." },
  tired:    { face: "(-_-)z", sentence: "المعالج جاب آخره!",         why: "CPU usage or load average is above its threshold." },
  hungry:   { face: "(o_o)~", sentence: "الهارد قرب يتملي!",         why: "Free disk space is below the minimum." },
  feverish: { face: "(>_<)",  sentence: "أنا مولع يا جدعان!",        why: "Temperature (or the zombie-process count in a VM) is too high." },
  scared:   { face: "(O_O)!", sentence: "فيه حاجة مش مظبوطة!",       why: "The Guard Dog detected a security event." },
  worried:  { face: "(._.)?", sentence: "حاسس إن فيه مصيبة جاية!",   why: "The Brain predicts trouble within 30 minutes." },
  sleeping: { face: "(u_u)",  sentence: "سيبوني أنام شوية!",         why: "The machine has been idle for several minutes." },
};

async function get(path) {
  try {
    const res = await fetch(path, { cache: "no-store" });
    if (!res.ok) return null;
    return await res.json();
  } catch {
    return null;
  }
}

function renderList(id, items, empty) {
  const el = $(id);
  if (!el) return;
  const rows = items && items.length ? items : [empty];
  el.innerHTML = rows.map((x) => `<li>${escapeHtml(x)}</li>`).join("");
}

function showOffline(message) {
  document.body.dataset.mood = "offline";
  setText("face", "(x_x)");
  setText("mood", "OFFLINE");
  setText("sentence", "");
  setText("status-title", "No live data");
  setText("status-detail", message);
}

function showLatest(d) {
  const mood = MOODS[d.mood] ? d.mood : "happy";
  const m = MOODS[mood];
  document.body.dataset.mood = mood;               // style.css colours the face by this value
  setText("face", m.face);
  setText("mood", mood.toUpperCase());
  setText("sentence", m.sentence);

  const where = d.environment && d.environment !== "none"
    ? `Ubuntu VM (${d.environment})` : "this computer";
  setText("updated", `Updated ${new Date(d.timestamp * 1000).toLocaleTimeString()} · measuring ${where}`);

  if (d.stale) {
    setText("status-title", "Collector stopped");
    setText("status-detail", `Last measurement was ${Math.round(d.age_seconds)} seconds ago.`);
  } else {
    setText("status-title", mood === "happy" ? "All systems looking good" : `Pet is ${mood}`);
    setText("status-detail",
      `${m.why} CPU ${fmt(d.cpu_percent, 1, "%")} · Memory ${fmt(d.memory_percent, 1, "%")} · Disk ${fmt(d.disk_used_percent, 1, "%")}`);
  }

  setText("cpu", fmt(d.cpu_percent, 1, "%"));
  setText("memory", fmt(d.memory_percent, 1, "%"));
  setText("disk", fmt(d.disk_used_percent, 1, "%"));
  setBar("cpu-bar", d.cpu_percent);
  setBar("memory-bar", d.memory_percent);
  setBar("disk-bar", d.disk_used_percent);
  setText("load", fmt(d.load1, 2));
  setText("rx", isNum(d.net_rx_bps) ? Math.round(d.net_rx_bps).toLocaleString() : "—");
  setText("tx", isNum(d.net_tx_bps) ? Math.round(d.net_tx_bps).toLocaleString() : "—");
  setText("free", isNum(d.disk_free_gb) ? `${d.disk_free_gb} GB` : "—");
  setText("extra", isNum(d.extra_metric) ? d.extra_metric : "—");
  setText("extra-label", "Zombie processes");
  setText("temp", isNum(d.temp_c) ? fmt(d.temp_c, 1, " °C") : "No sensor (VM)");
}

async function refresh() {
  const d = await get("/api/latest");
  if (!d) showOffline("Cannot reach the SysPet server.");
  else if (d.error) showOffline(d.message);
  else showLatest(d);

  const p = await get("/api/prediction");
  if (p) {
    const titles = {
      worried: "Possible trouble within 30 minutes",
      stable: "Stable: no trouble expected",
      insufficient_data: "Not enough history yet",
      no_data: "The brain has not run yet",
    };
    setText("prediction", titles[p.status] || "No prediction");
    setText("reason", p.reason || "No reason available.");
  }

  renderList("alerts", await get("/api/alerts"), "No alerts recorded.");
  renderList("security", await get("/api/security"), "No security events recorded.");

  const h = await get("/api/history");
  const hist = $("history");
  if (hist && h && h.length) {
    hist.innerHTML = h.slice(-8).reverse().map((x) =>
      `<div class="sample">` +
      `<span>${new Date(Number(x.timestamp) * 1000).toLocaleTimeString()}</span>` +
      `<span>CPU ${fmt(x.cpu_percent, 1, "%")}</span>` +
      `<span>MEM ${fmt(x.memory_percent, 1, "%")}</span>` +
      `</div>`).join("");
  }
}

const btn = $("refresh");
if (btn) btn.addEventListener("click", refresh);
refresh();
setInterval(refresh, 3000);