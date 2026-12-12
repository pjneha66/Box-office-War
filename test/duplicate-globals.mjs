/* Duplicate global function guard (root app).
   Every module is a plain <script>, so they all share one global scope. Two
   modules defining the same top-level function name means the later script
   silently wins and the earlier implementation is dead code with no error
   anywhere.

   This test parses every module index.html references and reports any
   top-level function name defined more than once. */
import { readFileSync } from "fs";
import path from "path";
import { fileURLToPath } from "url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(here, "..");

let failures = 0, checks = 0;
function check(name, ok, extra) {
  checks++;
  console.log((ok ? "PASS" : "FAIL") + "  " + name + (extra != null ? "  ·  " + extra : ""));
  if (!ok) failures++;
}

const html = readFileSync(path.join(root, "index.html"), "utf8");
const order = [...html.matchAll(/<script[^>]+src="([^"?]+)/g)].map((m) => m[1]);

check("index.html references modules", order.length > 30, order.length + " modules");

/* name -> [ {file, line} ] */
const owners = new Map();
for (const file of order) {
  const src = readFileSync(path.join(root, file), "utf8");
  const lines = src.split("\n");
  lines.forEach((line, i) => {
    /* top-level function declarations only (column 0) */
    const m = /^function\s+([A-Za-z_$][\w$]*)\s*\(/.exec(line);
    if (!m) return;
    const name = m[1];
    if (!owners.has(name)) owners.set(name, []);
    owners.get(name).push({ file, line: i + 1 });
  });
}

const dupes = [...owners.entries()].filter(([, v]) => v.length > 1);

check(
  "no function name is defined by two modules",
  dupes.length === 0,
  dupes.length
    ? dupes.map(([n, v]) => n + " (" + v.map((x) => x.file + ":" + x.line).join(" vs ") + ")").join(" | ")
    : owners.size + " functions, all unique"
);

console.log("\n" + (failures ? failures + " FAILED" : "ALL " + checks + " CHECKS PASSED"));
process.exit(failures ? 1 : 0);
