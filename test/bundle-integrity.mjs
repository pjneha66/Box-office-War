/* Bundle integrity for the shipped root app (the only app now — the legacy
   game/ tree is deleted).
   1. every script/stylesheet index.html references exists on disk
   2. every referenced file ships in the APK: listed in apk/build-www.js FILES,
      or inside a directory the build copies wholesale (system/, pkg/, assets/)
   3. the service worker's precache list only names real files
   4. the SW precaches every page script, so an offline reload cannot boot the
      game with missing globals.
   Usage: node test/bundle-integrity.mjs */
import { readFileSync, existsSync } from "fs";
import path from "path";
import { fileURLToPath } from "url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(here, "..");

const html = readFileSync(path.join(root, "index.html"), "utf8");
const buildSrc = readFileSync(path.join(root, "apk", "build-www.js"), "utf8");
const swSrc = readFileSync(path.join(root, "sw.js"), "utf8");

let failures = 0;
const check = (name, ok, extra) => {
  console.log(`${ok ? "ok  " : "FAIL"} — ${name}${extra ? " · " + extra : ""}`);
  if (!ok) failures++;
};

/* strip the ?v= cache-buster, keep the path */
const scripts = [...html.matchAll(/<script[^>]+src="([^"?]+)/g)].map((m) => m[1]);
const styles = [...html.matchAll(/<link[^>]+href="([^"?]+\.css)[^"]*"[^>]*/g)].map((m) => m[1]);
/* also catch rel="stylesheet" written before href */
for (const m of html.matchAll(/<link[^>]+rel="stylesheet"[^>]*href="([^"?]+)/g)) {
  if (!styles.includes(m[1])) styles.push(m[1]);
}

check("index.html references scripts", scripts.length > 30, scripts.length + " scripts");
check("index.html references stylesheets", styles.length >= 1, styles.length + " stylesheets");

/* 1. every referenced file exists on disk */
const missingFiles = [];
for (const f of [...scripts, ...styles]) {
  if (!existsSync(path.join(root, f))) missingFiles.push(f);
}
check("every referenced file exists at the root", missingFiles.length === 0, missingFiles.join(", ") || "all present");

/* 2. every referenced file ships in the APK bundle: named in FILES, or under a
      directory the build copies recursively */
const filesListed = (f) => buildSrc.indexOf(`"${f}"`) >= 0;
const dirCopied = (f) => /^(system|pkg|assets)\//.test(f);
const notShipped = [...scripts, ...styles].filter((f) => !filesListed(f) && !dirCopied(f));
check("every referenced file ships in the APK bundle",
  notShipped.length === 0,
  notShipped.length ? "NOT SHIPPED: " + notShipped.join(", ") : "all bundled");

/* 3. the service worker precache list names real files */
const assetsBlock = swSrc.match(/const ASSETS = \[([\s\S]*?)\];/);
const swAssets = assetsBlock ? [...assetsBlock[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]) : [];
check("service worker precache list parsed", swAssets.length > 10, swAssets.length + " assets");
const swGhosts = swAssets.filter((a) => a !== "./" && !existsSync(path.join(root, a)));
check("every service-worker asset exists (offline install cannot 404)",
  swGhosts.length === 0, swGhosts.join(", ") || "all real");

/* 4. the SW must precache every module the page loads, or an offline reload
      comes up with undefined globals and a half-broken game */
const notPrecached = scripts.filter((f) => !swAssets.includes(f));
check("every page script is precached by the service worker",
  notPrecached.length === 0,
  notPrecached.length ? "NOT PRECACHED: " + notPrecached.join(", ") : "all precached");

console.log("\n" + (failures ? `FAILED ${failures}/6` : "ALL BUNDLE INTEGRITY CHECKS PASSED"));
process.exit(failures ? 1 : 0);
