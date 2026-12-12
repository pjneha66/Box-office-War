/* No phantom hooks (root app, static scan).
   engine.js calls many optional functions behind `typeof x === "function"`,
   which means a name that NO module defines is silently a no-op forever. That
   is how the dead Collection lever buttons once shipped: the guard made the
   missing hook invisible, the button looked fine, and nothing failed.

   This test collects every guarded hook name engine.js references and asserts
   at least one root module defines it — no VM boot needed, so the browser-only
   canvas and cast modules are scanned exactly like the rest. */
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
const modules = [...html.matchAll(/<script[^>]+src="([^"?]+)/g)].map((m) => m[1]);

const engineSrc = readFileSync(path.join(root, "engine.js"), "utf8");
const guarded = new Set();
for (const m of engineSrc.matchAll(/typeof\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*===\s*"function"/g)) {
  guarded.add(m[1]);
}
check("engine references a healthy number of guarded hooks", guarded.size > 50, guarded.size + " hooks");

/* definition patterns that expose a global function:
   - `function name(` (any indent)
   - `var/let/const name = function` or `= (…) =>` at statement level
   - `window.name = function` */
const definesFor = (name, src) => {
  const esc = name.replace(/\$/g, "\\$");
  if (new RegExp("^\\s*(async\\s+)?function\\s+" + esc + "\\s*\\(", "m").test(src)) return true;
  if (new RegExp("^\\s*(var|let|const)\\s+" + esc + "\\s*=\\s*(async\\s+)?function", "m").test(src)) return true;
  if (new RegExp("^\\s*window\\s*\\.\\s*" + esc + "\\s*=\\s*(async\\s*)?(function|\\()", "m").test(src)) return true;
  return false;
};

const sources = modules.map((f) => readFileSync(path.join(root, f), "utf8"));

const phantom = [];
for (const h of guarded) {
  if (!sources.some((src) => definesFor(h, src))) phantom.push(h);
}
check("every typeof-guarded hook in engine.js is defined by a module",
  phantom.length === 0,
  phantom.length ? "PHANTOM (guard hides this forever): " + phantom.join(", ") : guarded.size + " hooks all real");

console.log("");
console.log(failures === 0
  ? "ALL " + checks + " CHECKS PASSED · " + guarded.size + " guarded hooks verified"
  : failures + " of " + checks + " CHECKS FAILED");
process.exit(failures === 0 ? 0 : 1);
