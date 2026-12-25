// The kstack dashboard. Run it from the project folder: node server.mjs
// It only reads files, uses no Claude tokens, and answers only this computer.
// It writes two files, both in .kstack: feedback.md when you save what you found,
// and mode.json when you change how often you check. The manager applies them.
import http from "node:http";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = process.cwd();
const state = path.join(root, ".kstack");
const page = path.join(path.dirname(fileURLToPath(import.meta.url)), "index.html");
const logsRoot = path.join(process.env.CLAUDE_CONFIG_DIR || path.join(os.homedir(), ".claude"), "projects");
const MARK = "<!-- from the dashboard -->";
const MODES = ["every-pr", "checkpoints", "hands-off"];

const read = (...p) => {
  try { return fs.readFileSync(path.join(root, ...p), "utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n"); } catch { return ""; }
};
const readJson = (...p) => { try { return JSON.parse(read(...p)); } catch { return null; } };
const plain = (s) => s.replace(/\*\*|`/g, "").replace(/\[([^\]]+)\]\([^)]*\)/g, "$1").trim();
const alive = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === "EPERM"; } };

function boxes(text) {
  return [...text.matchAll(/^\s*- \[([ xX>])\]\s+(.+)$/gm)].map((m) => ({
    state: m[1] === ">" ? "now" : m[1] === " " ? "todo" : "done",
    text: plain(m[2]),
  }));
}

function readPlan() {
  const text = read("docs", "PLAN.md");
  const heads = [...text.matchAll(/^##+ (PR\d+)\b[:.\s-]*(.*)$/gm)];
  return heads.map((h, i) => {
    const rest = text.slice(h.index + h[0].length, heads[i + 1]?.index);
    const body = rest.split(/^## /m)[0];
    const field = (name) => {
      const m = body.match(new RegExp(`^(?:- )?\\**${name}:?\\**:?[ \\t]*(.+)$`, "mi"));
      return m ? plain(m[1]) : "";
    };
    const builds = body.match(/^\**Builds:?\**:?[ \t]*\n((?:\s*- .+\n?)+)/m);
    return {
      id: h[1],
      title: plain(h[2]) || h[1],
      batch: field("Batch"),
      level: field("Check level"),
      depends: field("Depends on"),
      goal: field("Goal") || field("You see"),
      builds: builds ? builds[1].split("\n").filter((l) => /^\s*- /.test(l)).map((l) => plain(l.replace(/^\s*- (\[.\] )?/, ""))) : [],
      boxes: boxes(body),
    };
  });
}

const section = (text, name) => (text.split(new RegExp(`^## ${name}[^\\n]*$`, "m"))[1] || "").split(/^## /m)[0];
const rows = (text) => text.split("\n").filter((l) => /^\|/.test(l) && !/^\|[\s|:-]+$/.test(l))
  .map((l) => l.replace(/\\\|/g, "\u0001").split("|").slice(1, -1).map((c) => plain(c.replace(/\u0001/g, "|"))));

function readManager() {
  const text = read("docs", "MANAGER.md");
  const schedule = {};
  let batch = 1;
  for (const [id = "", , estimate = "", actual = "", verdict = ""] of rows(section(text, "Schedule"))) {
    if (/total/i.test(id)) batch++;
    else if (/^PR\d+$/.test(id)) schedule[id] = { estimate, actual, verdict, batch };
  }
  const issues = rows(section(text, "Issue list")).slice(1).filter((r) => r[1])
    .map(([pr, issue, severity]) => ({ pr, issue, severity }));
  const how = section(text, "Mode");
  const mode = how.match(/^Mode:\W*([a-z-]+)/m)?.[1];
  const checkpoints = rows(how).filter((r) => /^PR\d+$/.test(r[0])).map(([pr, why = "", result = ""]) => ({ pr, why, result }));
  return { schedule, issues, mode: MODES.includes(mode) ? mode : null, checkpoints };
}

function readLog() {
  const lines = [...read(".kstack", "loop.log").matchAll(/^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d)  (.*)$/gm)]
    .map((m) => ({ at: +new Date(`${m[1]}T${m[2]}`), text: m[3] }));
  const minutes = {};
  lines.forEach((l, i) => {
    const m = l.text.match(/^(?:Step \d+|Resume\w*) - (?:lead|fix) (PR\d+)/);
    if (m && lines[i + 1]) minutes[m[1]] = (minutes[m[1]] || 0) + (lines[i + 1].at - l.at) / 60000;
  });
  return { minutes, lines: lines.slice(-12) };
}

