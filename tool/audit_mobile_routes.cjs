// Run against the isolated review entry point, never against production.
// Usage: node tool/audit_mobile_routes.cjs OUTPUT_DIR WIDTH HEIGHT LANG
const {chromium} = require('playwright');
const fs = require('node:fs/promises');
const path = require('node:path');

async function main() {
  const [out, width, height, lang = 'zh', ...selected] = process.argv.slice(2);
  if (!out || !(+width > 0 && +height > 0) || !['zh','en'].includes(lang)) {
    throw Error('Expected OUTPUT_DIR WIDTH HEIGHT zh|en [route ...]');
  }
  const root = 'http://127.0.0.1:8791/';
  const browser = await chromium.launch({
    headless: true, executablePath: process.env.FITTIN_CHROME || undefined,
  });
  const routes = selected.length ? selected : [
    'tab0','tab1','tab2','tab3','tab4','tab5','free','library','advanced',
    'cardio','cardio-live','cardio-review','cardio-library','cardio-editor',
    'exercise-editor','palettes','palette-editor','agent-settings','about',
    'plan-editor','preferences','anatomy',
  ];
  await fs.mkdir(out, {recursive:true});
  const results = [];
  try {
    for (const route of routes) {
      // A fresh context avoids persisted QA fixtures affecting later cases.
      const page = await browser.newPage({viewport:{width:+width,height:+height}});
      const errors = [];
      page.on('pageerror', error => errors.push(String(error)));
      page.on('console', msg => {if(msg.type()==='error') errors.push(msg.text())});
      page.on('requestfailed', req => errors.push(req.failure()?.errorText+' '+new URL(req.url()).origin+new URL(req.url()).pathname));
      const q = new URLSearchParams({lang,'model-mode':'stream'});
      if (/^tab\d$/.test(route)) q.set('tab',route.slice(3));
      else q.set('screen',route);
      try {
        await page.goto(root+'?'+q,{waitUntil:'networkidle',timeout:25000});
        const toggle = page.locator('flt-semantics-placeholder');
        await toggle.waitFor({state:'attached',timeout:12000});
        await toggle.evaluate(el=>el.click());
        await page.waitForFunction(()=>document.querySelector('flt-semantics-host')?.innerText.trim().length>0,
          null,{timeout:10000});
        await page.screenshot({path:path.join(out,route+'.png'), animations:'disabled'});
        const labels = await page.locator('flt-semantics-host').innerText();
        results.push({route,labels,errors});
      } catch(error) {
        results.push({route,errors:[...errors,String(error)]});
        await page.screenshot({path:path.join(out,route+'-error.png')}).catch(()=>{});
      } finally { await page.close(); }
      await fs.writeFile(path.join(out,'observations.json'),JSON.stringify(results,null,2));
      console.log(route,results.at(-1).labels?.trim().slice(0,45).replace(/\n/g,' ') || 'NO CONTENT',results.at(-1).errors.length+' errors');
    }
  } finally {await browser.close();}
  if (results.some(r=>!r.labels || r.errors.length)) process.exitCode = 1;
}
main().catch(err=>{console.error(err);process.exitCode=1});
