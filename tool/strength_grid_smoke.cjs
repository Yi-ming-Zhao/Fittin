// Isolated QA app only. Exercise the phone controls; never write to real data.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const base = new URL(process.env.FITTIN_REVIEW || 'http://127.0.0.1:8791/');
assert(['localhost','127.0.0.1'].includes(base.hostname));
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROME||undefined});
  const p=await browser.newPage({viewport:{width:390,height:844}});
  async function type(field,value){
    const rect=await field.boundingBox();
    await p.mouse.click(rect.x+rect.width/2,rect.y+rect.height/2);
    await p.waitForFunction(() => {
      let a=document.activeElement;while(a?.shadowRoot?.activeElement)a=a.shadowRoot.activeElement;
      return a?.matches('input,textarea');
    });
    await field.evaluate(el=>{el.focus();el.setSelectionRange(0,el.value.length);});
    await p.keyboard.type(value,{delay:50});
  }
  async function visit(screen){
    await p.goto(new URL('?lang=en&screen='+screen,base).href);
    await p.locator('flt-semantics-placeholder').evaluate(e=>e.click());
  }
  try{
    await visit('plan-table');
    await p.getByRole('textbox').first().click();
    await p.keyboard.type('Squat,3,5,60',{delay:25});
    await p.keyboard.press('Enter');
    await p.keyboard.type('Bench,4,3,45',{delay:25});
    await p.getByRole('button',{name:'Preview paste'}).click();
    await p.getByRole('button',{name:'Append to draft (2)'}).waitFor();
    await p.getByRole('button',{name:'Edit in grid'}).click();
    await p.getByRole('button',{name:'Edit cell range'}).click();
    await type(p.getByRole('textbox',{name:/Range \(/}),'C1:C2');
    await p.getByRole('button',{name:'Fill down'}).click();
    const commit=p.getByRole('button',{name:'Apply to 1 cells'});
    await commit.waitFor();await p.screenshot({path:'docs/evidence/personal-strength/grid-range.png',animations:'disabled'});await commit.click();
    await p.getByRole('button',{name:'Validate and preview grid'}).click();
    await p.getByText(/4 × 5 · 45/).first().waitFor();
    await p.getByRole('button',{name:'Undo',exact:true}).click();
    await p.getByRole('button',{name:'Validate and preview grid'}).click();
    await p.getByText(/4 × 3 · 45/).first().waitFor();
    await visit('recording');
    await p.getByRole('button',{name:'Set options'}).click();
    await p.getByRole('menuitem',{name:'Performed drop segments (0)'}).click();
    await p.getByRole('button',{name:'Add segment'}).click();
    await type(p.getByRole('textbox',{name:'kg'}),'22.5');
    await type(p.getByRole('textbox',{name:'Reps'}),'8');
    await p.getByRole('button',{name:'Save to set'}).click();
    await p.getByRole('button',{name:'Drop segments: 0 planned, 1 recorded'}).click();
    await p.getByRole('button',{name:'Remove segment'}).waitFor();
    console.log('PASS: targeted mobile spreadsheet edit and undo; open, save and reopen performed drop segments.');
  }catch(e){console.log((await p.locator('body').ariaSnapshot()).slice(-3500));throw e;}
  finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