// Follows one session's log, and the logs of its subagents, reading only what is new.
const follow = { id: null, dir: null, files: new Map(), pending: new Map(), recent: [], last: 0 };
function describe(name, input = {}) {
  const file = path.basename(input.file_path || input.notebook_path || "");
  if (input.description) return input.description;
  if (name === "Read") return `Reading ${file}`;
  if (name === "Edit" || name === "Write" || name === "NotebookEdit") return `Writing ${file}`;
  if (name === "Grep" || name === "Glob") return `Searching for ${input.pattern}`;
  if (name === "Skill") return `Loading the ${input.skill} skill`;
  if (input.command) return input.command.split("\n")[0].slice(0, 90);
  return name;
}
function take(line, who) {
  let o;
  try { o = JSON.parse(line); } catch { return; }
  const at = +new Date(o.timestamp);
  if (!at) return;
  follow.last = Math.max(follow.last, at);
  if (!Array.isArray(o.message?.content)) return;
  for (const b of o.message.content) {
    if (b.type === "tool_use" && b.name !== "SubagentHandback") {
      follow.pending.set(b.id, { text: describe(b.name, b.input), at, who, agent: b.name === "Agent" });
    } else if (b.type === "tool_result" && follow.pending.has(b.tool_use_id)) {
      const p = follow.pending.get(b.tool_use_id);
      follow.pending.delete(b.tool_use_id);
      follow.recent.push({ ...p, end: at, failed: !!b.is_error });
    } else if (b.type === "text" && o.type === "assistant" && b.text.trim()) {
      follow.recent.push({ text: plain(b.text.trim().split("\n")[0]).slice(0, 240), at, end: at, who, note: true });
    }
  }
}
function readLive(id) {
  if (!id) return null;
  if (follow.id !== id) Object.assign(follow, { id, dir: null, files: new Map(), pending: new Map(), recent: [], last: 0 });
  if (!follow.dir) {
    try {
      follow.dir = fs.readdirSync(logsRoot).map((d) => path.join(logsRoot, d)).find((d) => fs.existsSync(path.join(d, `${id}.jsonl`)));
    } catch { /* no logs yet */ }
    if (!follow.dir) return null;
  }
  const files = [[path.join(follow.dir, `${id}.jsonl`), ""]];
  const sub = path.join(follow.dir, id, "subagents");
  try {
    for (const f of fs.readdirSync(sub)) if (f.endsWith(".jsonl")) files.push([path.join(sub, f), "helper"]);
  } catch { /* no subagents */ }
  for (const [file, who] of files) {
    try {
      const seen = follow.files.get(file) || { pos: 0, rest: Buffer.alloc(0) };
      const size = fs.statSync(file).size;
      if (size > seen.pos) {
        const buf = Buffer.alloc(size - seen.pos);
        const fd = fs.openSync(file, "r");
        const n = fs.readSync(fd, buf, 0, buf.length, seen.pos);
        fs.closeSync(fd);
        seen.pos += n;
        const all = Buffer.concat([seen.rest, buf.subarray(0, n)]);
        const cut = all.lastIndexOf(10) + 1;
        seen.rest = all.subarray(cut);
        for (const line of all.subarray(0, cut).toString("utf8").split("\n")) if (line) take(line, who);
      }
      follow.files.set(file, seen);
    } catch { /* the file is being written; the next read gets it */ }
  }
  follow.recent.sort((a, b) => a.end - b.end);
  follow.recent = follow.recent.slice(-40);
  const now = [...follow.pending.values()].sort((a, b) => b.at - a.at);
  // While a helper works, show what it does rather than "started a helper".
  return { now: now.filter((p) => !p.agent)[0] || now[0] || null, recent: follow.recent.slice(-25).reverse(), last: follow.last };
}

