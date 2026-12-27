const path=require('node:path');
const {pathToFileURL}=require('node:url');
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright-core');
function toRGB(c){if(c[0]==='#'){const h=c.slice(1);return [parseInt(h.slice(0,2),16),parseInt(h.slice(2,4),16),parseInt(h.slice(4,6),16)]}return c.match(/\d+/g).map(Number).slice(0,3)}
function lum(c){const m=toRGB(c).map(v=>{v/=255;return v<=0.03928?v/12.92:Math.pow((v+0.055)/1.055,2.4)});return 0.2126*m[0]+0.7152*m[1]+0.0722*m[2]}
function ratio(a,b){const l1=lum(a),l2=lum(b);const hi=Math.max(l1,l2),lo=Math.min(l1,l2);return (hi+0.05)/(lo+0.05)}
(async()=>{
 const browser=await chromium.launch({headless:true,...(process.env.BROWSER_EXECUTABLE?{executablePath:process.env.BROWSER_EXECUTABLE}:{})});
 try{
 const page=await browser.newPage({viewport:{width:1440,height:960}});
 await page.emulateMedia({reducedMotion:'reduce'});
 await page.goto(pathToFileURL(path.join(__dirname,'index.html')).href);
 const geo=async sel=>{const el=await page.$(sel);if(!el)return null;const b=await el.boundingBox();const cs=await el.evaluate(e=>{const c=getComputedStyle(e);return{fs:c.fontSize,color:c.color,bg:c.backgroundColor}});return{...b,...cs}};
 const report={};
 // WORKSPACE geometry
 await page.locator('[data-view="changes"]').click();
 const rail=await geo('.rail'),hero=await geo('.content'),dock=await geo('.dock'),main=await geo('.main'),wrap=await geo('.content-wrap');
 report.workspace={railW:Math.round(rail.width),heroW:Math.round(hero.width),dockH:Math.round(dock.height),dockTop:Math.round(dock.y),mainBottom:Math.round(main.y+main.height),dockIsBottomBar:Math.abs((dock.y+dock.height)-(main.y+main.height))<2,dockSpansContent:Math.abs(dock.width-wrap.width)<2,heroIsWidest:hero.width>rail.width,noRightCommitColumn:!(await page.$('.content + .rail, .commit-panel')),lightsInTitlebar:await page.$eval('.titlebar .lights',e=>!!e),noLightsInToolbar:!(await page.$('.topbar .lights')),noStatusBar:!(await page.$('.statusbar'))};
 await page.locator('#dock-prepare').click();
 report.workspace.dockExpandedH=Math.round((await geo('.dock')).height);
 await page.locator('#dock-collapse').click();
 // v5 diff rendering: sign column always present; native full-width row tint
 report.diff=await page.evaluate(()=>{
  const cls=[...document.querySelectorAll('.content .cl')];
  const srcX=cls.map(r=>r.querySelector('.src').getBoundingClientRect().left);
  const aligned=srcX.every(x=>Math.abs(x-srcX[0])<0.5);
  const scroll=document.querySelector('.content .codescroll').getBoundingClientRect().right;
  const tints=cls.filter(r=>r.classList.contains('add')||r.classList.contains('del')).map(r=>{const b=r.getBoundingClientRect();return Math.round(b.right)});
  const fullWidth=tints.every(x=>Math.abs(x-scroll)<2);
  const sgAlways=cls.every(r=>r.querySelector('.sg'));
  const rowH=cls[0].getBoundingClientRect().height;
  return{signColumnAlways:sgAlways,codeStartAligned:aligned,tintFullWidth:fullWidth,rowH:Math.round(rowH),tintSample:tints[0],scrollRight:Math.round(scroll)};
 });
 // v5 selection semantics: neutral table selection, distinct from diff-add green
 report.selection=await page.evaluate(()=>{
  const sel=getComputedStyle(document.querySelector('.file.selected')).backgroundColor;
  const add=getComputedStyle(document.querySelector('.cl.add')).backgroundColor;
  return{selBg:sel,addBg:add,distinct:sel!==add};
 });
 // HISTORY geometry
 await page.locator('[data-view="history"]').click();
 const tw=await geo('#hist-tablewrap'),hd=await geo('.hist-detail'),hmain=await geo('.main');
 const firstRow=await geo('.hrow:not(.head)');
 report.history={tableW:Math.round(tw.width),mainW:Math.round(hmain.width),tableFullWidth:Math.abs(tw.width-hmain.width)<2,tableH:Math.round(tw.height),detailBelowTable:hd.y>tw.y,rowH:Math.round(firstRow.height),tableIsNotNarrowLeftList:tw.width>hmain.width*0.9,fileChips:await page.locator('.hchip').count(),noTallFileSidebar:!(await page.$('.hd-files'))};
 // contrast pairs (text vs intended surface) — v4 warm-neutral palette
 const pairs=[['body ink on paper','#26241f','#ffffff'],['sub on paper','#5d5a52','#ffffff'],['faint on paper','#6e6a60','#ffffff'],['sub on sidebar','#5d5a52','#f2f0ea'],['code line no on code','#6e6a60','#fdfdfb'],['green on green-bg','#22684a','#e9f3ec'],['red on red-bg','#a84e53','#fbecec'],['ink on sel','#26241f','#e0ddd3'],['sub on dock','#5d5a52','#f2f0ea'],['white on ink button','#ffffff','#26241f'],['warn on warn-bg','#8a6420','#f5ecd8'],['white on selected chip','#ffffff','#26241f']];
 report.contrast=pairs.map(([n,t,b])=>({name:n,ratio:+ratio(t,b).toFixed(2),passNormal:ratio(t,b)>=4.5}));
 // type scale
 await page.locator('[data-view="changes"]').click();
 const bodyFs=(await geo('.file .nm')).fs,codeFs=await page.$eval('.cl',e=>getComputedStyle(e).fontSize);
 await page.locator('[data-view="history"]').click();
 report.type={body:bodyFs,code:codeFs,histMsg:(await geo('.hrow .msg')).fs,h1:(await geo('.hist-toolbar h1')).fs};
 // overflow across widths
 report.overflow={};
 for(const w of [1440,1292,1024,760]){await page.setViewportSize({width:w,height:960});for(const v of ['changes','files','history']){await page.locator('[data-view="'+v+'"]').click();report.overflow[w+'_'+v]=await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth+1)}}
 console.log(JSON.stringify(report,null,1));
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});