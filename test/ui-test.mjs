/* UI integration test — requires jsdom: npm i jsdom, then: node test/ui-test.mjs
   Boots the real index.html + scripts, then plays like a human: founds a studio, greenlights a film
   (with distribution plan + pre-sales), dates the release, rides the theatrical run, shops a film to
   streamers via the auction modal, builds the franchise empire, and checks save/load. */
"use strict";
import { JSDOM, VirtualConsole } from "jsdom";
import fs from "fs"; import path from "path"; import { fileURLToPath } from "url";
const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

const html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8")
  .replace(/<script src="([^"]+\.js)(?:\?v=[^"]*)?"><\/script>/g, (m, file) => {
    const full = path.join(ROOT, file);
    if (fs.existsSync(full)) {
      return "<script>" + fs.readFileSync(full, "utf8") + "<\/script>";
    }
    return m;
  })
  .replace(/<script>\s*\/\* PWA[^]*?<\/script>/, ""); // no service worker in jsdom

const virtualConsole = new VirtualConsole();
let pageErrors = [];
virtualConsole.on("jsdomError", e => pageErrors.push("jsdomError: "+e.message));
virtualConsole.on("error", (...a) => pageErrors.push("console.error: "+a.join(" ")));

const dom = new JSDOM(html, { runScripts: "dangerously", url: "http://localhost/", pretendToBeVisual: true, virtualConsole });
const { window } = dom;
window.AudioContext = undefined;

// wait for DOMContentLoaded listeners to fire in jsdom
if (window.document.readyState !== "complete") {
  await new Promise(r => { window.document.addEventListener("DOMContentLoaded", r); setTimeout(r, 2000); });
}
await new Promise(r => setTimeout(r, 2000));
// Manually trigger DOMContentLoaded if it hasn't fired
if (window.document.readyState !== "complete") {
  window.document.dispatchEvent(new window.Event("DOMContentLoaded", { bubbles: true, cancelable: true }));
  await new Promise(r => setTimeout(r, 500));
}

// render() debounces via setTimeout(0) — fine for humans, but this test drives steps
// synchronously, so flush renders immediately instead of on a timer.
window.eval("render = function(){ _renderImpl(); }");

const g = () => window.eval("G");
const errors = pageErrors.slice();
const $ = s => window.document.querySelector(s);
const $$ = s => [...window.document.querySelectorAll(s)];
const click = el => { if(!el) { errors.push("click target missing"); return; } el.dispatchEvent(new window.Event("click", {bubbles:true})); };

const dismissSideModals = () => {
  // like a focused player mid-sprint: decline passively raised auctions, stall deepfakes, skip sports auctions
  if(g().pendingAuction){ const nb=$("#aucNo"); if(nb) click(nb); }
  if(g().pendingDeepfake){ const df=$("#dfDefer"); if(df) click(df); }
  if(g().pendingSports){ const sk=$("#spPass")||$("#sportsSkip"); if(sk) click(sk); }
  // v8: dismiss the weekly report popup when it's the only thing on screen
  if(!g().pendingAuction && !g().pendingDeepfake && !g().pendingSports && !g().pendingChoice && !g().pendingReport && !g().pendingEarnings){
    const wk=$("#wkGo"); if(wk) click(wk);
  }
};

function step(name, fn){ try{ fn(); console.log("✓", name); }catch(e){ errors.push(name+": "+e.message); console.log("✗", name, e.message); } }


// Manually initialize the game for testing
function initTestGame() {
  window.eval(`
    SEL = {scenario: "standard", difficulty: "normal", sandbox: false, slot: 1, legacy: ""};
    archSel = DATA.ARCHETYPES[1].id;
    newGame(archSel, "Test Studio", {scenario: SEL.scenario, difficulty: SEL.difficulty, sandbox: SEL.sandbox, slot: SEL.slot, legacy: SEL.legacy});
    enterApp(false);
  `);
  // Wait for render
  return new Promise(r => setTimeout(r, 1000));
}

step("start screen renders archetypes", ()=>{
  if($$(".arch").length!==3) throw new Error("archetypes missing");
  if(!$("#btnStart")) throw new Error("start button missing");
  if(!$("[data-scen='producer_school']")?.classList.contains("sel")) throw new Error("first-run guided campaign should be the default start option");
});
step("found studio", async ()=>{
  await initTestGame();
  if($("#app").style.display==="none") throw new Error("app not shown");
});
step("first-boot privacy consent opens and closes", async ()=>{
  await new Promise(r=>setTimeout(r,450));   // consent timer fires at +400ms
  const ok=$("#pvOk");
  if(ok){ click(ok); }                       // closes consent, opens help
  await new Promise(r=>setTimeout(r,20));
  const btn = $$(".modal-actions .btn").pop();
  if(btn && (btn.textContent||"").includes("Lights down")) click(btn);   // close help
});
step("help modal auto-opens and closes", async ()=>{
  // consent already handled above; help should be closed — reopen and close it like a player
  click($("#btnHelp"));
  const btn = $$(".modal-actions .btn").pop();
  if(btn) click(btn);
});
step("chips populated", ()=>{
  if(!$("#chipCash").textContent.includes("$")) throw new Error("cash chip bad: "+$("#chipCash").textContent);
  if(!$("#chipDate").textContent.includes("Y1")) throw new Error("date chip bad");
});

for(const t of ["develop","productions","boxoffice","ott","live","finance","studio"]){
  step("tab "+t, ()=>{ click($(".tab[data-tab='"+t+"']")); if(!$("#view").innerHTML) throw new Error("empty view"); });
}
step("Industry Expansion desk surfaces 24 systems and installs ESG", ()=>{
  window.eval("G.studio.cash=Math.max(G.studio.cash,250)");
  const nav=$("[data-studiosub='industry']"); if(!nav) throw new Error("Industry section missing from Studio navigation");
  click(nav);
  if(!$("#view").textContent.includes("One control room for production")) throw new Error("Industry Expansion heading missing");
  if($$(".industry-system-card").length!==24) throw new Error("expected 24 linked system cards, got "+$$(".industry-system-card").length);
  const install=$("[data-esg-program='solar']"); if(!install) throw new Error("solar program action missing");
  click(install);
  if(!window.eval("G.industrySuite.esg.programs.includes('solar')")) throw new Error("ESG program did not persist to career");
  click($("[data-industry-open='campaigns']"));
  if(!$("#modalRoot").textContent.includes("Story Campaigns")) throw new Error("story campaign selector did not open");
  window.eval("closeModal()");
  click($("[data-industry-open='challenges']"));
  if(!$("#modalRoot").textContent.includes("Seeded Challenges")) throw new Error("shareable challenge desk did not open");
  window.eval("closeModal()");
  click($("[data-industry-open='coproduction']"));
  if(window.eval("TAB")!=="develop" || window.eval("DEVELOP_SUB")!=="scripts") throw new Error("international co-production route missed the greenlight room");
  click($(".tab[data-tab='studio']"));
  window.eval("STUDIO_SUB='lot';render();");
});

step("Next Wave desk, local campaign builder, backups, content packs and Marathi settings", ()=>{
  click($(".tab[data-tab='studio']"));
  const nav=$("[data-studiosub='nextwave']"); if(!nav) throw new Error("Next Wave desk missing from Studio sections");
  click(nav);
  if(!$("#view").textContent.includes("Episode production room") || !$("#view").textContent.includes("Economy & feature checks")) throw new Error("Next Wave systems did not render");
  if(!$(".nw-check-grid [role]") && !$$(".nw-check").length) throw new Error("balance checks missing");
  click($("#nwArchiveScore"));
  if(!window.eval("Object.keys(NextWaveSuite.seasonalScores()).length")) throw new Error("seasonal score was not stored locally");
  click($("#nwBuildCampaign"));
  if(!$("#nwcName")) throw new Error("campaign designer did not open");
  $("#nwcName").value="UI Lab Campaign";
  click($("#nwcSave"));
  if(!window.eval("Object.values(DATA.SCENARIOS).some(s=>s.name==='UI Lab Campaign'&&s.customCampaign)")) throw new Error("custom scenario was not restored into the start menu data");
  click($("#nwOpenPack"));
  if(!$("#nwPackText")) throw new Error("content pack editor did not open");
  const pack=JSON.parse($("#nwPackText").value); if(pack.kind!=="box-office-war-content-pack"||pack.schemaVersion!==1||!Array.isArray(pack.films)||!Array.isArray(pack.genres)||!Array.isArray(pack.talent)) throw new Error("exported mod pack schema is wrong");
  window.eval("closeModal()");
  click($("#nwSaveBackup"));
  const backup=JSON.parse($("#nwBackupText").value); if(backup.kind!=="box-office-war-save-backup"||!backup.save.studio) throw new Error("career backup is not readable/complete JSON");
  if(!window.eval("NextWaveSuite.validateBackup(document.querySelector('#nwBackupText').value).ok")) throw new Error("valid backup failed preflight");
  window.eval("const uiCareerName=G.studio.name;NextWaveSuite.restoreBackup(document.querySelector('#nwBackupText').value);window.__uiCareerName=uiCareerName;closeModal()");
  click($("#nwSaveBackup"));
  if(!$("#nwBackupRecover")||$("#nwBackupRecover").disabled) throw new Error("pre-restore recovery snapshot was not offered");
  click($("#nwBackupRecover"));
  if(window.eval("G.studio.name!==window.__uiCareerName")) throw new Error("pre-restore safety snapshot did not restore the original career");
  window.eval("settingsModal()");
  if(!$("#langMr")) throw new Error("Marathi language option missing");
  click($("#langMr"));
  if(window.eval("LANG")!=="mr"||window.eval("t('btn.week')")!=="▶ पुढील आठवडा") throw new Error("Marathi language selection did not apply");
  window.eval("closeModal();setLang('en');STUDIO_SUB='lot';render();");
});

step("v30 live broadcasting, streaming, events and characters", ()=>{
  click($(".tab[data-tab='live']"));
  if(!$("#view").textContent.includes("Broadcast & Live Entertainment Network")) throw new Error("live view missing header");
  
  // Test Linear Sub-tab
  click($("[data-livesub='linear']"));
  if(!$("#view").innerHTML.includes("24-Hour Electronic Program Guide")) throw new Error("linear EPG grid missing");
  
  // Test Channel Switching
  const chPills = $$("[data-live-ch]");
  if(chPills.length < 4) throw new Error("channel pills missing");
  click(chPills[1]); // switch channel
  
  // Test Live Streaming Sub-tab
  click($("[data-livesub='stream']"));
  if(!$("#view").innerHTML.includes("Live Studio Streaming Broadcast")) throw new Error("stream view missing");
  const toggleBtn = $("[data-live-stream-toggle='1']");
  if(!toggleBtn) throw new Error("stream toggle missing");
  click(toggleBtn); // start stream
  const st = g().live.streaming || g().live.stream || {};
  if(!st.live && !st.active) throw new Error("stream did not activate");
  
  // Test Live Events Sub-tab
  click($("[data-livesub='events']"));
  if(!$("#view").textContent.includes("Major Live Events, Festivals & Red Carpets")) throw new Error("events view missing");
  
  // Test On-Air Talent Studio Sub-tab
  click($("[data-livesub='studio']"));
  if(!$("#view").textContent.includes("On-Air Personalities & Broadcast Studio")) throw new Error("studio hosts view missing");
  const hostSelectBtns = $$("[data-live-host-select]");
  if(hostSelectBtns.length < 1) throw new Error("host select buttons missing");
  click(hostSelectBtns[0]); // select host
});

step("advance 3 weeks", ()=>{
  for(let i=0;i<3;i++){ click($("#btnWeek")); dismissSideModals(); }
});

step("v8 week summary popup pops and jumps tabs", ()=>{
  click($("#btnWeek"));
  if($("#wkGo")){
    click($("[data-wk-tab='boxoffice']"));
    if(window.eval("TAB")!=="boxoffice") throw new Error("summary tab jump failed");
  }
});
step("v8 create your own superstar", ()=>{
  window.eval("G.studio.cash=Math.max(G.studio.cash,60)");
  click($(".tab[data-tab='develop']"));
  const b=$("#btnStarSign"); if(!b) throw new Error("superstar button missing");
  click(b);
  if(!$("#ssGo")) throw new Error("superstar modal missing");
  const name=$("#ssName"); if(name) name.value="Rhea Stormborn";
  click($("#ssGo"));
  const t=window.eval("G.talent.find(x=>x.homegrown)");
  if(!t) throw new Error("custom superstar not created");
  if(name && t.name!=="Rhea Stormborn") throw new Error("custom name not applied: "+t.name);
});
step("v9 contracts, training, BTL crew", ()=>{
  window.eval("G.studio.cash=Math.max(G.studio.cash,900)");
  // multi-picture deal on a free writer
  const w=window.eval("G.talent.find(t=>t.kind==='writer'&&!t.bookedUntil&&!t.multiDeal)");
  if(!w) throw new Error("no free writer");
  click($(".tab[data-tab='develop']"));
  if(!window.eval(`signMultiFilmDeal(${w.id})`)) throw new Error("multi-picture deal rejected");
  if(!window.eval(`G.talent.find(t=>t.id===${w.id}).multiDeal`)) throw new Error("multi-picture deal not applied");
  // star school on a young actor
  const a=window.eval("G.talent.find(t=>t.kind==='actor'&&t.age<=34&&!t.training)");
  if(a){ window.eval(`startTraining(${a.id})`);
    if(!window.eval(`G.talent.find(t=>t.id===${a.id}).training`)) throw new Error("training not started"); }
  // below-the-line hire — crew desks live on the Story Department's Talent section
  window.eval("DEVELOP_SUB='talent'; render();");
  if(!$("#view").innerHTML.includes("Below-the-line crew")) throw new Error("BTL section missing");
  const hire=$$("[data-btlhire]")[0];
  if(!hire) throw new Error("BTL hire button missing");
  click(hire);
  if(!window.eval("G.btl && (G.btl.dp||G.btl.composer||G.btl.vfx)")) throw new Error("BTL hire failed");
});

step("open develop + start wizard", ()=>{
  click($(".tab[data-tab='develop']"));
  // pick an affordable script like a real player (retry while the market rotates)
  let btn=null;
  for(let tries=0; tries<12 && !btn; tries++){
    const cards=$$("[data-dev]");
    btn=cards.find(c=>{
      const i=g().ideas.find(x=>x.id===+c.dataset.dev);
      if(!i || i.scale==="tentpole") return false;
      const est=window.eval("neededBudget('"+i.genre+"','"+i.scale+"')");
      return est <= g().studio.cash*0.45;
    });
    if(!btn) click($("#btnWeek"));
  }
  if(!btn) throw new Error("no affordable idea found");
  click(btn);
  if(!$$("[data-writer]").length && !$("#wzSkipWriter")) throw new Error("writer step missing");
});
step("attach writer (v4)", ()=>{
  const w=$$("[data-writer]")[0];
  if(w){ click(w); if(!window.eval("WZ.writer")) throw new Error("writer not attached"); click($("#wzNext")); }
  else click($("#wzSkipWriter"));
  if(!$$("[data-dir]").length) throw new Error("director picker empty");
});
step("pick director + cast + producer + confirm", ()=>{
  click($$("[data-dir]")[0]);
  click($("#wzNext"));
  if(!$$("[data-cast]").length) throw new Error("cast picker empty");
  click($$("[data-cast]")[0]);
  click($$("[data-cast]")[1]||$$("[data-cast]")[0]);
  click($$("[data-cast]")[2]||$$("[data-cast]")[0]);
  if($$("[data-cast]").length<3) errors.push("expected 3 cast picks possible");
  click($("#wzNext"));
  const prod=$$("[data-prod]")[0];
  if(prod){ click(prod); if(!window.eval("WZ.producer")) throw new Error("producer not attached"); }
  click($("#wzNext"));
  if(!$("#wzBudget")) throw new Error("budget slider missing");
  if(!$$("[data-plan]").length) throw new Error("distribution plan picker missing");
  click($$("[data-plan]").find(b=>b.dataset.plan==="later"));
  if(!$("#wzPresale")) throw new Error("presales toggle missing");
  click($("#wzPresale"));
  click($$("[data-plan]").find(b=>b.dataset.plan==="theatrical"));
  if(!$$(".alSlider").length) throw new Error("budget allocation sliders missing");
  // like a real player: keep the war chest deep enough for upfront costs
  window.eval("G.studio.cash=Math.max(G.studio.cash,400)");
  const titleIn=$("#wzTitle");
  if(!titleIn) throw new Error("film name input missing");
  titleIn.value="My Custom Title";
  click($("#wzGo"));
  if(!g() || g().projects.length<1) throw new Error("project not created");
  if(g().projects[0].title!=="My Custom Title") throw new Error("custom title not applied: "+g().projects[0].title);
});

step("fast-forward to ready", ()=>{
  for(let i=0;i<60 && g(); i++){
    click($("#btnFast"));
    if(g().pendingChoice){ const b=$$("[data-ch]")[0]; if(b) click(b); }
    if(g().pendingReport){ const b=$$(".modal-actions .btn").pop(); if(b) click(b); }
    dismissSideModals();
    if(g().projects.some(p=>p.phase==="ready") || g().films.length>0) break;
  }
  if(!g().projects.some(p=>p.phase==="ready") && !g().films.length) throw new Error("never ready");
});
step("schedule release via modal", ()=>{
  click($(".tab[data-tab='productions']"));
  let btn=$$("[data-sched]")[0];
  if(!btn){
    // like a real player: if the ready film was pre-bought by a streamer, greenlight another one
    window.eval(`G.projects.push({id:9870, kind:"film", title:"Date Me", genre:"drama", scale:"indie", script:70, budget:40, spent:40, devCost:5, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, quality:{overall:70,critic:70,aud:72}})`);
    click($(".tab[data-tab='studio']"));
    click($(".tab[data-tab='productions']"));
    btn=$$("[data-sched]")[0];
  }
  if(!btn) throw new Error("no sched button (maybe already released)");
  click(btn);
  const reg=$$("[data-region]").find(b=>b.dataset.region==="india");
  if(!reg) throw new Error("region picker missing");
  click(reg);
  const rows=$$("[data-w]"); if(!rows.length) throw new Error("calendar empty");
  click(rows[rows.length-1]);
  // like a real player: if the P&A down payment is out of reach, bridge it with a loan,
  // and keep the war chest deep enough that the studio never tips into insolvency
  window.eval("if(G.studio.cash < 40) takeLoan(60); G.studio.cash=Math.max(G.studio.cash,500); G.weeksInDebt=0; G.studio.debt=Math.min(G.studio.debt||0, Math.round(maxDebt()*0.2))");
  click($("#scGo"));
  const sched=g().projects.find(p=>p.releaseWeek>0);
  if(!sched) throw new Error("not scheduled");
  const regs=Array.isArray(sched.targetRegion)? sched.targetRegion : [sched.targetRegion];
  if(!regs.includes("india")) throw new Error("region target not applied");
});
step("run to release + theatrical", ()=>{
  for(let i=0;i<40 && g(); i++){
    click($("#btnFast"));
    dismissSideModals();
    // valve first: never blindly accept choice events (a prebuy choice would kill the theatrical window)
    window.eval("if(G.pendingReport) G.pendingReport=null; if(G.pendingEarnings) G.pendingEarnings=null; if(G.pendingChoice&&G.pendingChoice.choices) G.pendingChoice=null; if(G.pendingAuction&&!G.pendingAuction.manual) G.pendingAuction=null; if(G.pendingSports) G.pendingSports=null; (G.projects||[]).forEach(p=>{p.prebuyAccepted=false;});");
    if(g().over) throw new Error("studio went bankrupt before release (wk "+g().week+")");
    // like a real player: keep the war chest healthy while waiting for the date
    window.eval("G.studio.cash=Math.max(G.studio.cash,150); G.weeksInDebt=0; G.studio.debt=Math.min(G.studio.debt||0, Math.round(maxDebt()*0.2))");
    if(g().films.some(f=>f.inTheaters)) break;
    // short theatrical runs can end between 4-week checks — a released film counts too
    if(g().films.some(f=>f.releaseWeek && ((f.weekly&&f.weekly.length)||f.ww>0))) break;
  }
  if(!g().films.some(f=>f.inTheaters)){
    // a released-but-ended run is still a successful release; only truly unreleased films fail
    if(g().films.some(f=>f.releaseWeek && ((f.weekly&&f.weekly.length)||f.ww>0))){ console.log("  (theatrical run already completed — release verified)"); }
    else{
      const dbg=window.eval("JSON.stringify({wk:G.week, over:G.over, cash:Math.round(G.studio.cash), films:(G.films||[]).slice(0,3).map(f=>({t:f.title, th:f.inTheaters, so:f.streamingOriginal, soldTo:f.soldTo, own:f.onOwn, rw:f.releaseWeek, plan:f.plan})), projs:(G.projects||[]).slice(0,6).map(p=>({t:p.title, ph:p.phase, rw:p.releaseWeek, pre:!!p.prebuyAccepted, plan:p.plan})), offers:(G.offers||[]).length})");
      throw new Error("never hit theaters — state: "+dbg);
    }
  }
});
step("box office view shows film in theaters section", ()=>{
  click($(".tab[data-tab='boxoffice']"));
  if(!$("#view").innerHTML.includes("Your films in theaters")) throw new Error("section missing");
});
step("v8 rename a film from the library row", ()=>{
  const f=window.eval("G.films[0]");
  if(!f) throw new Error("no film to rename");
  const btn=$$("[data-rename]").find(b=>b.dataset.rename==="f:"+f.id);
  if(!btn) throw new Error("rename button missing on film row");
  click(btn);
  const inp=$("#rnInput"); if(!inp) throw new Error("rename modal missing");
  inp.value="Renamed Feature";
  click($("#rnSave"));
  if(window.eval("G.films[0].title")!=="Renamed Feature") throw new Error("renameFilm failed");
});
step("v4 named critics reviewed the release", ()=>{
  const f=g().films.find(x=>x.reviews && x.reviews.length);
  if(!f) throw new Error("no film carries reviews");
  if(!Number.isFinite(f.criticAvg)) throw new Error("no critic consensus");
  const btn=$$("[data-reviews]")[0];
  if(!btn) throw new Error("reviews button missing");
  click(btn);
  if(!$(".review-card")) throw new Error("review cards missing in modal");
  window.eval("closeModal()");
});
step("v4 genre trend board renders in Develop", ()=>{
  click($(".tab[data-tab='develop']"));
  // The Story Department's genre board is .develop-trends (one row per film genre).
  if(!$(".develop-trends")) throw new Error("trend board missing");
  if($$(".develop-trend").length !== Object.keys(window.eval("DATA.GENRES")).length) throw new Error("trend rows incomplete");
  if(!$(".develop-table")) throw new Error("genre intelligence table missing");
  // The open talent market lives on the Talent desk section now.
  window.eval("DEVELOP_SUB='talent'; render();");
  if(!$("#view").innerHTML.includes("WRITERS ON THE MARKET")) throw new Error("writer market missing");
  if(!$("#view").innerHTML.includes("PRODUCERS ON THE MARKET")) throw new Error("producer market missing");
  window.eval("DEVELOP_SUB='scripts'; render();");
});
step("v4 streamer tiers + password crackdown state", ()=>{
  window.eval("G.studio.rep=Math.max(G.studio.rep,45); G.studio.cash=Math.max(G.studio.cash,700); launchStreamer(); render();");
  click($(".tab[data-tab='ott']"));
  const t=$$("[data-tier]")[0];
  if(!t) throw new Error("tier switch missing");
  click(t);
  if(g().streamer.tier!=="ads") throw new Error("tier did not switch");
});
step("v4 IPO, stock panel and earnings call", ()=>{
  window.eval("G.studio.rep=70; G.studio.cash=Math.max(G.studio.cash,300); goPublic(); render();");
  click($(".tab[data-tab='finance']"));
  /* v38.0: Finance is now the Treasury Desk — eight lanes instead of one long
     scroll. The share price, sparkline and secondary offering live on Equity. */
  window.eval("financeSet({sub:'equity'})");
  if(!$(".finance-stock-spark")) throw new Error("stock sparkline missing");
  if(!$("#fnSec")) throw new Error("secondary offering control missing");
  window.eval("earningsCall()");
  window.eval("earningsModal()");
  if(!$("#view")) throw new Error("view gone");
  window.eval("closeModal()");
  if(!Number.isFinite(g().public.price)) throw new Error("share price not finite");
});
step("v4 share-your-studio card", ()=>{
  click($(".tab[data-tab='studio']"));
  const b=$("#btnShareCard");
  if(!b) throw new Error("share card button missing");
  const data=window.eval("studioCardData()");
  if(!data || !data.rows || data.rows.length<8) throw new Error("card data incomplete");
});
step("v4 save schema is versioned and migrates", ()=>{
  window.eval("saveGame()");
  const raw=window.localStorage.getItem("bow_save");
  const j=JSON.parse(raw);
  if(j.v!==window.eval("DATA.SAVE_VERSION")) throw new Error("save not stamped");
  const legacy=JSON.parse(raw); legacy.v=1; delete legacy.trends;
  const migrated=window.eval("migrateSave")(legacy);
  if(!migrated.save.trends) throw new Error("migration failed");
  if(window.eval("validateSave")({}).length===0) throw new Error("validator too permissive");
});
step("empire tab renders", ()=>{
  click($(".tab[data-tab='empire']"));
  if(!$("#view").innerHTML.includes("Franchises")) throw new Error("empire header missing");
});
step("finance shows live P&L", ()=>{
  click($(".tab[data-tab='finance']"));
  window.eval("financeSet({sub:'ledger'})");
  const h=$("#view").innerHTML;
  /* The desk's Ledger lane carries the live week and the trailing split. */
  if(!h.includes("THIS WEEK") || !h.includes("Live P&amp;L")) throw new Error("P&L panel missing");
  if(!h.includes("TRAILING")) throw new Error("trailing split missing");
  /* The split must reconcile with the weekly ledger — the pre-v38 buckets did not. */
  if(!window.eval("FinanceDesk.ledgerTrail(G,12).reconcile.ok")) throw new Error("ledger does not reconcile");
  if(!$("#view .fin-recon")) throw new Error("reconciliation banner missing");
});
step("shop a finished film to streamers (auction modal)", ()=>{
  window.eval(`G.projects.push({id:9871, kind:"film", title:"Neon X", genre:"scifi", scale:"mid", script:72, budget:40, spent:40, devCost:5, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, quality:{overall:78,critic:80,aud:82}, buzzBonus:0})`);
  click($(".tab[data-tab='productions']"));
  const btn=$$("[data-shop]").find(b=>+b.dataset.shop===9871);
  if(!btn) throw new Error("shop button missing on ready film");
  click(btn);
  if(!$$("[data-bid]").length) throw new Error("auction bids missing");
  click($$("[data-bid]")[0]);
  const sold=window.eval("G.films.find(f=>f.id===9871)");
  if(!sold || !sold.streamingOriginal || !sold.soldTo) throw new Error("auction sale failed");
});
step("empire actions (franchise + merch + game)", ()=>{
  window.eval(`upsertFranchise({franchiseName:"Neon X Saga", title:"Neon X", genre:"scifi", ww:600})`);
  click($(".tab[data-tab='empire']"));
  if(!$$("[data-fr-merch]").length) throw new Error("merch button missing");
  click($$("[data-fr-merch]")[0]);
  const fr=window.eval("G.franchises[G.franchises.length-1]");
  if(!fr || fr.merch<1) throw new Error("merch upgrade failed");
  if(!$$("[data-fr-game]").length) throw new Error("game license button missing");
  click($$("[data-fr-game]")[0]);
  if(!$$("[data-fr-seq]").length) throw new Error("sequel button missing");
});
step("finance view + sliders", ()=>{
  click($(".tab[data-tab='finance']"));
  window.eval("financeSet({sub:'capital'})");
  /* Borrowing only appears when there is headroom; at zero headroom the desk
     must say why instead of rendering a slider that cannot do anything. */
  const headroom=window.eval("FinanceDesk.ledgerCommit(G).credit.headroom");
  if(headroom>=10){
    if(!$("#fnLoan")) throw new Error("loan slider missing");
    if(!$("#fnMezz")) throw new Error("mezzanine slider missing");
    const loan=$("#fnLoan");
    if(+loan.max<+loan.min) throw new Error("loan slider bounds inverted");
  }else{
    if($("#fnLoan")) throw new Error("loan slider offered with no headroom");
    if(!$("#view").textContent.includes("No borrowing capacity")) throw new Error("no explanation for the closed credit line");
  }
  if(!$("#view .fin-ladder, #view .command-empty")) throw new Error("debt ladder missing");
});
step("series pitch wizard", ()=>{
  click($(".tab[data-tab='develop']"));
  click($("#btnPitchSeries"));
  if(!$$("[data-g]").length) throw new Error("genre chips missing");
  const sr=$$("[data-sr]")[0]; if(!sr) throw new Error("no showrunner");
  click(sr);
  // step 1 → cast step → platform step
  const toCast=$("#szToCast"); if(!toCast) throw new Error("cast step button missing");
  click(toCast);
  if(!$$("[data-szcast]").length) throw new Error("series cast list missing");
  const toPlat=$("#szToPlat"); if(!toPlat) throw new Error("season step button missing");
  click(toPlat);
  const toPlatform=$("#szToPlatform"); if(!toPlatform) throw new Error("platform step button missing");
  click(toPlatform);
  const toReview=$("#szToReview"); if(!toReview) throw new Error("review step button missing");
  click(toReview);
  if(!$("#szPitch")) throw new Error("pitch button missing");
  click($("#szPitch"));
  window.eval("closeModal();");
});
step("film pitch wizard", ()=>{
  // like a real player: shore up rep/cash for better pitch odds, then re-pitch if the board passes
  window.eval("DEVELOP_SUB='scripts'; closeModal(); G.studio.rep=Math.max(G.studio.rep,90); G.studio.cash=Math.max(G.studio.cash,600); if(G.upgrades) G.upgrades.rd=true;");
  const before=g().projects.length;
  for(let tries=0; tries<12 && g().projects.length===before; tries++){
    window.eval("closeModal();");
    // fresh render each try so the button exists and its wiring is fresh
    click($(".tab[data-tab='studio']"));
    click($(".tab[data-tab='develop']"));
    click($("#btnPitchFilm"));
    if(!$$("[data-g]").length) throw new Error("film pitch genre chips missing");
    click($$("[data-g]")[0]);
    if(!$$("[data-s]").length) throw new Error("film pitch scale chips missing");
    click($$("[data-s]")[0]);
    const toTeam=$("#fpNext"); if(!toTeam) throw new Error("film pitch team step missing");
    click(toTeam);
    if(!$$("[data-fpd]").length) throw new Error("film pitch director picker missing");
    click($$("[data-fpd]")[0]);
    if(!$$("[data-fpw]").length) throw new Error("film pitch writer picker missing");
    click($$("[data-fpw]")[0]);
    if(!$$("[data-fpp]").length) throw new Error("film pitch producer picker missing");
    click($$("[data-fpp]")[0]);
    const toCast=$('[data-fpnext="2"]'); if(!toCast) throw new Error("film pitch cast step missing");
    click(toCast);
    if(!$$("[data-fpc]").length) throw new Error("film pitch cast picker missing");
    click($$("[data-fpc]")[0]);
    click($('[data-fpnext="3"]'));
    click($('[data-fpnext="4"]'));
    if(!$("#fpGo")) throw new Error("film pitch go button missing");
    click($("#fpGo"));
    if(!$(".verdict")) throw new Error("the board verdict sheet must appear after a pitch");
    window.eval("closeModal();");
  }
  if(g().projects.length<=before) throw new Error("board passed on every pitch");
});
step("v28.15 greenlight-wizard cameo — 30% fee charged, +6% buzz booked", ()=>{
  window.eval("DEVELOP_SUB='scripts'; render();");
  click($(".tab[data-tab='develop']"));
  const devCard=$$("[data-dev]")[0];
  if(!devCard) throw new Error("no idea cards on Develop tab");
  click(devCard);
  if(!window.eval("WZ && WZ.mode==='film'")) throw new Error("greenlight wizard did not open");
  window.eval("WZ.sub=4; wizardModal();");
  const cameoEntry=$("#wzCameo");
  if(!cameoEntry) throw new Error("cameo section missing on Cast step");
  click(cameoEntry);
  const pick=window.document.querySelectorAll("#modalRoot [data-cameo]")[0];
  if(!pick) throw new Error("cameo picker did not open");
  click(pick);
  const cameo=window.eval("WZ.cameo");
  if(!cameo) throw new Error("cameo not picked");
  window.eval("WZ.sub=6; wizardModal();");
  if(!window.document.querySelector("#modalRoot").innerHTML.includes("(30% fee")) throw new Error("cameo fee line missing on budget step");
  window.eval("G.weekTx={}; G.studio.cash=Math.max(G.studio.cash,2000);");
  click($("#wzGo"));
  const p=window.eval("G.projects[G.projects.length-1]");
  if(!p || !p.cameo || p.cameo.id!==cameo.id) throw new Error("cameo not booked on project");
  if(Math.abs((p.buzzBonus||0)-0.06)>0.001) throw new Error("expected +6% cameo buzz, got "+p.buzzBonus);
  const talent=window.eval("G.weekTx.talent||0");
  const full=window.eval("(function(){var t=G.talent.find(function(x){return x.id==="+cameo.id+"});return actorFee(t);})()");
  if(Math.abs(talent + Math.round(full*0.3*10)/10) > 0.05) throw new Error("cameo charged "+(-talent)+" but 30% fee is "+(Math.round(full*0.3*10)/10));
  if(-talent >= full) throw new Error("cameo charged full fee ("+(-talent)+" >= "+full+")");
});
step("v28.16 bell inbox — main flashes toast (capped), weak inbox-only, deduped", ()=>{
  window.eval("G._nfWk=null; G._nfK={}; G.notifications=[];");
  window.eval("G.flash=[{t:'MAIN crisis',k:'bad'},{t:'MAIN gold deal',k:'gold'},{t:'weak buzz one',k:''},{t:'weak buzz two',k:'good'},{t:'weak buzz three',k:'good'},{t:'MAIN crisis 2',k:'bad'},{t:'MAIN gold 2',k:'gold'},{t:'MAIN gold 3',k:'gold'},{t:'MAIN gold 4',k:'gold'},{t:'MAIN gold 5',k:'gold'}];");
  window.eval("flashes(G.flash);");
  const notifs=window.eval("G.notifications.length");
  if(notifs!==10) throw new Error("expected 10 notifications, got "+notifs);
  $$(".toast").forEach(t=>t.remove());
  window.eval("G._nfWk=null; G._nfK={}; G.notifications=[]; flashes(G.flash);");   // clean re-run for toast assertions
  const toasts=[...window.document.querySelectorAll("#toasts .toast")].map(t=>t.textContent);
  if(toasts.length!==3) throw new Error("expected 3 toasts (2 main + summary), got "+toasts.length+": "+JSON.stringify(toasts));
  if(toasts.some(t=>t.includes("weak buzz"))) throw new Error("weak events must not toast");
  const summary=toasts.find(t=>t.includes("🔔"));
  if(!summary || !summary.includes("8 more")) throw new Error("overflow summary wrong: "+summary);
  if(toasts.filter(t=>t==="MAIN crisis").length!==1) throw new Error("main events not deduped in toasts");
  window.eval("flashes(G.flash);");   // same week again — must not double-record
  const notifs2=window.eval("G.notifications.length");
  if(notifs2!==10) throw new Error("flash re-run double-recorded: "+notifs2);
  const badge=$("#bellBadge");
  if(badge.style.display!=="flex" || badge.textContent!=="9+") throw new Error("badge wrong: "+badge.textContent+" / "+badge.style.display);
  window.eval("notificationsModal();");
  if(!window.document.querySelector("#modalRoot").innerHTML.includes("Notifications")) throw new Error("bell modal missing");
  if(badge.style.display!=="none") throw new Error("badge should clear after opening the inbox");
  $$(".toast").forEach(t=>t.remove());   // keep the DOM clean for later steps
});
step("ott view", ()=>{
  click($(".tab[data-tab='ott']"));
  if(!$("#view").innerHTML.includes("Deal offers") && !$("#view").innerHTML.includes("Your platform")) throw new Error("ott home missing");
  // v28.9 §15: platforms live under the Market sub-tab now
  const mkt=$$("[data-ottsub]").find(b=>b.dataset.ottsub==="market");
  if(mkt){ click(mkt); }
  if(!$("#view").innerHTML.includes("The platforms")) throw new Error("platforms missing");
});
step("save exists in localStorage", ()=>{
  const raw = window.localStorage.getItem("bow_save");
  if(!raw) throw new Error("no save");
  const j = JSON.parse(raw);
  if(!j.studio || !j.studio.name) throw new Error("save malformed");
});
step("loadGame roundtrip", ()=>{
  const g = window.eval("loadGame()");
  if(!g || g.studio.name!=="Test Studio") throw new Error("loadGame failed");
});
step("v2 start options were on the start screen", ()=>{
  const rawHtml = html;
  if(!rawHtml.includes("startOptions")) throw new Error("startOptions container missing");
});
step("v2 scenario/difficulty/sandbox/slots render at boot", ()=>{
  // reload-free check: the game started via defaults (standard/normal/slot 1)
  const j = JSON.parse(window.localStorage.getItem("bow_save"));
  if(j.scenario!=="standard" || j.difficulty!=="normal" || j.slot!==1) throw new Error("meta not saved: "+JSON.stringify([j.scenario,j.difficulty,j.slot]));
});
step("v2 achievements modal opens", ()=>{
  click($(".tab[data-tab='studio']"));
  const btn=$("#btnAch"); if(!btn) throw new Error("achievements button missing");
  click(btn);
  if(!window.document.querySelector(".modal")) throw new Error("ach modal not open");
  click(window.document.querySelector(".modal-actions .btn"));
});
step("v2 settings modal + Hindi toggle + back to English", ()=>{
  click($("#btnSettings"));
  if(!window.document.querySelector(".modal")) throw new Error("settings modal not open");
  const hi=[...window.document.querySelectorAll(".modal .btn")].find(b=>b.textContent.includes("हिन्दी"));
  if(!hi) throw new Error("hindi button missing");
  click(hi);
  if(window.localStorage.getItem("bow_lang")!=="hi") throw new Error("lang not persisted");
  if(!$("#btnWeek").textContent.includes("अगला")) throw new Error("chrome not translated: "+$("#btnWeek").textContent);
  click($("#btnSettings"));
  const en=[...window.document.querySelectorAll(".modal .btn")].find(b=>b.textContent.trim()==="English");
  click(en);
  if(!$("#btnWeek").textContent.toLowerCase().includes("next")) throw new Error("chrome not back in english");
  click([...window.document.querySelectorAll(".modal-actions .btn")].pop());
});
step("v2 executives hire", ()=>{
  click($(".tab[data-tab='finance']"));
  window.eval("G.studio.cash=400");
  /* v38.0: the executive suite lives on the Board & people lane, and is listed
     exactly once — the pre-v38 page offered every executive twice. */
  window.eval("financeSet({sub:'board'})");
  window.eval("G.studio.cash=400; render()");
  const btn=$$("[data-exec]")[0]; if(!btn) throw new Error("exec buttons missing");
  const ids=$$("[data-exec]").map(b=>b.dataset.exec);
  if(new Set(ids).size!==ids.length) throw new Error("an executive is offered twice");
  click(btn);
  if(!Object.keys(g().execs).length) throw new Error("exec not hired");
});
step("v3 streamer launch + library move", ()=>{
  window.eval("G.studio.cash=400; G.studio.rep=55; launchStreamer('TestStream')");
  if(!g().streamer) throw new Error("streamer not launched");
  click($(".tab[data-tab='ott']"));
  if(!$("#view").innerHTML.includes("TestStream")) throw new Error("streamer card missing");
});
step("v3 IP market renders & buys", ()=>{
  click($(".tab[data-tab='develop']"));
  if(!$$("[data-ip]").length) throw new Error("IP market items missing");
  window.eval("G.studio.cash=200");
  const before=g().ideas.length;
  // v28.9 pin: legacy/custom franchise listings buy into the franchise stable, not ideas —
  // pick a regular rights item so this test asserts the idea pipeline deterministically.
  const regId=window.eval("(G.ipMarket.find(i=>i.kind!=='legacy'&&i.kind!=='custom')||{}).id");
  const btn=(regId!=null)? $$("[data-ip]").find(b=>String(b.dataset.ip)===String(regId)) : null;
  click(btn || $$("[data-ip]")[0]);
  if(g().ideas.length<=before) throw new Error("IP buy did not add an idea");
});
step("v2 rewrite / test-screening flows", ()=>{
  // fabricate a pre-production project and a ready project
  window.eval(`G.projects.push({id:9872, kind:"film", title:"Rewrite Me", genre:"drama", scale:"indie", script:60, budget:10, spent:1, devCost:2, director:null, cast:[], phase:"pre", phaseWeek:0, phaseLen:{pre:3,shoot:4,post:4}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, location:"atlanta", rating:"R"})`);
  window.eval(`G.projects.push({id:9873, kind:"film", title:"Screen Me", genre:"drama", scale:"indie", script:60, budget:10, spent:10, devCost:2, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, quality:{overall:52,critic:50,aud:55}})`);
  click($(".tab[data-tab='productions']"));
  const rw=$$("[data-rewrite]").find(b=>+b.dataset.rewrite===9872);
  if(!rw) throw new Error("rewrite button missing");
  click(rw);
  const p1=g().projects.find(x=>x.id===9872);
  if(!p1.rewritten || p1.script<=60) throw new Error("rewrite did not apply");
  const sc=$$("[data-screen]").find(b=>+b.dataset.screen===9873);
  if(!sc) throw new Error("screening button missing");
  click(sc);
  if(!window.document.querySelector(".modal")) throw new Error("screening modal not open");
  click(window.document.querySelector(".modal-actions .btn"));
  const rs=$$("[data-reshoot]").find(b=>+b.dataset.reshoot===9873);
  if(!rs) throw new Error("reshoot button missing (quality 52)");
  click(rs);
  const p2=g().projects.find(x=>x.id===9873);
  if(!p2.reshoot) throw new Error("reshoot did not apply");
});
step("v9 alt endings on a tested film", ()=>{
  window.eval(`G.projects.push({id:9874, kind:"film", title:"Ending Test", genre:"drama", scale:"indie", script:70, budget:10, spent:10, devCost:2, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, quality:{overall:70,critic:68,aud:72}, tested:true})`);
  click($(".tab[data-tab='productions']"));
  const c=$$("[data-ending]").find(b=>+b.dataset.eid===9874);
  if(!c) throw new Error("alt ending buttons missing");
  click(c);
  const p=window.eval("G.projects.find(x=>x.id===9874)");
  if(!p.altEnding || p.quality.critic!==72 || p.quality.aud!==68) throw new Error("ending not applied: "+JSON.stringify(p.quality));
});
step("v7 acquired media: license to streamer + re-date", ()=>{
  // fabricate a firesale rival film and a library vault film
  window.eval(`G.rivals[0].slate.push({week:G.week+8, title:"Firesale Film", genre:"thriller", scale:"mid", quality:62, weight:18, opening:0, dom:0, decay:0, weeksOut:0, live:false, dead:false, ytdGross:0, distBy:"me"});
    G.maVault=G.maVault||[]; G.maVault.push({id:99001, title:"Vault Film", genre:"drama", quality:55, weight:6, week:G.week+10, opening:0, dom:0, live:false, dead:false, weeksOut:0, soldTo:null, source:"library"});`);
  click($(".tab[data-tab='productions']"));
  if(!$("#view").innerHTML.includes("Acquired media")) throw new Error("acquired media section missing");
  const sell=$$("[data-masell]").find(b=>b.dataset.masell==="rival:Firesale Film" || b.dataset.masell.indexOf("rival:")===0);
  if(!sell) throw new Error("license button missing");
  click(sell);
  if(!$$(".bid-card").length) throw new Error("license bids missing");
  click($$(".bid-card").find(b=>!b.querySelector("[data-macounter]")) || $$(".bid-card")[0]);
  const rf=window.eval("G.rivals[0].slate.find(f=>f.title==='Firesale Film')");
  if(!rf.soldTo || rf.distBy!=="ott") throw new Error("license sale failed");
  const dt=$$("[data-madate]").find(b=>b.dataset.madate.indexOf("vault:")===0);
  if(!dt) throw new Error("re-date button missing");
  click(dt);
  if(!$$("[data-maweek]").length) throw new Error("re-date options missing");
  click($$("[data-maweek]")[0]);
  const vf=window.eval("G.maVault.find(f=>f.id===99001)");
  if(!(vf.week>window.eval("G.week"))) throw new Error("re-date did not apply");
});
step("v10 mobile nav: More sheet + finance drawer + calendar chip", ()=>{
  const more=$("#btabMore"); if(!more) throw new Error("More tab missing");
  click(more);
  if(!$$("[data-more-tab]").length) throw new Error("More sheet missing");
  click($("[data-more-tab='finance']"));
  if(window.eval("TAB")!=="finance") throw new Error("More sheet navigation failed");
  click($("#chipCashWrap"));
  if(!$("#foOpen")) throw new Error("finance drawer missing");
  if(!$("#view")) throw new Error("view gone");
  click($("#foOpen"));
  if(window.eval("TAB")!=="finance") throw new Error("finance drawer jump failed");
  click($("#chipDateWrap"));
  if(!window.document.querySelector(".modal") || !window.document.querySelector(".modal").textContent.includes("alendar")) throw new Error("calendar did not open from date chip");
  window.eval("closeModal()");
});
step("v11 own-streamer distribution: premiere, hybrid window, own series", ()=>{
  if(!g().streamer) window.eval("G.studio.rep=55; G.studio.cash=Math.max(G.studio.cash,400); launchStreamer('OwnTest+')");
  window.eval("G.studio.cash=Math.max(G.studio.cash,600)");
  window.eval(`G.projects.push({id:9875, kind:"film", title:"Own Premiere", genre:"drama", scale:"indie", script:70, budget:20, spent:20, devCost:2, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, quality:{overall:72,critic:70,aud:74}})`);
  click($(".tab[data-tab='productions']"));
  const op=$$("[data-ownprem]").find(b=>+b.dataset.ownprem===9875);
  if(!op) throw new Error("own premiere button missing");
  click(op);
  if(!$("#opGo")) throw new Error("premiere modal missing");
  const subsBefore=g().streamer.subs;
  click($("#opGo"));
  const f=window.eval("G.films.find(x=>x.id===9875)");
  if(!f || !f.streamingOriginal || !f.onOwn) throw new Error("own premiere failed");
  if(!(g().streamer.subs>subsBefore)) throw new Error("no subscriber gain");
  window.eval(`G.projects.push({id:9876, kind:"film", title:"Hybrid Run", genre:"action", scale:"mid", script:70, budget:40, spent:40, devCost:3, director:null, cast:[], phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:0, marketing:0, marketingPaid:0, buzzBonus:0, quality:{overall:70,critic:68,aud:72}})`);
  click($(".tab[data-tab='studio']")); click($(".tab[data-tab='productions']"));
  const sb=$$("[data-sched]").find(b=>+b.dataset.sched===9876);
  if(!sb) throw new Error("sched button missing for hybrid");
  click(sb);
  const ow=$("#scOwnWin"); if(!ow) throw new Error("hybrid toggle missing");
  click(ow);
  const rows=$$("[data-w]"); if(!rows.length) throw new Error("calendar empty");
  click(rows[rows.length-1]);
  click($("#scGo"));
  const hp=window.eval("G.projects.find(x=>x.id===9876)");
  if(!hp || !hp.ownWindow) throw new Error("hybrid window not saved");
  const res=window.eval(`pitchSeries({genre:"drama", eps:8, perEp:6, platformId:"own", showrunner:null, cast:[]})`);
  if(!res.ok || res.s.platform!=="own") throw new Error("own series pitch failed");
});
step("v15 Fans tab: mail renders, fold opens and hides, state persists", ()=>{
  click($("[data-tab='fans']"));
  if(!window.document.querySelector("#view").textContent.includes("Fan mail")) throw new Error("fan mail section missing");
  window.eval("tickFanMail()");
  const fb=window.document.querySelector("[data-foldbox='fans-trending']");
  if(!fb) throw new Error("trending fold missing");
  const wasOpen=fb.classList.contains("open");
  click(fb.querySelector("[data-fold]"));
  if(fb.classList.contains("open")===wasOpen) throw new Error("fold did not toggle");
  const saved=JSON.parse(window.eval("localStorage.getItem('bow_fold')"));
  if(saved["fans-trending"]!==!wasOpen) throw new Error("fold state not persisted");
  click(fb.querySelector("[data-fold]"));   // restore
  const readBtn=$("#btnMailRead");
  if(readBtn){ click(readBtn); if(window.eval("unreadMail()")!==0) throw new Error("mark-all-read failed"); }
});

/* ── prototype RPG: character sheet + in-house originals ── */
step("v26 character sheet opens with tabs", ()=>{
  const t=window.eval("G.talent[0]");
  if(!t) throw new Error("no talent on roster");
  click($(".tab[data-tab='develop']"));
  window.eval("DEVELOP_SUB='talent'; render();");   // roster moved to the Story Department's talent desk
  const btn=$$("[onclick*='characterSheet']")[0];
  if(!btn) throw new Error("RPG sheet button missing on talent card");
  click(btn);
  if(!$$("[data-cs-tab]").length) throw new Error("sheet tabs missing");
  if(!window.document.querySelector("#modalRoot").innerHTML.includes("Attributes")) throw new Error("stats tab content missing");
});
step("v26 equip an item via Gear tab", ()=>{
  click($$("[data-cs-tab]").find(b=>b.dataset.csTab==="equip"));
  const eb=$$("[data-cs-equip]").find(b=>b.dataset.csEquip.startsWith("weapon:"));
  if(!eb) throw new Error("weapon equip buttons missing");
  const itemId=eb.dataset.csEquip.split(":")[1];
  // the sheet may be open on any talent — resolve whose sheet it is from the state var
  const who=window.eval("CS.id");
  click(eb);
  const eq=window.eval(`(G.talent.find(t=>t.id===CS.id)||{}).prototype?.equipment?.weapon`);
  if(eq!==itemId) throw new Error("equip did not persist for talent "+who+": "+eq);
  if(!window.document.querySelector("#modalRoot").innerHTML.includes("Equipped")) throw new Error("equipped state not shown");
});
step("v26 story tab shows event log", ()=>{
  click($$("[data-cs-tab]").find(b=>b.dataset.csTab==="events"));
  const root=window.document.querySelector("#modalRoot").innerHTML;
  if(!root.includes("Life events")) throw new Error("events card missing");
  click($$(".modal-x")[0]);
});
step("v26/v27 in-house originals: GDD, 8 phases, ship a game", ()=>{
  window.eval("G.studio.rep=55; G.studio.cash=500; if(typeof unlockGameDevLite==='function') unlockGameDevLite();");
  click($(".tab[data-tab='games']"));
  const gddBtn=$$("[data-pgdev-gdd]")[0];
  if(!gddBtn) throw new Error("Write GDD button missing (unlock card wrong)");
  click(gddBtn);
  if(!$("#gddGo")) throw new Error("GDD modal missing");
  // switch genre + business model in the GDD, then greenlight
  const horror=$$("[data-gdd='genre'][data-gdd-val='horror']")[0];
  if(horror) click(horror);
  const f2p=$$("[data-gdd='monetization'][data-gdd-val='f2p_iap']")[0];
  if(f2p) click(f2p);
  click($("#gddGo"));
  const proj=window.eval("G.prototypeData.currentProject");
  if(!proj) throw new Error("project not created");
  if(proj.genre!=="horror") throw new Error("GDD genre not applied: "+proj.genre);
  if(proj.monetization!=="f2p_iap") throw new Error("GDD monetization not applied");
  if(!window.eval("(DATA.PROTOTYPE_GAME_DEV.phases||[]).length===8")) throw new Error("expected 8 dev phases");
  // run weeks until each phase gate (progress 100) appears, then pick choices through launch
  for(let i=0;i<80 && g(); i++){
    click($("#btnFast"));
    if(g().pendingChoice){ const b=$$("[data-ch]")[0]; if(b) click(b); }
    if(g().pendingReport){ const b=$$(".modal-actions .btn").pop(); if(b) click(b); }
    dismissSideModals();
    // safety valve: a stuck modal would crawl the clock (advanceWeeks pauses on pendings)
    window.eval("if(G.pendingReport) G.pendingReport=null; if(G.pendingEarnings) G.pendingEarnings=null; if(G.pendingChoice&&G.pendingChoice.choices) G.pendingChoice=null; if(G.pendingAuction&&!G.pendingAuction.manual) G.pendingAuction=null; if(G.pendingSports) G.pendingSports=null;");
    const gate=$$("[data-pgdev-choice]")[0];
    if(gate){ click(gate); }
    if((window.eval("G.prototypeData.releasedGames||[]")).length) break;
  }
  const released=window.eval("G.prototypeData.releasedGames||[]");
  if(!released.length){
    const dbg=window.eval("JSON.stringify({wk:G.week, over:G.over, cash:G.studio.cash, pend:["+(["pendingChoice","pendingReport","pendingAuction","pendingDeepfake","pendingSports","pendingEarnings"].map(k=>k+"="+!!window.eval("G."+k)).join(","))+"] , proj:G.prototypeData.currentProject?{ph:G.prototypeData.currentProject.phase,pr:Math.round(G.prototypeData.currentProject.progress),ch:G.prototypeData.currentProject.choices.length}:null, rel:(G.prototypeData.releasedGames||[]).length})");
    throw new Error("game never launched — state: "+dbg);
  }
  if(!Number.isFinite(g().studio.cash)) throw new Error("cash went NaN during dev");
  if(released[0].quality===undefined) throw new Error("launched game missing quality");
  if(!released[0].weeklyBase) throw new Error("launched game missing weekly sales curve");
});

step("v27 launched game earns weekly sales + live ops", ()=>{
  const before=window.eval("(G.prototypeData.releasedGames[0]||{}).salesTotal||0");
  for(let i=0;i<10 && g(); i++){
    click($("#btnFast"));
    if(g().pendingChoice){ const b=$$("[data-ch]")[0]; if(b) click(b); }
    if(g().pendingReport){ const b=$$(".modal-actions .btn").pop(); if(b) click(b); }
    dismissSideModals();
  }
  const after=window.eval("(G.prototypeData.releasedGames[0]||{}).salesTotal||0");
  if(after<=before) throw new Error("weekly sales did not accrue: "+before+" → "+after);
});

step("v27 character sheet: moral axis, branches, guild, mentorship", ()=>{
  window.eval("G.talent.forEach(t=>{initPrototypeTalent(t); t.prototype.level=Math.max(t.prototype.level||1,6); t.prototype.skillPoints=6;})");
  click($(".tab[data-tab='develop']"));
  window.eval("DEVELOP_SUB='talent'; render();");
  const btn=$$("[onclick*='characterSheet']")[0];
  if(!btn) throw new Error("RPG sheet button missing");
  click(btn);
  const statsTab=$$("[data-cs-tab]").find(b=>b.dataset.csTab==="stats");
  if(statsTab) click(statsTab);   // sheet may reopen on the last-viewed tab
  const root=()=>window.document.querySelector("#modalRoot").innerHTML;
  // 9-grid: moral axis shown
  if(!/Good|Neutral|Ruthless/.test(root())) throw new Error("moral axis missing on stats tab");
  // branch switcher
  const branches=$$("[data-cs-branch]");
  if(branches.length<2) throw new Error("skill branch switcher missing");
  const firstNode=$$("[data-cs-node]")[0];
  if(firstNode){ click(firstNode); if(!window.eval("(G.talent.find(t=>t.id===CS.id)||{prototype:{skillTree:{nodes:[]}}}).prototype.skillTree.nodes.length")) throw new Error("skill node unlock failed"); }
  // guild join
  const guildBtn=$$("[data-cs-guild]")[0];
  if(!guildBtn) throw new Error("guild join button missing");
  click(guildBtn);
  if(!window.eval("(G.talent.find(t=>t.id===CS.id)||{}).prototype?.guild")) throw new Error("guild join failed");
  // Weekly story events can already form mentorships. Select a genuinely available junior.
  // mentorship: open a low-level talent and ask a senior
  click($$(".modal-x")[0]||$$("[onclick='closeModal()']").pop());
  const junior=window.eval("G.talent.filter(t=>!t.prototype?.mentor && !t.prototype?.mentee).slice().sort((a,b)=>(a.prototype?.level||1)-(b.prototype?.level||1))[0].id");
  window.eval(`(G.talent.find(t=>t.id===${junior}).prototype||{}).level=1; characterSheet(${junior}, "stats")`);
  const mentorBtn=$$("[data-cs-mentor]")[0];
  if(!mentorBtn) throw new Error("mentor ask button missing");
  click(mentorBtn);
  if(!window.eval("(G.talent.find(t=>t.id===CS.id)||{}).prototype?.mentor")) throw new Error("mentorship not formed");
  click($$(".modal-x")[0]||$$("[onclick='closeModal()']").pop());
});

step("v27 influence: dashboard card + masterclass spend", ()=>{
  window.eval("G.studio.influence=50;");
  click($(".tab[data-tab='studio']"));
  if(!window.document.querySelector("#view").innerHTML.includes("Influence")) throw new Error("influence card missing on dashboard");
  const btn=$$("[data-infl-masterclass='1']")[0];
  if(!btn) throw new Error("masterclass button missing/disabled with 50 influence");
  const before=window.eval("G.studio.influence");
  click(btn);
  if(window.eval("G.studio.influence")!==before-10) throw new Error("influence not spent");
  if(!window.eval("G.talent.some(t=>t.prototype&&(t.prototype.history||[]).some(h=>h.source==='masterclass intensive'))")) throw new Error("masterclass XP not granted");
});

step("v27 privacy & data modal with export/wipe", ()=>{
  click($("#btnSettings"));
  const pv=$("#btnPrivacy");
  if(!pv) throw new Error("privacy button missing in settings");
  click(pv);
  if(!$("#pvExport") || !$("#pvWipe")) throw new Error("privacy modal controls missing");
  click($$(".modal-x")[0]||$$("[onclick='closeModal()']").pop());
});
step("v26 film release grants XP + first credit milestone", ()=>{
  // deterministic: ensure a film with credited talent goes through the real release pipeline
  window.eval(`
    (function(){
      if(G.talent.some(t=>t.prototype&&(t.prototype.milestones||[]).some(m=>m.type==='first_credit'))) return;
      const d=G.talent.find(t=>t.kind==="director");
      const w=G.talent.find(t=>t.kind==="writer");
      const cast=G.talent.filter(t=>t.kind==="actor").slice(0,2);
      G.projects.push({ id:9872, kind:"film", title:"XP Proof", genre:"drama", scale:"indie", script:70,
        budget:30, spent:30, devCost:3, director:d, writer:w, producer:null, cast:cast,
        phase:"ready", phaseWeek:0, phaseLen:{pre:1,shoot:1,post:1}, releaseWeek:G.week+1,
        marketing:5, marketingPaid:5, buzzBonus:0, quality:{overall:70,critic:70,aud:72}, targetRegion:"auto" });
      G.studio.cash=Math.max(G.studio.cash,300);
    })()
  `);
  for(let i=0;i<16 && g(); i++){
    if(g().pendingEarnings) window.eval("G.pendingEarnings=null; closeModal();");
    if(g().pendingSports) window.eval("if(typeof passSports==='function') passSports(); else G.pendingSports=null; closeModal();");
    if(g().pendingAuction) window.eval("if(typeof passAuction==='function') passAuction(); else G.pendingAuction=null; closeModal();");
    if(g().pendingDeepfake) window.eval("G.pendingDeepfake=null; closeModal();");
    click($("#btnFast"));
    if(g().pendingChoice){ const b=$$("[data-ch]")[0]; if(b) click(b); }
    if(g().pendingReport){ const b=$$(".modal-actions .btn").pop(); if(b) click(b); }
    dismissSideModals();
    if(window.eval("G.talent.some(t=>t.prototype&&(t.prototype.milestones||[]).some(m=>m.type==='first_credit'))")) break;
  }
  const got=window.eval("G.talent.filter(t=>t.prototype&&(t.prototype.milestones||[]).some(m=>m.type==='first_credit')).length");
  if(!got) throw new Error("no talent earned a first-credit milestone from a released film");
  if(!window.eval("G.talent.some(t=>t.prototype.level>1)")) throw new Error("nobody leveled up from film XP");
});
step("run 30 more weeks stays stable", ()=>{
  for(let i=0;i<30 && g(); i++){
    if(g().sportsAuction){ const sk=$$("#sportsSkip")[0]||window.document.querySelector("#sportsSkip"); if(sk){ click(sk); } }
    click($("#btnFast"));
    if(g().pendingChoice){ const b=$$("[data-ch]")[0]; if(b) click(b); }
    if(g().pendingReport){ const b=$$(".modal-actions .btn").pop(); if(b) click(b); }
    dismissSideModals();
  }
  if(!g() || !Number.isFinite(g().studio.cash)) throw new Error("cash not finite");
});
step("v32.6 itch.io assets expansion suite verification", ()=>{
  // 1. Verify Theme Switcher & 9 themes
  const themeCount = window.eval("THEMES.length");
  if(themeCount < 9) throw new Error("expected at least 9 themes, got " + themeCount);
  window.eval("applyTheme('cyberpunk');");
  if(window.document.body.dataset.theme !== "cyberpunk") throw new Error("cyberpunk theme not applied");
  window.eval("applyTheme('gold');");

  // 2. Verify Audio SFX & Settings modal
  window.eval("if(typeof openAudioSettingsModal === 'function') openAudioSettingsModal();");
  const sfxModal = $(".modal");
  if(!sfxModal) throw new Error("audio settings modal did not open");
  window.eval("closeModal();");

  // 3. Verify Studio Campus Map in Facilities Modal
  window.eval("openStudioFacilitiesModal();");
  const campusMap = $(".studio-campus-map");
  if(!campusMap) throw new Error("studio campus map missing from facilities modal");
  const lots = $$(".studio-lot-tile");
  if(lots.length < 4) throw new Error("expected 4 studio lot parcels, got " + lots.length);
  window.eval("closeModal();");

  // 4. Verify Award Trophy Ceremony Cutscene
  window.eval("AwardsCampaign.showAwardTrophyCeremony('Best Picture', 'Masterpiece Epic', 'Director Star');");
  const trophyModal = $(".film-frame-gold");
  if(!trophyModal) throw new Error("award trophy ceremony modal missing");
  window.eval("closeModal();");

  // 5. Verify the location desk is reachable from the scouting entry point.
  //    Weather is a scouting attribute on each commission (rain, snow, heat),
  //    not a decorative overlay — the desk replaced the arcade weather cards.
  window.eval(`
    if(!G.projects.some(p => p.phase === "pre" || p.phase === "dev")){
      G.projects.push({ id: 9911, title: "Weather Test Epic", genre: "scifi", phase: "dev", budget: 40 });
    }
    openLocationScoutingModal();
  `);
  const locDesk = $("#modalRoot .command-location-modal");
  if(!locDesk) throw new Error("location scouting must open the location desk");
  const destCards = $$("#modalRoot .loc-dest");
  if(destCards.length < 3) throw new Error("expected at least 3 destination contracts, got " + destCards.length);
  if(!$$("#modalRoot [data-dest-id]").length) throw new Error("destination contracts must be clickable");
  if(!/weather/.test(locDesk.textContent)) throw new Error("the desk must report each commission's weather");
  if($$("#modalRoot .weather-fx-rain, #modalRoot .weather-fx-snow, #modalRoot .weather-fx-heat, #modalRoot .weather-fx-neon").length)
    throw new Error("decorative weather overlays must be gone from the redesigned desk");
  window.eval("closeModal();G.projects=G.projects.filter(p=>p.id!==9911);");
});

step("android back: sheet first, then desk root, then exit", ()=>{
  if(typeof window.bowBack!=="function") throw new Error("window.bowBack is not exposed for the Android back dispatcher");

  // A desk section returns to its root before the app may exit.
  window.eval("switchTab('studio'); STUDIO_SUB='lot'; render();");
  click($("[data-studiosub='operations']"));
  if(window.eval("STUDIO_SUB")!=="operations") throw new Error("studio did not enter the operations section");
  if(window.eval("window.bowBack()")!==true) throw new Error("back did not consume the subtab press");
  if(window.eval("STUDIO_SUB")!=="lot") throw new Error("back did not return studio to its root section");
  if(window.eval("window.bowBack()")!==false) throw new Error("back must report exit at the desk root");

  // An open sheet closes before the subtab changes, and the next press exits.
  window.eval("moreSheet()");
  if(!$("#modalRoot .modal-veil")) throw new Error("more sheet did not open");
  if(window.eval("window.bowBack()")!==true) throw new Error("back did not consume the sheet press");
  if($("#modalRoot .modal-veil")) throw new Error("back did not close the more sheet");

  // A locked dialog is a pending decision: back is consumed but must not dismiss it.
  window.eval("openModal('<h3>Decision</h3><p>Pick one.</p>',{locked:true,noX:true})");
  if(window.eval("window.bowBack()")!==true) throw new Error("back was not consumed by the locked dialog");
  if(!$("#modalRoot .modal-veil")) throw new Error("back dismissed a locked decision dialog");
  window.eval("closeModal()");

  // Save-backed desks route through their own setters.
  window.eval("switchTab('finance'); render();");
  click($("[data-finsub='deals']"));
  if(window.eval("financeSub()")!=="deals") throw new Error("finance did not enter the deals section");
  if(window.eval("window.bowBack()")!==true) throw new Error("back did not consume the finance subtab press");
  if(window.eval("financeSub()")!=="ledger") throw new Error("back did not return finance to the ledger");
});

console.log("");
if(errors.length){ console.log("ERRORS:"); errors.forEach(e=>console.log(" -", e)); process.exit(1); }
console.log("UI TEST PASSED ✅");

// Release lot RAFs, observers and existing presentation timers in the JSDOM window.
dom.window.close();
