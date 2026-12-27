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
 assert.equal(await page.locator('[data-select]').count(),6);
 await page.locator('[data-select="2"]').uncheck();
 await page.locator('[data-tab="files"]').click();
 assert.equal(await page.locator('#prepare').count(),0);
 await page.locator('[data-tab="changes"]').click();
 assert.equal(await page.locator('[data-select="2"]').isChecked(),false);
 await page.locator('#select-all').click();
 await page.locator('#select-all').click();
 assert.equal(await page.locator('#prepare').isDisabled(),true);
 await page.locator('#select-all').click();
 for(const mode of ['split','unified']){await page.locator('[data-diff="'+mode+'"]').click();assert.ok(await page.locator('.code-line.add').count()>0)}
 await page.locator('#review-selected').click();
 await page.locator('#run-review').click();assert.equal(await page.locator('.finding').count(),1);
 await page.locator('#close-ai').click();
 await page.locator('#prepare').click();
 await page.locator('#prepare').click();assert.match(await page.locator('#commit-error').innerText(),/填写/);
 await page.locator('#generate').click();
 assert.ok((await page.locator('#draft').inputValue()).includes('\n'));
 await page.locator('#close-compose').click();await page.locator('#prepare').click();
 assert.ok((await page.locator('#draft').inputValue()).length>20);
 await page.locator('#prepare').click();await page.locator('#simulate-commit').click();assert.match(await page.locator('.dialog').innerText(),/模拟成功/);
 await page.keyboard.press('Escape');
 await page.selectOption('#source','dual');await page.locator('[data-target="svn"]').check();await page.locator('#generate').click();
 assert.ok((await page.locator('#draft-svn').inputValue()).length>0);
 await page.locator('#prepare').click();assert.equal(await page.locator('.confirmation').count(),2);await page.keyboard.press('Escape');
 await page.selectOption('#source','git');await page.locator('#close-compose').click();
 await page.locator('[data-main="history"]').click();
 assert.equal(await page.locator('[data-commit]').count(),10);
 await page.locator('#history-search').fill('Foundation');assert.equal(await page.locator('[data-commit]').count(),1);
 await page.locator('#history-search').fill('no-matching-commit');assert.equal(await page.locator('.empty').count(),1);
 await page.locator('#clear-history').click();await page.locator('[data-commit="1"]').click();assert.match(await page.locator('.history-summary h1').innerText(),/Foundation/);
 await page.locator('[data-history-file="1"]').click();assert.match(await page.locator('.code-scroll').innerText(),/readingWidth/);
 await page.locator('#description-toggle').click();assert.equal(await page.locator('.description').count(),0);await page.locator('#description-toggle').click();
 await page.selectOption('#source','svn');assert.equal(await page.locator('#push').isVisible(),false);assert.equal(await page.locator('.commit-node').count(),0);
 await page.locator('#branches').click();assert.match(await page.locator('.dialog').innerText(),/SVN 路径/);await page.keyboard.press('Escape');
 await page.locator('#repository-tools').click();await page.locator('#menu-migrate').click();
 await page.locator('#migration-mode').selectOption('takeover');await page.locator('#migration-next').click();assert.match(await page.locator('.dialog').innerText(),/接管当前工作副本/);
 await page.locator('#migration-next').click();assert.equal(await page.locator('#migration-next').isDisabled(),true);await page.locator('#migration-accept').check();await page.locator('#migration-next').click();assert.equal(await page.locator('.dialog').count(),0);
 await page.selectOption('#source','git');await page.locator('[data-commit="0"]').click();await page.locator('[data-history-file="0"]').click();
 for(const width of [1440,1292,1024,760]){
  await page.setViewportSize({width,height:width===1292?811:960});
  for(const view of ['workspace','history']){
   await page.locator('[data-main="'+view+'"]').click();
   assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth+1),false,'Page overflow '+width+' '+view);
   const main=await page.locator('.main').boundingBox();assert.ok(main.width>width-40);
   if(width===1440){await page.evaluate(()=>document.querySelector('#toast').hidden=true);await page.screenshot({path:path.join(__dirname,view+'.png')});}
  }
 }
 await page.setViewportSize({width:1440,height:960});await page.locator('[data-main="workspace"]').click();await page.locator('[data-tab="files"]').click();await page.screenshot({path:path.join(__dirname,'files.png')});
 assert.deepEqual(errors,[]);assert.deepEqual(requests,[]);
 console.log('PASS: 3 views, retained selection, unified/split diff, contextual AI, commit draft, dual targets, history search, SVN capability, migration, 4 viewport widths; no page errors or external requests.');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
