// Only a headless temporary browser; audio is muted at browser and element levels.
const { chromium } = require(process.argv[2]);
const { pathToFileURL } = require('node:url');
const path = require('node:path');
const fs = require('node:fs');
(async()=>{
 const browser=await chromium.launch({channel:'msedge',headless:true,args:['--mute-audio']});
 try {
 const page=await browser.newPage({viewport:{width:1200,height:850}});
 const folder=process.argv[3] || 'listen';
 await page.goto(pathToFileURL(path.join(__dirname,folder,'index.html')).href);
 const count=await page.locator('audio').count();
 const expected=folder==='listen'?77:25;
 if(count!==expected)throw Error(`Expected ${expected} audio controls, got ${count}`);
 if(folder==='listen'){
 await page.locator('#search').fill('궁극기');
 if(await page.locator('article:visible').count()!==2)throw Error('Search failed');
 await page.locator('#search').fill('');
 }
 const media=await page.evaluate(async()=>{
  const list=[...document.querySelectorAll('audio')];
  const results=[];
  for(const audio of list){
   audio.muted=true;
   if(audio.autoplay)throw Error('Unexpected autoplay');
   if(audio.dataset.music==='1' && Math.abs(audio.volume-.245)>.00001)throw Error('Music preview gain');
   await new Promise((resolve,reject)=>{audio.onloadedmetadata=resolve;audio.onerror=()=>reject(Error(audio.src));audio.load();});
   if(!Number.isFinite(audio.duration)||audio.duration<=0)throw Error('Bad media');
   results.push(audio.duration);
  }
  await list[0].play();await list[1].play();
  if(!list[0].paused)throw Error('Two sounds overlapped');
  document.querySelector('#stop').click();
  if(list.some(a=>!a.paused))throw Error('Stop failed');
  return results;
 });
 await page.screenshot({path:path.join(__dirname,folder==='listen'?'catalog-preview.png':'catalog-1022-preview.png')});
 const report={controls:count,media_loaded:media.length,search:folder==='listen'?'PASS':'not applicable',exclusive_playback:'PASS',stop:'PASS',autoplay:false};
 fs.writeFileSync(path.join(__dirname,folder==='listen'?'catalog_check.json':'catalog_1022_check.json'),JSON.stringify(report,null,2));
 console.log(report);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exit(1)});
