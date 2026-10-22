const {chromium}=require(process.argv[2]);
const path=require('node:path');
const fs=require('node:fs');
const {pathToFileURL}=require('node:url');
(async()=>{
 const browser=await chromium.launch({channel:'msedge',headless:true,args:['--mute-audio']});
 try{
  const page=await browser.newPage();
  await page.goto(pathToFileURL(path.join(__dirname,'prototypes_r4/index.html')).href);
  const result=await page.evaluate(async()=>{
   const audio=[...document.querySelectorAll('audio')];
   if(audio.length!==25)throw Error('Expected 25 clips');
   for(const a of audio){
    if(a.autoplay)throw Error('Unexpected autoplay');
    a.muted=true;
    await new Promise((resolve,reject)=>{a.onloadedmetadata=resolve;a.onerror=reject;a.load()});
    if(!(a.duration>0))throw Error('Invalid duration');
   }
   await audio[5].play(); await audio[10].play();
   if(!audio[5].paused)throw Error('Exclusive playback failed');
   document.querySelector('#stop').click();
   if(audio.some(a=>!a.paused))throw Error('Stop failed');
   return {loaded:25,exclusive_playback:'PASS',stop:'PASS',autoplay:false};
  });
  fs.writeFileSync(path.join(__dirname,'prototypes_r4/browser_check.json'),JSON.stringify(result,null,2));
  console.log(result);
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exit(1)});
