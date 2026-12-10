/* Mobile audit at the three target widths (360x800, 390x844, 412x915).
   Real Chromium via puppeteer-core. Captures start screen + Home/Create/Market/
   More, asserts no page errors and no horizontal page overflow, then sweeps every
   main tab and visible subtab at 360px. Screenshots land in
   assets/screenshots/v48.0/. Usage: node test/mobile-audit.cjs */
const fs = require("fs");
const http = require("http");
const path = require("path");
const assert = require("node:assert/strict");
const puppeteer = require("puppeteer-core");
const chromium = require("@sparticuz/chromium").default;

const ROOT = path.resolve(__dirname, "..");
const PORT = Number(process.env.GAME_PORT || 18081);
const SHOTS = path.join(ROOT, "assets", "screenshots", "v48.0");
const MIME = {
  ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript",
  ".css": "text/css", ".json": "application/json", ".png": "image/png",
  ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".svg": "image/svg+xml",
  ".webp": "image/webp", ".woff2": "font/woff2", ".wav": "audio/wav", ".mp3": "audio/mpeg"
};

const server = http.createServer((req, res) => {
  let p = decodeURI(req.url.split("?")[0]);
  if (p === "/" || p === "") p = "/index.html";
  const file = path.join(ROOT, p);
  if (!file.startsWith(ROOT) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    res.writeHead(404); res.end("not found"); return;
  }
  res.writeHead(200, { "Content-Type": MIME[path.extname(file).toLowerCase()] || "application/octet-stream" });
  fs.createReadStream(file).pipe(res);
});

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function layout(page) {
  return page.evaluate(() => {
    const vw = window.innerWidth;
    const de = document.documentElement;
    const visible = (el) => {
      const s = getComputedStyle(el), r = el.getBoundingClientRect();
      return s.display !== "none" && s.visibility !== "hidden" && r.width > 0 && r.height > 0;
    };
    const skip = (el) => el.closest("#studioLotCanvas, .lot-scroll, .subtabs, [data-hscroll], .boot-loader, .modal-veil[hidden]");
    const wide = [...document.querySelectorAll("#app *, #startScreen *")]
      .filter((el) => visible(el) && !skip(el))
      .filter((el) => {
        const r = el.getBoundingClientRect();
        return r.right > vw + 1 || r.left < -1;
      })
      .slice(0, 6)
      .map((el) => ({
        tag: el.tagName.toLowerCase(),
        cls: String(el.className || "").slice(0, 60),
        right: Math.round(el.getBoundingClientRect().right),
        text: (el.textContent || "").trim().slice(0, 32)
      }));
    const smallText = [...document.querySelectorAll("#app p, #app li")].filter(visible)
      .filter((el) => parseFloat(getComputedStyle(el).fontSize) < 16).length;
    const smallTargets = [...document.querySelectorAll("#app button, #startScreen button")].filter(visible)
      .filter((el) => {
        const r = el.getBoundingClientRect();
        return r.height < 44 || r.width < 44;
      });
    const smallDetail = smallTargets.slice(0, 12).map((el) => {
      const r = el.getBoundingClientRect();
      return {
        cls: String(el.className || "").slice(0, 50),
        w: Math.round(r.width), h: Math.round(r.height),
        text: (el.textContent || "").trim().slice(0, 24)
      };
    });
    return { vw, scrollW: de.scrollWidth, bodyScrollW: document.body.scrollWidth, wide, smallText, smallTargets: smallTargets.length, smallDetail };
  });
}

async function shot(page, name) {
  await page.screenshot({ path: path.join(SHOTS, name + ".png") });
  console.log("SHOT  " + name + ".png");
}

