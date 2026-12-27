const assert=require('node:assert/strict');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright-core');
(async()=>{
 const browser=await chromium.launch({headless:true,...(process.env.BROWSER_EXECUTABLE?{executablePath:process.env.BROWSER_EXECUTABLE}:{})});
 try{
 const page=await browser.newPage({viewport:{width:1440,height:960}});
 await page.emulateMedia({reducedMotion:'reduce'});
 const errors=[],requests=[];page.on('pageerror',e=>errors.push(e.message));page.on('request',r=>{if(/^https?:/.test(r.url()))requests.push(r.url())});
 await page.goto(pathToFileURL(path.join(__dirname,'index.html')).href);
 // workspace: dock present, no permanent right commit column
 assert.equal(await page.locator('[data-sel]').count(),6);
 assert.equal(await page.locator('.dock').count(),1);
 await page.locator('[data-sel="2"]').uncheck();
 await page.locator('[data-view="files"]').click();
 assert.equal(await page.locator('.dock').count(),0);
 await page.locator('[data-view="changes"]').click();
 assert.equal(await page.locator('[data-sel="2"]').isChecked(),false);
 await page.locator('#sel-all').click();await page.locator('#sel-all').click();
 assert.equal(await page.locator('#dock-prepare').isDisabled(),true);
 await page.locator('#sel-all').click();
 for(const m of ['split','unified']){await page.locator('[data-diff="'+m+'"]').click();assert.ok(await page.locator('.cl.add').count()>0)}
 // dock expand + generate + confirm
 await page.locator('#dock-prepare').click();
 assert.equal(await page.locator('#draft').count(),1);
 await page.locator('#dock-prepare').click();
 assert.match(await page.locator('#dock-err').innerText(),/填写/);
 await page.locator('#gen').click();
 assert.ok((await page.locator('#draft').inputValue()).includes('\n'));
 await page.locator('#dock-collapse').click();
 assert.equal(await page.locator('#draft').count(),0);
 await page.locator('#dock-prepare').click();
 assert.ok((await page.locator('#draft').inputValue()).length>20);
 await page.locator('#dock-prepare').click();
 await page.locator('#sim-commit').click();
 assert.match(await page.locator('.dialog').innerText(),/模拟成功/);
 await page.keyboard.press('Escape');
 // AI inspector
 await page.locator('#dock-review').click();
 await page.locator('#run-review').click();
 assert.equal(await page.locator('.finding').count(),1);
 await page.locator('#close-ai').click();
 // dual targets
 await page.selectOption('#source','dual');
 await page.locator('[data-target="svn"]').check();
 await page.locator('#gen').click();
 assert.ok((await page.locator('#draft-svn').inputValue()).length>0);
 await page.locator('#dock-prepare').click();
 assert.equal(await page.locator('.confirm').count(),2);
 await page.keyboard.press('Escape');
 await page.selectOption('#source','git');
 await page.locator('#dock-collapse').click();
 // history: full-width table + chip file switcher
 await page.locator('[data-view="history"]').click();
 assert.equal(await page.locator('[data-commit]').count(),10);
 assert.ok(await page.locator('.hrow.head').count()===1);
 assert.equal(await page.locator('.hchip').count(),2);
 await page.locator('#hist-search').fill('Foundation');
 assert.equal(await page.locator('[data-commit]').count(),1);
 await page.locator('#hist-search').fill('zzz-none');
 assert.equal(await page.locator('.empty').count(),1);
 await page.locator('#clear-hq').click();
 await page.locator('[data-commit="1"]').click();
 assert.match(await page.locator('.hd-summary h2').innerText(),/Foundation/);
 await page.locator('[data-hfile="1"]').click();
 assert.match(await page.locator('.hd-diff .codescroll').innerText(),/readingWidth/);
 // divider keyboard resize
 const before=await page.locator('#hist-tablewrap').boundingBox();
 await page.locator('#hdivider').focus();
 await page.keyboard.press('ArrowUp');
 const after=await page.locator('#hist-tablewrap').boundingBox();
 assert.ok(after.height<before.height);
 // SVN semantics
 await page.selectOption('#source','svn');
 assert.equal(await page.locator('#push').isVisible(),false);
 assert.equal(await page.locator('.graph').count(),0);
 await page.locator('#branch-btn').click();
 assert.match(await page.locator('.dialog').innerText(),/SVN 路径/);
 await page.keyboard.press('Escape');
 // migration
 await page.locator('#repo-menu').click();
 await page.locator('#m-migrate').click();
 await page.locator('#mig-mode').selectOption('takeover');
 await page.locator('#mig-next').click();
 assert.match(await page.locator('.dialog').innerText(),/接管当前工作副本/);
 await page.locator('#mig-next').click();
 assert.equal(await page.locator('#mig-next').isDisabled(),true);
 await page.locator('#mig-accept').check();
 await page.locator('#mig-next').click();
 assert.equal(await page.locator('.dialog').count(),0);
 await page.selectOption('#source','git');
 await page.locator('[data-commit="0"]').click();
 await page.locator('[data-hfile="0"]').click();
 // screenshots + responsive
 for(const width of [1440,1292,1024,760]){
  await page.setViewportSize({width,height:width===1292?811:960});
  for(const v of ['changes','files','history']){
   await page.locator('[data-view="'+v+'"]').click();
   assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth+1),false,'overflow '+width+' '+v);
   if(width===1440){await page.evaluate(()=>document.querySelector('#toast').hidden=true);await page.screenshot({path:path.join(__dirname,v+'.png')});}
  }
 }
 assert.deepEqual(errors,[]);assert.deepEqual(requests,[]);
 console.log('PASS v5: native chrome (no fake lights/status bar), sidebar + full-width diff, bottom commit dock, full-width history table, chip file switcher, divider resize, AI, dual targets, SVN, migration, 4 widths; no errors or external requests.');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});