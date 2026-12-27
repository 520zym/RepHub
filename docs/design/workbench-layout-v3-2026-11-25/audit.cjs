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
 const rail=await geo('.rail'),hero=await geo('.hero'),dock=await geo('.dock'),main=await geo('.main');
 report.workspace={railW:Math.round(rail.width),heroW:Math.round(hero.width),dockH:Math.round(dock.height),dockTop:Math.round(dock.y),mainBottom:Math.round(main.y+main.height),dockIsBottomBar:Math.abs((dock.y+dock.height)-(main.y+main.height))<2,dockFullWidth:Math.abs(dock.width-main.width)<2,heroIsWidest:hero.width>rail.width,noRightCommitColumn:!(await page.$('.hero + .rail, .commit-panel'))};
 // expand dock
 await page.locator('#dock-prepare').click();
 const dockOpen=await geo('.dock');
 report.workspace.dockExpandedH=Math.round(dockOpen.height);
 await page.locator('#dock-collapse').click();
 // HISTORY geometry
 await page.locator('[data-view="history"]').click();
 const tw=await geo('#hist-tablewrap'),hd=await geo('.hist-detail'),hmain=await geo('.main');
 const firstRow=await geo('.hrow:not(.head)');
 report.history={tableW:Math.round(tw.width),mainW:Math.round(hmain.width),tableFullWidth:Math.abs(tw.width-hmain.width)<2,tableH:Math.round(tw.height),detailBelowTable:hd.y>tw.y,rowH:Math.round(firstRow.height),tableIsNotNarrowLeftList:tw.width>hmain.width*0.9};
 // contrast pairs (text vs intended surface)
 const pairs=[['body ink on paper','#242b26','#ffffff'],['sub on paper','#5f6a61','#ffffff'],['faint on paper','#6b7668','#ffffff'],['sub on rail','#5f6a61','#f4f5f1'],['code line no on code','#6b7668','#fcfdfb'],['green on green-bg','#22684a','#e9f3ec'],['red on red-bg','#a84e53','#fbecec'],['sel-ink on sel','#1d5c3f','#dfece2'],['sub on dock','#5f6a61','#f1f3ec'],['white on ink button','#ffffff','#242b26']];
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
