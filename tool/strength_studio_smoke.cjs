// Requires Playwright and an isolated build of tool/agent_review_app.dart.
// Use only the synthetic localhost review app, never a signed-in user profile.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const { mkdirSync } = require('node:fs');
const base = new URL(process.env.FITTIN_REVIEW || 'http://127.0.0.1:8791/');
assert(['localhost','127.0.0.1'].includes(base.hostname));
async function run() {
  const b=await chromium.launch({executablePath:process.env.CHROME || undefined,headless:true});
  const dir=process.env.FITTIN_EVIDENCE || 'docs/evidence/personal-strength';
  mkdirSync(dir,{recursive:true});
  try {
    for(const [width,height,lang] of [[390,844,'zh'],[320,568,'en'],[844,390,'zh']]){
      const page=await b.newPage({viewport:{width,height}});
      await page.goto(new URL('?screen=recording&lang='+lang,base).href);
      await page.locator('flt-semantics-placeholder').evaluate(e=>e.click());
      await page.getByRole('button',{name:lang==='zh'?'记录当前组':'Log current set',exact:true}).waitFor();
      await page.evaluate(()=>document.fonts.ready);
      await page.screenshot({path:dir+'/set-'+width+'.png',animations:'disabled'});await page.close();
    }
    const ctx=await b.newContext({viewport:{width:390,height:844}}), p=await ctx.newPage();
    await p.addInitScript(()=>{window.qaVideos=[];const create=document.createElement.bind(document);document.createElement=(...args)=>{const el=create(...args);if(args[0]==='video')window.qaVideos.push(el);return el;};});
    await p.goto(new URL('?screen=recording&lang=en',base).href);
    await p.locator('flt-semantics-placeholder').evaluate(e=>e.click());
    await p.getByRole('button',{name:/Inspect equipment/i}).first().click();
    await p.getByText('Bar assembly',{exact:true}).waitFor();
    const collar=p.getByRole('radio',{name:'Collar',exact:true});
    await collar.click();
    await p.getByRole('radio',{name:'Collar',exact:true,checked:true}).waitFor();
    await p.getByText(/Assembled load:/).first().waitFor();
    await p.screenshot({path:dir+'/collar-detail.png',animations:'disabled'});
    await p.getByRole('button',{name:'Close',exact:true}).click();
    const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
    const temp=fs.mkdtempSync(path.join(os.tmpdir(),'strength-smoke-')),movie=path.join(temp,'fixture.mp4');let sample;
    try{require('node:child_process').execFileSync('ffmpeg',['-hide_banner','-loglevel','error','-f','lavfi','-i','testsrc2=size=96x96:rate=12','-t','1','-an','-c:v','libx264','-movflags','+faststart',movie]);sample=fs.readFileSync(movie);}finally{fs.rmSync(temp,{recursive:true,force:true});}
    p.on('pageerror',e=>console.log('page error:',e.message.slice(0,360)));
    await p.getByRole('button',{name:'Private set video'}).click();
    const chooser=p.waitForEvent('filechooser');
    await p.getByRole('button',{name:'Choose local clip'}).click();
    await (await chooser).setFiles({name:'synthetic.mp4',mimeType:'video/mp4',buffer:Buffer.from(sample)});
    try {await p.getByRole('button',{name:'Play or pause'}).waitFor({timeout:8000});}catch(e){await p.screenshot({path:'/tmp/fittin-synthetic-video-state.png'});console.log(await p.evaluate(()=>window.qaVideos.map(v=>[v.readyState,v.duration,v.videoWidth,!!v.error,v.src.slice(0,5)])));console.log((await p.locator('body').ariaSnapshot()).slice(-650));console.log(await p.evaluate(async()=>(await (await caches.open('fittin-local-set-clips-v1')).keys()).length));throw e;}
    await ctx.setOffline(true);
    await p.getByRole('button',{name:'Annotate',exact:true}).click();
    const entry=p.getByRole('textbox');
    await entry.click();
    await entry.pressSequentially('Synthetic offline review',{delay:12});
    await p.getByRole('button',{name:'Save',exact:true}).click();
    const offlineNote=p.getByRole('button',{name:/Synthetic offline review/});
    try{await offlineNote.waitFor({timeout:4500});}catch(e){console.log(await p.locator('body').ariaSnapshot());throw e;}
    const stored=await p.evaluate(async()=>{
      const c=await caches.open('fittin-local-set-clips-v1'), keys=await c.keys();
      return Promise.all(keys.map(async k=>({path:new URL(k.url).pathname,bytes:(await (await c.match(k)).blob()).size})));
    });
    assert(stored.some(k=>k.path.endsWith('.notes')&&k.bytes>0));assert(stored.some(k=>!k.path.includes('.')&&k.bytes>0));
    await p.getByRole('button',{name:'Back up video and notes'}).click();
    const download=p.waitForEvent('download');
    await p.getByRole('button',{name:'Export',exact:true}).click();
    const archive=fs.readFileSync(await (await download).path());
    await p.getByRole('button',{name:'Delete',exact:true}).click();await p.getByRole('button',{name:'Delete',exact:true}).last().click();
    await p.getByRole('button',{name:'Choose local clip'}).waitFor();
    assert.equal(await p.evaluate(async()=>(await (await caches.open('fittin-local-set-clips-v1')).keys()).length),0);
    async function chooseBackup(data){
      const f=p.waitForEvent('filechooser');await p.getByRole('button',{name:'Restore clip backup'}).click();
      await (await f).setFiles({name:'test.fittinclip',mimeType:'application/octet-stream',buffer:data});
    }
    const damaged=Buffer.from(archive);damaged[damaged.length-1]^=1;
    await chooseBackup(damaged);
    await p.getByText(/Could not finish. Check file integrity/).first().waitFor();
    assert.equal(await p.evaluate(async()=>(await (await caches.open('fittin-local-set-clips-v1')).keys()).length),0);
    await chooseBackup(archive);await p.getByRole('button',{name:'Restore',exact:true}).click();
    await p.getByRole('button',{name:'Play or pause'}).waitFor();
    await offlineNote.waitFor();
    const restored=await p.evaluate(async()=>{
      const c=await caches.open('fittin-local-set-clips-v1');
      const k=(await c.keys()).find(r=>!new URL(r.url).pathname.includes('.'));
      return Array.from(new Uint8Array(await (await c.match(k)).arrayBuffer()));
    });
    assert.deepEqual(Buffer.from(restored),sample);
    console.log('PASS: three viewports; hardware; offline original video and notes exported, deleted, damaged backup rejected, restored and compared byte for byte.');
    async function visit(page,screen){
      await page.goto(new URL('?lang=en&screen='+screen,base).href);
      await page.locator('flt-semantics-placeholder').evaluate(e=>e.click());
    }
    await ctx.setOffline(false);
    await visit(p,'history');await p.getByRole('button',{name:'Private set video'}).first().click();
    await chooseBackup(archive);await p.getByRole('button',{name:'Restore',exact:true}).click();
    await p.getByRole('button',{name:'Play or pause'}).waitFor();
    await visit(p,'privacy');
    await p.getByRole('button',{name:'Back up history and clips'}).click();
    await p.getByText(/1 saved workouts and 1 local original clips/).first().waitFor();
    const dl=p.waitForEvent('download');await p.getByRole('button',{name:'Back up',exact:true}).click();
    const historyBytes=fs.readFileSync(await (await dl).path());
    const fresh=await b.newContext({viewport:{width:390,height:844}}),q=await fresh.newPage();
    await visit(q,'privacy');
    async function importAll(status){
      const pick=q.waitForEvent('filechooser');await q.getByRole('button',{name:'Restore history and clips'}).click();
      await (await pick).setFiles({name:'history.fittinbackup',mimeType:'application/octet-stream',buffer:historyBytes});
      await q.getByRole('button',{name:'Import',exact:true}).click();
      await q.getByText(status,{exact:false}).first().waitFor();
    }
    await importAll('1 workouts added; 1 clips restored');
    await importAll('0 workouts added; 0 clips restored, 1 already present');
    assert.equal(await q.evaluate(async()=>(await (await caches.open('fittin-local-set-clips-v1')).keys()).length),2);
    await visit(q,'personal-review');await q.getByText('Rated / work sets',{exact:false}).first().waitFor();
    await q.screenshot({path:dir+'/period-comparison.png',animations:'disabled'});
    await fresh.close();
    console.log('PASS: history and media backup into a fresh browser profile, duplicate re-import, original slot link and period review.');
  }finally{await b.close();}
}
run().catch(e=>{console.error(e);process.exitCode=1;});
