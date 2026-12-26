const { chromium, devices } = require('playwright');
const [url,tag]=[process.argv[2],process.argv[3]];
(async()=>{const o={args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']};if(/^https/.test(url))o.proxy={server:process.env.HTTPS_PROXY};
const b=await chromium.launch({...o,env:{...process.env}});const cx=await b.newContext({...devices['iPhone 14 landscape'],deviceScaleFactor:1});const p=await cx.newPage();
const logs=[];p.on('crash',()=>{console.log('CRASH');require('fs').writeFileSync(process.env.OUT+'/'+tag+'_log.txt',all.join('\n'))});const all=[];p.on('console',m=>all.push(m.text()));p.on('pageerror',e=>logs.push('ERR '+e.message));p.on('console',m=>{if(/ERROR|SCRIPT|at:|did not/.test(m.text()))logs.push(m.text())});
const cdp=await cx.newCDPSession(p);const v=p.viewportSize();let H=600;const k=()=>v.height/H,W=()=>v.width/k();const W8=t=>p.waitForTimeout(t);
const tch=(type,pts)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:pts.map(([x,y,id])=>({x:x*k(),y:y*k(),id}))});
const tap=async(x,y,ms=700)=>{await tch('touchStart',[[x,y,0]]);await W8(140);await tch('touchEnd',[]);await W8(ms)};
let n=0;const shot=async w=>{await p.screenshot({path:`${process.env.OUT}/${tag}_${n}.png`});console.log(tag,n++,w,JSON.stringify(await p.evaluate(()=>({w:restOfGame.ready,g:grownLooks.ready,gf:grownLooks.failed}))))};
const boot=async()=>{const t=Date.now();await p.goto(url);await p.waitForFunction(()=>!document.getElementById('status'),null,{timeout:80000});console.log('title after',Date.now()-t);await W8(3000)};
await boot();await tap(W()/2,H*.05,1500);await tap(W()/2,268,5000);H=720;
const f=await p.evaluate(()=>{const r=document.getElementById('field').getBoundingClientRect();return [getComputedStyle(document.getElementById('field')).display,r.x,r.y,r.width,r.height]});
if(f[0]==='block'){await p.touchscreen.tap(f[1]+f[3]/2,f[2]+f[4]/2);await W8(300);await p.keyboard.type('Rowan');await p.keyboard.press('Enter');await W8(700)}
const w=W();await tap(w-120,651,1500);await tap(w-580,205,500);await tap(w-200,425,500);await tap(w-120,651,1500);await tap(w-150,651,1);H=600;await W8(15000);
await shot('prologue');for(let i=0;i<3;i++)await tap(W()/2,455,1300);await shot('last page');
await tap(W()/2-105,455,1800);await shot('lesson');
await tap(W()-75,218,900);await shot('walking to the quest');await W8(3500);await shot('there');
if(process.argv[4]==='grown'||process.argv[4]==='kingdom'){const K=process.argv[4]==='kingdom';
 await p.evaluate(()=>{const c=document.querySelector('canvas');c.dispatchEvent(new FocusEvent('blur'));window.dispatchEvent(new Event('blur'))});await p.setViewportSize({width:v.height,height:v.width});await W8(1500);await p.setViewportSize(v);await W8(4000);
 const done=await p.evaluate(async(K)=>{let c=[];for(const d of await indexedDB.databases()){const q=await new Promise(r=>{const x=indexedDB.open(d.name);x.onsuccess=()=>r(x.result)});for(const s of q.objectStoreNames){const st=()=>q.transaction(s,'readwrite').objectStore(s);const ks=await new Promise(r=>{const x=st().getAllKeys();x.onsuccess=()=>r(x.result)});
  for(const key of ks.filter(k=>/slot/.test(k))){const v=await new Promise(r=>{const x=st().get(key);x.onsuccess=()=>r(x.result)});if(!v.contents||!v.contents.length)continue;let t=new TextDecoder().decode(v.contents);let j;try{j=JSON.parse(t)}catch(e){c.push(key+' not json '+t.slice(0,80));continue}
   const ch=j.character||(j.data&&j.data.character);if(!ch){c.push(key+' '+Object.keys(j));continue}if(K){ch.map='kingdom';ch.position=[4984,5152];ch.level=40;ch.house={stage:3,trunk:{bread:2}};ch.look='archmage';}else{ch.level=50;ch.specialization='archmage';ch.look='sage50';}v.contents=new TextEncoder().encode(JSON.stringify(j));await new Promise(r=>{const x=st().put(v,key);x.onsuccess=()=>r()});c.push(key+' raised')}}q.close()}return c},K);
 console.log(JSON.stringify(done));await boot();await tap(W()/2,H*.05,1500);await shot('title again');await tap(W()/2,Number(process.env.CONT||216),K?6000:14000);if(K)await shot('loading');if(K){await p.waitForFunction(()=>window.kingdom.ready,null,{timeout:60000});await W8(12000)}await shot('grown');if(K){console.log('kingdom MB',await p.evaluate(()=>kingdom.total/1e6));await tap(W()/2,455,1500);await tap(W()/2,455,1500);await shot('in valedorn');await p.keyboard.press('e');await W8(3500);await shot('own house');await tap(W()/2,40,300);await shot('inside');}else await tap(323,40,2500);await shot('character');}
console.log(logs.slice(0,8).join('\n'));await b.close()})();
