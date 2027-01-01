// Drives every kind of vehicle about at random for some minutes of game time and reports any that ends up inside a
// building or loses its place, and any exit that leaves the student inside a wall. Needs Playwright.
// Usage: serve game/ on a port, then: node tools/drive_check.js http://localhost:8000/
const{chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.stack));await p.goto(process.argv[2]||'http://localhost:8000/');await p.waitForFunction(()=>window.game);
console.log(await p.evaluate(()=>{const g=game,P=g.P,out=[];g.pause(true);g.play();let s=5;const r=()=>(s=s*16807%2147483647)/2147483647,all=g.placed.rides;let trips=0,km=0,top=0;const locked=[];
for(let n=0;n<36;n++){const o=all[Math.floor(n*all.length/36)],c=Math.cos(o.a),q=Math.sin(o.a);g.joy.x=g.joy.y=0;let ok=0;for(const e of[1.6,-1.6]){g.go(o.x-q*e,o.y+c*e,o.a,0);if(g.reach()==o){ok=1;break}}if(!ok){locked.push(o.type);continue}g.use();trips++;let x=P.x,y=P.y,bad=0;
for(let i=0;i<900;i++){if(i%40==0){g.joy.x=(r()-.5)*1.6;g.joy.y=r()<.8?1:-1}g.step(.04);const d=Math.hypot(P.x-x,P.y-y);km+=d/1000;x=P.x;y=P.y;top=Math.max(top,Math.abs(g.drive.v)*3.6);if(!isFinite(P.x+P.y+P.z)||g.at(P.x,P.y)||d>2){bad=[o.type,P.x|0,P.y|0,d.toFixed(1)].join(' ');break}}
if(bad)out.push(bad);g.joy.x=g.joy.y=0;g.use();if(g.at(P.x,P.y))out.push('left inside a wall '+(P.x|0)+' '+(P.y|0))}
return{trips,km:km.toFixed(1),topKmh:Math.round(top),blockedIn:locked.join(' '),problems:out}}));await b.close()})()