(async () => {
  fs.mkdirSync(SHOTS, { recursive: true });
  await new Promise((r) => server.listen(PORT, "127.0.0.1", r));
  const base = "http://127.0.0.1:" + PORT;
  const browser = await puppeteer.launch({
    executablePath: process.env.CHROME_PATH || await chromium.executablePath(),
    args: ["--no-sandbox", "--disable-dev-shm-usage"],
    headless: true
  });
  const report = [];
  try {
    for (const [width, height] of [[360, 800], [390, 844], [412, 915]]) {
      const context = await browser.createBrowserContext();
      const page = await context.newPage();
      const errors = [];
      page.on("pageerror", (e) => errors.push(e.message));
      page.on("console", (m) => { if (m.type() === "error") errors.push("console: " + m.text()); });
      await page.setViewport({ width, height, isMobile: true, hasTouch: true });
      await page.goto(base, { waitUntil: "networkidle0" });
      await page.waitForSelector("#archList .arch", { timeout: 15000 });
      await sleep(300);

      let lay = await layout(page);
      assert.ok(lay.scrollW <= lay.vw + 1, `start screen horizontal overflow at ${width}px: ${lay.scrollW} > ${lay.vw}`);
      await page.$eval("#studioName", (e) => { e.scrollIntoView({ block: "center" }); e.select(); });
      await page.type("#studioName", "Night Build " + width);
      await page.click("#btnStart");
      await page.waitForSelector("#fabWeek", { visible: true, timeout: 15000 });
      await sleep(600);

      const tabs = [
        ["dashboard", "home"],
        ["develop", "create"],
        ["boxoffice", "market"],
        ["more", "more"]
      ];
      for (const [tab, label] of tabs) {
        await page.click(`#bottomNav [data-tab="${tab}"]`);
        await sleep(500);
        lay = await layout(page);
        const tag = width + "-" + label;
        await shot(page, tag);
        assert.ok(lay.scrollW <= lay.vw + 1, `${tag}: horizontal overflow ${lay.scrollW} > ${lay.vw}; wide: ${JSON.stringify(lay.wide)}`);
        assert.deepEqual(errors, [], `${tag}: page errors`);
        report.push({ size: width + "x" + height, tab: label, scrollW: lay.scrollW, wide: lay.wide.length, smallTargets: lay.smallTargets, smallDetail: lay.smallDetail });
        console.log(`PASS  ${tag} no horizontal overflow (${lay.scrollW}/${lay.vw}), ${lay.wide.length} wide elements`);
        if (tab === "more") await page.keyboard.press("Escape");
      }

      if (width === 360) {
        const mainTabs = await page.$$eval("#pageNav .tab, #bottomNav .btab", (els) =>
          [...new Set(els.map((e) => e.getAttribute("data-tab")))].filter(Boolean));
        for (const tab of mainTabs) {
          await page.click(`#pageNav [data-tab="${tab}"], #bottomNav [data-tab="${tab}"]`).catch(() => {});
          await sleep(250);
          const subtabs = await page.$$eval("#view .subtabs button, #view .subtab, #view .v2-subtab", (els) =>
            els.filter((e) => e.offsetParent !== null).map((_, i) => i).slice(0, 40));
          for (const i of subtabs) {
            await page.evaluate((idx) => {
              const btns = [...document.querySelectorAll("#view .subtabs button, #view .subtab, #view .v2-subtab")]
                .filter((e) => e.offsetParent !== null);
              if (btns[idx]) btns[idx].click();
            }, i);
            await sleep(90);
          }
          const errCount = errors.length;
          assert.equal(errCount, 0, `tab ${tab}: page errors ${JSON.stringify(errors.slice(0, 3))}`);
        }
        console.log("PASS  360px tab + subtab sweep, no page errors (" + mainTabs.length + " tabs)");
      }

      assert.deepEqual(errors, [], `${width}px page errors`);
      report.push({ size: width + "x" + height, pageErrors: 0 });
      await context.close();
    }
  } finally {
    await browser.close();
    server.close();
  }
  fs.writeFileSync(path.join(ROOT, "docs", "mobile-audit-v48.json"), JSON.stringify(report, null, 2));
  console.log("\nALL MOBILE AUDIT CHECKS PASSED");
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
  server.close();
});
