// Uses a fresh, synthetic browser profile; never touches a real account.
const {chromium} = require('playwright');
const assert = require('node:assert/strict');

(async () => {
  const browser = await chromium.launch({executablePath:process.env.FITTIN_CHROME,headless:true});
  try {
    const page = await browser.newPage({viewport:{width:390,height:844}});
    const errors = [];
    page.on('pageerror', e => errors.push(String(e)));
    const button = (name) => page.getByRole('button',{name,exact:true});
    async function open(query) {
      await page.goto('http://127.0.0.1:8791/?lang=en&'+query,{waitUntil:'networkidle'});
      await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
    }
    await open('screen=free');
    await button('Add from library').click();
    await page.getByRole('button',{name:/Arnold Press/}).click();
    await button('Start free training').click();
    await button('Increase weight').click();
    for(let n=1;n<=3;n++){
      await button('Log current set').click();
      await page.getByRole('button',{name:new RegExp('Set '+n+' of 3, completed')}).waitFor();
    }
    await button('Conclude Workout').click();
    await page.getByText('Save this free session.',{exact:false}).waitFor();
    await button('Conclude Workout').last().click();
    await button('Add from library').waitFor();
    await open('screen=free');
    await button('Add from library').waitFor();
    assert.equal(await button('Resume free training').count(),0);
    await open('tab=0');
    await page.getByText(/Week 1.*Day 1/).first().waitFor();
    await open('screen=strength-trend');
    // This fixture seeds one unrelated squat log; exercise selection must also
    // include the completed free session after a full browser-page reload.
    const text = await page.locator('flt-semantics-host').innerText();
    if (!text.includes('Arnold Press')) {
      const selector = page.getByRole('combobox').first();
      if(await selector.count()) await selector.click();
    }
    await page.getByText('Arnold Press',{exact:false}).first().waitFor();
    assert.deepEqual(errors,[]);
    console.log('Free session: 3 sets logged, confirmed once, draft cleared, exercise retained and plan still on day 1.');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