// A change the manager has not applied yet.
function askedMode() {
  const o = readJson(".kstack", "mode.json") || {};
  return { mode: MODES.includes(o.mode) ? o.mode : undefined, after: Array.isArray(o.after) ? o.after.filter((x) => /^PR\d+$/.test(x)) : undefined };
}

// Who tries the app after this PR: "you", "agent", or nobody.
function checkAfter(id, last, mode, checkpoints, after) {
  const row = checkpoints.find((c) => c.pr === id);
  const open = after ? after.includes(id) : !!row;
  const by = row?.result ? (/^tested/i.test(row.result) ? "agent" : "you")
    : id === last || mode === "every-pr" ? "you" : open ? (mode === "hands-off" ? "agent" : "you") : "";
  return { by, why: row?.why || "", result: row?.result || "", last: id === last };
}

const share = (list) => list.reduce((n, s) => n + (s.state === "done" ? 1 : s.state === "now" ? 0.5 : 0), 0) / (list.length || 1);

function snapshot() {
  const session = readJson(".kstack", "session.json");
  const running = !!session && session.state === "running" && alive(session.pid);
  const next = readJson(".kstack", "next.json");
  const { schedule, issues, mode: savedMode, checkpoints } = readManager();
  const asked = askedMode(), mode = asked.mode || savedMode;
  const log = readLog();
  const plan = readPlan(), last = plan.at(-1)?.id;
  const prs = plan.map((p) => {
    const s = schedule[p.id] || {};
    const steps = boxes(read(".kstack", "steps", `${p.id}.md`));
    const report = read("docs", "reports", `${p.id}.md`);
    const merged = /\bVERIFIED\b/.test(s.verdict || "") && !/NOT VERIFIED/.test(s.verdict);
    const active = running && session.pr === p.id;
    const status = active ? (session.kind === "fix" ? "fixing" : session.kind === "check" ? "checking" : "building")
      : merged ? "merged"
      : steps.length || report || log.minutes[p.id] ? (running && session.kind === "manager" ? "checking" : "paused")
      : "waiting";
    const progress = merged && (!active || session.kind === "check") ? 1 : Math.min(0.95, steps.length ? share(steps) : active ? share(p.boxes) : 0);
    return { ...p, steps, status, progress, merged, check: checkAfter(p.id, last, mode, checkpoints, asked.after), report: report.slice(0, 20000), estimate: s.estimate || "", actual: s.actual || "",
      verdict: s.verdict || "", minutes: Math.round(log.minutes[p.id] || 0), batch: p.batch || `Batch ${s.batch || 1}` };
  });
  const batches = [];
  for (const p of prs) {
    let b = batches.find((x) => x.name === p.batch);
    if (!b) batches.push((b = { name: p.batch, prs: [] }));
    b.prs.push(p.id);
  }
  const current = prs.find((p) => ["building", "fixing", "checking"].includes(p.status))
    || prs.find((p) => p.status === "paused") || prs.find((p) => p.status !== "merged") || prs.at(-1);
  const stopped = !running && next?.status === "stop" ? next : null;
  return {
    project: read("docs", "PROJECT.md").match(/^# (.+)$/m)?.[1] || path.basename(root),
    now: Date.now(), running, session: running ? session : null, current: current?.id || null, stopped,
    mode, modeWaiting: !!(asked.mode || asked.after), prs, batches, issues, log: log.lines, hasPlan: prs.length > 0,
    live: running ? readLive(session.id) : null,
    feedback: read(".kstack", "feedback.md").replace(MARK, "").trim(),
  };
}

function saveFeedback(text) {
  const file = path.join(state, "feedback.md");
  const old = read(".kstack", "feedback.md");
  // Notes the chat saved stay. Notes saved here before are replaced.
  const kept = old.split(MARK)[0].trim();
  fs.mkdirSync(state, { recursive: true });
  fs.writeFileSync(file, `${kept ? kept + "\n\n" : ""}${MARK}\n${text.trim()}\n`);
}

function saveMode({ mode, after }) {
  if (mode !== undefined && !MODES.includes(mode)) return false;
  if (after !== undefined && !(Array.isArray(after) && after.every((x) => typeof x === "string" && /^PR\d+$/.test(x)))) return false;
  if (mode === undefined && after === undefined) return false;
  const old = askedMode();
  fs.mkdirSync(state, { recursive: true });
  fs.writeFileSync(path.join(state, "mode.json"), JSON.stringify({ mode: mode ?? old.mode, after: after ?? old.after }) + "\n");
  return true;
}

let port = 4700 + [...root.toLowerCase()].reduce((n, c) => (n * 31 + c.charCodeAt(0)) % 1000, 7);
let lastAsked = Date.now();

const server = http.createServer((req, res) => {
  const send = (code, type, body) => {
    res.writeHead(code, { "content-type": type, "cache-control": "no-store", "x-content-type-options": "nosniff" });
    res.end(body);
  };
  // Refuse other sites: a wrong Host is DNS rebinding, a wrong Origin is another page posting here.
  const hosts = [`localhost:${port}`, `127.0.0.1:${port}`];
  if (!hosts.includes(req.headers.host)) return send(403, "text/plain", "Forbidden");
  if (req.headers.origin && !hosts.some((h) => req.headers.origin === `http://${h}`)) return send(403, "text/plain", "Forbidden");
  lastAsked = Date.now();
  try {
    if (req.method === "GET" && req.url === "/") return send(200, "text/html; charset=utf-8", fs.readFileSync(page));
    if (req.method === "GET" && req.url === "/state") return send(200, "application/json", JSON.stringify(snapshot()));
    if (req.method === "GET" && req.url === "/who") return send(200, "text/plain", encodeURIComponent(root));
    if (req.method === "POST" && ["/feedback", "/mode"].includes(req.url) && req.headers["content-type"] === "application/json") {
      let body = "";
      req.setEncoding("utf8");
      req.on("data", (d) => { body += d; if (body.length > 100000) req.destroy(); });
      req.on("end", () => {
        try {
          const sent = JSON.parse(body);
          if (req.url === "/mode") return saveMode(sent || {}) ? send(200, "application/json", "{}") : send(400, "text/plain", "Not a mode");
          const { text } = sent;
          if (typeof text !== "string" || !text.trim()) return send(400, "text/plain", "Nothing to save");
          saveFeedback(text);
          send(200, "application/json", "{}");
        } catch (e) { send(500, "text/plain", String(e.message)); }
      });
      return;
    }
    send(404, "text/plain", "Not found");
  } catch (e) { send(500, "text/plain", String(e.message)); }
});

let tries = 0;
server.on("error", async (e) => {
  if (e.code !== "EADDRINUSE" || ++tries > 20) throw e;
  const who = await fetch(`http://localhost:${port}/who`, { signal: AbortSignal.timeout(1000) }).then((r) => r.text()).catch(() => "");
  if (who === encodeURIComponent(root)) { console.log(`Dashboard already open: http://localhost:${port}`); process.exit(0); }
  port++;
  server.listen(port, "127.0.0.1");
});
server.on("listening", () => console.log(`Dashboard: http://localhost:${port}`));
server.listen(port, "127.0.0.1");

// Close by itself once nobody looks at it and no loop runs.
setInterval(() => {
  if (Date.now() - lastAsked < 2 * 3600e3) return;
  const s = readJson(".kstack", "session.json");
  if (!(s?.state === "running" && alive(s.pid))) process.exit(0);
}, 60e3);
