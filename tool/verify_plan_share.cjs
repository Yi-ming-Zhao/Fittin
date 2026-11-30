// End-to-end check in the isolated QA database. Never reads the OS clipboard
// or real accounts: Playwright owns this temporary browser context.
const {chromium} = require('playwright');
const assert = require('node:assert/strict');

(async () => {
  const browser = await chromium.launch({executablePath: process.env.FITTIN_CHROME, headless:true});
  try {
    const context = await browser.newContext({
      viewport:{width:320,height:568}, permissions:['clipboard-read','clipboard-write'],
    });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', e => errors.push(String(e)));
    async function visit(query) {
      await page.goto('http://127.0.0.1:8791/?lang=en&'+query,{waitUntil:'networkidle'});
      await page.locator('flt-semantics-placeholder').evaluate(e=>e.click());
    }
    const button = (name) => page.getByRole('button',{name,exact:true});
    await visit('screen=share-plan');
    await button('Copy plan data').click();
    const code = await page.evaluate(()=>navigator.clipboard.readText());
    assert.ok(code.startsWith('fittin-plan:'));
    await visit('tab=1');
    await button('Paste plan').click();
    await page.getByRole('textbox').fill(code);
    await button('Preview plan').click();
    await button('Import as a new plan').click();
    await page.getByText(/GZCLP.*\(Imported\)/).first().waitFor();
    await visit('tab=1');
    await button('Custom').click();
    await page.getByText(/GZCLP.*\(Imported\)/).first().waitFor();
    assert.deepEqual(errors, []);
    console.log('Verified: share, clipboard, preview, import and persisted custom plan at 320px.');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
