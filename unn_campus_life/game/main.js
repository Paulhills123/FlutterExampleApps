{
const $=i=>document.getElementById(i),T=THREE,PI=Math.PI;
const fail=m=>{$('go').textContent=m;$('go').disabled=true};
const rnd=(s=>()=>{s=s+0x6d2b79f5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296})(11);
async function getJSON(u,total){const r=await fetch(u);if(!r.ok)throw Error(u);const rd=r.body.getReader(),c=[];let n=0;for(;;){const{done,value}=await rd.read();if(done)break;c.push(value);n+=value.length;$('bar').firstChild.style.width=Math.min(80,n/total*80)+'%'}return JSON.parse(await new Blob(c).text())}
const img=u=>new Promise((a,b)=>{const i=new Image;i.onload=()=>a(i);i.onerror=b;i.src=u});
const cv=(w,h=w)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return[c,c.getContext('2d',{willReadFrequently:true})]};

async function boot(){
const [D,gi]=await Promise.all([getJSON('campus.json',670000),img('ground.jpg')]);
Landmarks.prepare(D);
const pts=f=>{const o=[];for(let i=0;i<f.length;i+=2)o.push([f[i]/10,f[i+1]/10]);return o};
const IW=2884.7,IH=2240.4,X0=D.gx0,Y0=D.gy0,G=D.gs;
// ---------- ground height, matching the terrain triangles
const Z=(i,j)=>D.z[i*D.nx+j]/10;
const hz=(x,y)=>{let u=Math.min(Math.max((x-X0)/G,0),D.nx-1.001),v=Math.min(Math.max((Y0-y)/G,0),D.ny-1.001);const j=u|0,i=v|0;u-=j;v-=i;const b=Z(i+1,j),d=Z(i,j+1);if(u+v<=1){const a=Z(i,j);return a+u*(d-a)+v*(b-a)}const c=Z(i+1,j+1);return c+(1-u)*(b-c)+(1-v)*(d-c)};
// ---------- renderer
const R=new T.WebGLRenderer({canvas:$('view'),antialias:true,powerPreference:'high-performance'});
R.outputColorSpace=T.SRGBColorSpace;R.toneMapping=T.ACESFilmicToneMapping;R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;
let pr=Math.min(devicePixelRatio||1,1.6);
const S=new T.Scene,cam=new T.PerspectiveCamera(62,1,.15,5000);
const sun=new T.DirectionalLight(0xffffff,3),hemi=new T.HemisphereLight(0xbcd8ff,0x8a6040,1.3);S.add(sun,sun.target,hemi);
sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);sun.shadow.bias=-.0006;sun.shadow.normalBias=.06;{const c=sun.shadow.camera;c.left=c.bottom=-85;c.right=c.top=85;c.near=1;c.far=420}
S.fog=new T.Fog(0xd8e2e4,160,1150);
const skyU={a:{value:new T.Color},b:{value:new T.Color},s:{value:new T.Vector3},g:{value:new T.Color}};
const sky=new T.Mesh(new T.SphereGeometry(4000,32,16),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,fog:false,uniforms:skyU,vertexShader:'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:`uniform vec3 a,b,s,g;varying vec3 d;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void main(){vec3 q=normalize(d);float t=pow(clamp(q.y,0.,1.),.55);vec3 c=mix(b,a,t);vec2 p=q.xz/(q.y+.18)*1.6;float f=n(p)*.5+n(p*2.1)*.27+n(p*4.3)*.15+n(p*9.)*.08;c=mix(c,mix(b,vec3(1.),.65),smoothstep(.52,.78,f)*smoothstep(.02,.25,q.y)*.8);float m=max(dot(q,s),0.);c+=g*(pow(m,900.)*6.+pow(m,12.)*.28);gl_FragColor=vec4(c,1.);
#include <colorspace_fragment>
}`}));sky.renderOrder=-1;S.add(sky);
const TIMES=[['Morning',[-.75,.62,.3],0xffe6bf,2.9,0x4d8fd0,0xcfdde0,2.1],['Noon',[.35,1,.35],0xfff6e4,3.4,0x3f86d2,0xc9dbe2,2.2],['Evening',[.9,.27,-.2],0xffb06a,2.7,0x5b7db4,0xf0c597,2.1],['Night',[-.4,.8,-.5],0x9db6ff,.9,0x0b1630,0x1d2c48,1.7]];
let ti=0;const sd=new T.Vector3;
const night=[],LU={uNight:{value:0},uL:{value:Array.from({length:8},()=>new T.Vector3(0,-999,0))}},hills=Scenery.hills(S);
function setTime(i){ti=i;LU.uNight.value=i==3?1:i==2?.35:0;for(const f of night)f(i>1);const t=TIMES[i];sd.set(...t[1]).normalize();sun.color.set(t[2]);sun.intensity=t[3];skyU.a.value.set(t[4]);skyU.b.value.set(t[5]);skyU.g.value.set(t[2]).multiplyScalar(i==3?.35:1);skyU.s.value.copy(sd);S.fog.color.set(t[5]);hills.colour(S.fog.color,i==3);hemi.intensity=t[6];hemi.color.set(i==3?0x5f78b8:0xdfe8f4);$('time').textContent=TIMES[(i+1)%4][0]}
// ---------- painted textures
const tex=(c,rep=true)=>{const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;if(rep)t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=8;return t};
const grain=(g,w,h,a)=>{const d=g.getImageData(0,0,w,h);for(let i=0;i<d.data.length;i+=4){const n=(rnd()-.5)*a;d.data[i]+=n;d.data[i+1]+=n;d.data[i+2]+=n}g.putImageData(d,0,0)};
// A window with a real frame, glass that is darker at the top, curtains, glass louvres or burglary bars
// [x, y, w, h] in the 512 px picture. The Android app cuts the same rectangles 15 cm into the wall, see WIN in tools/export_android.js
function facade(kind){const[c,g]=cv(512),r=(k,x,y,w,h)=>{g.fillStyle=k;g.fillRect(x,y,w,h)},lg=(x0,y0,x1,y1,...k)=>{const q=g.createLinearGradient(x0,y0,x1,y1);k.forEach((v,i)=>q.addColorStop(i/(k.length-1),v));return q};
 const wall=(k,blot=1)=>{r(k,0,0,512,512);if(blot)for(let i=0;i<26;i++){const x=rnd()*512,y=rnd()*512,R=30+rnd()*90,q=g.createRadialGradient(x,y,0,x,y,R),d=rnd()<.55?'90,64,40':'255,255,255';q.addColorStop(0,`rgba(${d},.055)`);q.addColorStop(1,`rgba(${d},0)`);g.fillStyle=q;g.fillRect(x-R,y-R,2*R,2*R)}};
 const win=(x,y,w,h,{n=2,m=1,fr='#e9e6dc',fw=7,lou=0,bars=0,cur=.35,top=0,sill=1,glass=['#161f25','#2b3b44','#40545e']}={})=>{
  r('rgba(40,28,18,.20)',x-7,y-6,w+16,h+18);r(lg(x,y,x+w*.35,y+h,...glass),x,y,w,h);
  const cw=w/n;for(let i=0;i<n;i++){const X=x+i*cw;
   if(!lou&&rnd()<cur*2){const l=rnd()<.5,q=cw*(.28+rnd()*.3),k=['#6e6a58','#6d5145','#55655f','#74706a'][rnd()*4|0],a=l?X:X+cw-q;r(k,a,y,q,h);for(let v=a+3;v<a+q-2;v+=9)r('rgba(0,0,0,.28)',v,y,4,h)}
   if(lou)for(let k=y+3;k<y+h-6;k+=17){r(lg(0,k,0,k+13,'#7f9396','#3d4c51'),X+3,k,cw-6,11);r('#10171a',X+3,k+11,cw-6,5)}
   else{g.fillStyle='rgba(190,215,225,.10)';g.beginPath();g.moveTo(X+cw*.55,y);g.lineTo(X+cw*.85,y);g.lineTo(X+cw*.35,y+h);g.lineTo(X+cw*.05,y+h);g.fill()}}
  if(top){r(lg(0,y,0,y+top,'#51666e','#2c3b42'),x,y,w,top);r(fr,x,y+top-fw/2,w,fw)}
  r('rgba(0,0,0,.42)',x,y,w,11);r('rgba(0,0,0,.25)',x,y,9,h);
  const bar=(X,Y,W,H)=>{r('rgba(0,0,0,.45)',X+2,Y+2,W,H);r(fr,X,Y,W,H);r('rgba(255,255,255,.4)',X,Y,W>H?W:2,W>H?2:H)};
  if(bars)for(let k=x+16;k<x+w-6;k+=19)r('#85868a',k,y,3,h);if(bars)for(const k of[.3,.7])r('#6d6e72',x,y+h*k,w,3);
  for(let i=0;i<=n;i++)bar(x+Math.min(w-fw,Math.max(0,i*cw-fw/2)),y,fw,h);for(let i=0;i<=m;i++)bar(x,y+Math.min(h-fw,Math.max(0,i*h/m-fw/2)),w,fw);
  if(sill){r('#f1ede2',x-14,y+h,w+28,13);r('rgba(255,255,255,.6)',x-14,y+h,w+28,3);r(lg(0,y+h+13,0,y+h+34,'rgba(50,34,20,.38)','rgba(50,34,20,0)'),x-14,y+h+13,w+28,21)}};
 const door=(x,y,w,h,k='#5a3822',vent=40)=>{r('rgba(40,28,18,.25)',x-9,y-7,w+18,h+7);r('#d9d2c2',x-6,y-5,w+12,h+5);if(vent){r('#1c2428',x,y,w,vent);for(let v=y+4;v<y+vent-4;v+=11)r('#5f6d70',x+3,v,w-6,5)}r(k,x,y+vent,w,h-vent);r('rgba(0,0,0,.35)',x,y,w,8);const pw=w/2-14;for(const a of[x+9,x+w/2+5])for(const[q,H]of[[.08,.36],[.5,.42]]){const Y=y+vent+(h-vent)*q,HH=(h-vent)*H;r('rgba(0,0,0,.3)',a,Y,pw,HH);r('rgba(255,230,200,.10)',a+3,Y+3,pw-3,HH-3)}r('#c9b26a',x+w-14,y+vent+(h-vent)*.47,6,14)};
 const slab=(k='#e2ddd0',h=26)=>{r(k,0,0,512,h);r('rgba(255,255,255,.35)',0,0,512,3);r(lg(0,h,0,h+30,'rgba(45,30,18,.36)','rgba(45,30,18,0)'),0,h,512,30)};
 const pil=(k,x,w)=>{r(k,x,0,w,512);r('rgba(255,255,255,.35)',x,0,3,512);r(lg(x+w,0,x+w+16,0,'rgba(45,30,18,.34)','rgba(45,30,18,0)'),x+w,0,16,512)};
 wall('#f4f2ec');
 if(kind=='rail'){wall('#d3ccbd');r(lg(0,0,0,190,'rgba(30,22,16,.5)','rgba(30,22,16,0)'),0,0,512,190);win(52,150,210,170,{n:3,lou:1,fw:8});door(318,128,118,384);pil('#ece7da',0,26);pil('#ece7da',486,26)}
 else if(kind=='lib'){wall('#ecd9a4');slab('#d8c48e');for(const x of[60,290])win(x,130,162,230,{n:2,m:2,fr:'#f4f1e8',cur:.15})}
 else if(kind=='admin'){wall('#f3f3ef');r('#dcd9ce',100,120,312,212);win(112,132,288,188,{n:3,m:2,fr:'#d9cfae',cur:.4});r('#dfddd4',0,350,512,10)}
 else if(kind=='ias'){wall('#f2efe6');slab('#e3c98c',70);for(const x of[60,280])win(x,160,162,150,{n:2,m:3,fr:'#fbfaf5'});pil('#e3c98c',236,34)}
 else if(kind=='arts'){wall('#b0694e');slab('#c07c5f',64);r('#2b201d',40,84,432,300);pil('#b0694e',236,40);for(const x of[52,288])win(x,110,172,258,{n:2,m:2,top:60,fr:'#8c8478',cur:.6,sill:0});r('#c07c5f',0,384,512,52);r('rgba(255,235,215,.25)',0,384,512,4)}
 else if(kind=='pharm'){r('#b6a67e',0,0,512,512);r('#1d2123',70,80,372,300);for(const[k,l,o]of[['rgba(0,0,0,.55)',13,4],['#efe6c4',10,0]]){g.strokeStyle=k;g.lineWidth=l;for(let y=0;y<5;y++)for(let x=0;x<5;x++){const cx=104+x*78+o,cy=112+y*62+o;g.beginPath();for(let i=0;i<6;i++)g[i?'lineTo':'moveTo'](cx+Math.cos(i*PI/3)*38,cy+Math.sin(i*PI/3)*34);g.closePath();g.stroke()}}g.lineWidth=16;g.strokeRect(70,80,372,300)}
 else if(kind=='pharm0'){r('#b6a67e',0,0,512,512);for(const x of[90,300])for(const y of[70,190,310])for(const d of[0,70])win(x+d,y,42,90,{n:1,fr:'#efe6c4',fw:5,cur:0})}
 else if(kind=='louvre'){wall('#eadfc4');slab('#d8c9a6',40);for(const x of[58,274])win(x,92,184,236,{n:3,lou:1,fr:'#4b3526'});pil('#f2e9d2',0,44);pil('#f2e9d2',470,42)}
 else if(kind=='hostel'){wall('#f2efe6');slab('#e4dfd2',30);win(70,116,372,214,{n:4,m:1,top:58,fr:'#cfcabd',fw:9,cur:.5});pil('#fffdf6',0,40);pil('#fffdf6',472,40);r('rgba(255,255,255,.5)',40,420,432,3);r('rgba(60,40,25,.22)',40,423,432,5)}
 else if(kind=='eng'){wall('#eadfbe');r(lg(0,0,0,170,'rgba(35,25,16,.45)','rgba(35,25,16,0)'),0,0,512,170);win(36,110,282,206,{n:5,m:3,top:44,fr:'#3b3f42',fw:6,cur:.25});door(372,96,104,416,'#4a2f20',56);pil('#efe6cb',0,20);pil('#efe6cb',340,14)}
 else if(kind=='fins'){wall('#efece2');slab('#dcd8cc',44);r('#c4bfb3',70,70,372,330);win(92,92,328,250,{n:4,m:3,fr:'#5a3d28',cur:.4});r('#efece2',92,358,328,50);r('#9fa3a3',330,360,72,42);r('#6d7272',344,368,40,28)}
 else if(kind=='gs'){r('#0c6844',0,0,512,512);r(lg(0,0,512,0,'rgba(255,255,255,.07)','rgba(0,0,0,.08)'),0,0,512,512);r('#e9e4d6',46,96,420,170);win(56,106,400,150,{n:4,fr:'#e9e4d6',sill:0,cur:.4});r('#0a5638',30,270,452,8);r('#dcdcd8',300,330,110,70);r('#8b8d8c',312,342,60,46);pil('#efe3c6',0,30);pil('#efe3c6',482,30)}
 else if(kind=='grille'){r('#e9e2d0',0,0,512,512);for(let y=0;y<3;y++)for(let x=0;x<12;x++){const X=x*42.67+4,Y=y*150+36,W=34,H=132;r('#38312a',X,Y,W,H);g.fillStyle='#e2dbc8';g.beginPath();g.moveTo(X+W/2,Y+16);g.lineTo(X+W-5,Y+H/2);g.lineTo(X+W/2,Y+H-16);g.lineTo(X+5,Y+H/2);g.fill();r('#2c2620',X+W/2-5,Y+H/2-20,10,40)}}
 else if(kind=='brick'){r('#97806a',0,0,512,512);for(let y=0;y<24;y++)for(let x=-1;x<8;x++){const X=x*64+(y%2)*32,l=.8+rnd()*.32;g.fillStyle=`rgb(${146*l|0},${84*l|0},${56*l|0})`;for(const o of[0,512])g.fillRect(X+2+o,y*21.33+2,60,17.5)}}
 else if(kind=='lattice'){r('#f2f2ee',0,0,512,512);for(let y=0;y<10;y++)for(let x=0;x<10;x++){const X=x*51.2+25.6,Y=y*51.2+25.6,q=(x+y)%2;r('#4c5254',X-(q?19:9),Y-(q?9:19),q?38:18,q?18:38)}}
 // Christ Church Chapel: white wall with panes of blue, green and yellow glass between two thin slabs, seen in a 2023 Commons photo
 else if(kind=='chapel'){wall('#f0eee8');for(const x of[40,282]){r('#d9d6cd',x-10,100,210,270);for(let j=0;j<5;j++)for(let i=0;i<3;i++){const k=['#1d2f63','#27488a','#2c6a3c','#8a7a1f','#1b2226','#1b2226','#22343f'][rnd()*7|0];r(lg(0,110+j*50,0,158+j*50,k,'#12181b'),x+i*63.3+3,110+j*50+2,57,46)}r('rgba(0,0,0,.35)',x,110,190,8)}for(const y of[84,366]){r('#fbfaf6',0,y,512,16);r(lg(0,y+16,0,y+40,'rgba(45,30,18,.34)','rgba(45,30,18,0)'),0,y+16,512,24)}pil('#f8f6f0',244,24)}
 else if(kind=='stone'){r('#cfc5b2',0,0,512,512);const P=Array.from({length:64},(_,i)=>[(i%8+.2+rnd()*.6)*64,((i>>3)+.2+rnd()*.6)*64,rnd()]),d=g.getImageData(0,0,512,512);for(let y=0;y<512;y++)for(let x=0;x<512;x++){let a=1e9,b=1e9,n=0;for(let i=0;i<64;i++){let u=Math.abs(P[i][0]-x),v=Math.abs(P[i][1]-y);u=Math.min(u,512-u);v=Math.min(v,512-v);const e=Math.sqrt(u*u+v*v);if(e<a){b=a;a=e;n=P[i][2]}else if(e<b)b=e}if(b-a>7){const l=.72+n*.5-(b-a<12?.16:0),j=(y*512+x)*4;d.data[j]=128*l;d.data[j+1]=(98+n*12)*l;d.data[j+2]=(76+n*18)*l}}g.putImageData(d,0,0)}
 else if(kind=='hedge'){r('#22361a',0,0,512,512);for(let i=0;i<5200;i++){const f=i/5200,x=rnd()*512,y=rnd()*512,l=.35+f*.55+rnd()*.25;g.fillStyle=`rgb(${105*l|0},${142*l|0},${52*l|0})`;for(const ox of[-512,0,512])for(const oy of[-512,0,512]){if(x+ox<-14||x+ox>526||y+oy<-14||y+oy>526)continue;g.beginPath();g.ellipse(x+ox,y+oy,9,4.5,x*7+y,0,7);g.fill()}}}
 else if(Landmarks.paint[kind])Landmarks.paint[kind]({g,wall,win,door,r,lg,pil});
 else{slab();if(kind=='w2')win(128,146,256,212,{n:2,m:1,fr:'#f3f2ee',fw:10,bars:1,cur:.7});else win(128,146,256,212,{n:3,lou:1,fr:'#ece8dc'})}
 if(!/brick|lattice|grille|hedge/.test(kind))grain(g,512,512,9);return tex(c)}
const roofT=(()=>{const[c,g]=cv(128);for(let x=0;x<128;x+=16){const q=g.createLinearGradient(x,0,x+16,0);q.addColorStop(0,'#bdbdbd');q.addColorStop(.45,'#fff');q.addColorStop(1,'#a6a6a6');g.fillStyle=q;g.fillRect(x,0,16,128)}g.fillStyle='rgba(60,40,30,.25)';g.fillRect(0,0,128,3);grain(g,128,128,16);return tex(c)})();
const noise=(()=>{const[c,g]=cv(256);g.fillStyle='#808080';g.fillRect(0,0,256,256);for(const[n,s,a]of[[500,26,.1],[1800,8,.16],[6000,2.4,.26]])for(let i=0;i<n;i++){g.fillStyle=rnd()<.5?`rgba(0,0,0,${a})`:`rgba(255,255,255,${a})`;const x=rnd()*256,y=rnd()*256,r=s*rnd();for(const dx of[-256,0,256])for(const dy of[-256,0,256]){if(x+dx<-s||x+dx>256+s||y+dy<-s||y+dy>256+s)continue;g.beginPath();g.arc(x+dx,y+dy,r,0,7);g.fill()}}const t=tex(c);t.colorSpace=T.NoColorSpace;return t})();
const leafT=(()=>{const[c,g]=cv(256);for(let i=0;i<330;i++){const a=rnd()*7,r=Math.sqrt(rnd())*104,x=128+Math.cos(a)*r,y=128+Math.sin(a)*r,l=105+rnd()*150|0;g.save();g.translate(x,y);g.rotate(rnd()*7);g.fillStyle=`rgb(${l*.82|0},${l},${l*.6|0})`;g.beginPath();g.ellipse(0,0,8+rnd()*8,4+rnd()*3,0,0,7);g.fill();g.restore()}g.fillStyle='#fff';g.fillRect(0,0,12,12);const t=tex(c,false);return t})();
// street lamps light nearby surfaces after dark, and some windows glow
const GLOW=`#include <emissivemap_fragment>
if(uNight>0.){float gl=0.;for(int i=0;i<8;i++){vec3 q=vWp-uL[i];float e=dot(q.xz,q.xz);gl+=exp(-e*.012)*step(q.y,1.);}totalEmissiveRadiance+=diffuseColor.rgb*vec3(1.,.72,.38)*min(gl,1.4)*uNight*1.5;}`;
const lampV=s=>{s.uniforms.uNight=LU.uNight;s.uniforms.uL=LU.uL;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nuniform float uNight;uniform vec3 uL[8];')};
const glow=(m,win)=>{m.onBeforeCompile=s=>{lampV(s);s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vWp;').replace('#include <project_vertex>','#include <project_vertex>\n{vec4 wq=vec4(transformed,1.);\n#ifdef USE_INSTANCING\nwq=instanceMatrix*wq;\n#endif\nvWp=(modelMatrix*wq).xyz;}');
 s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vWp;').replace('#include <emissivemap_fragment>',GLOW+(win?`\nif(uNight>0.){vec2 id=floor(vMapUv),f=fract(vMapUv);float on=step(${win[4]||.6},fract(sin(dot(id,vec2(12.99,78.23)))*43758.55));vec2 a=step(vec2(${win[0].toFixed(3)},${win[1].toFixed(3)}),f)*step(f,vec2(${win[2].toFixed(3)},${win[3].toFixed(3)}));totalEmissiveRadiance+=vec3(1.,.7,.33)*(.18+diffuseColor.g*1.1)*on*a.x*a.y*uNight;}`:''))};m.customProgramCacheKey=()=>'glow'+(win||'');return m};
const detail=(m,k=1)=>{m.customProgramCacheKey=()=>'detail'+k;m.onBeforeCompile=s=>{lampV(s);s.uniforms.uN={value:noise};s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vWp;').replace('#include <begin_vertex>','#include <begin_vertex>\nvWp=(modelMatrix*vec4(transformed,1.)).xyz;');s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vWp;uniform sampler2D uN;').replace('#include <map_fragment>',`#include <map_fragment>\nfloat nn=texture2D(uN,vWp.xz*.33).r+texture2D(uN,vWp.xz*.071).r+texture2D(uN,vWp.xz*.013).r-1.5;diffuseColor.rgb*=1.+nn*${(k*.95).toFixed(2)};`).replace('#include <emissivemap_fragment>',GLOW)};return m};
const LM=o=>new T.MeshLambertMaterial(o);
const actors=await Actors.load(R,glow,night);actors.light(()=>[1,1.1,.75,.1][ti]);$('bar').firstChild.style.width='84%';
const M={chapel:LM({map:facade('chapel'),vertexColors:true,side:2}),stone:LM({map:facade('stone'),vertexColors:true,side:2}),hedge:LM({map:facade('hedge'),vertexColors:true,side:2}),hostel:LM({map:facade('hostel'),vertexColors:true,side:2}),eng:LM({map:facade('eng'),vertexColors:true,side:2}),grille:LM({map:facade('grille'),vertexColors:true,side:2}),brick:LM({map:facade('brick'),vertexColors:true,side:2}),lattice:LM({map:facade('lattice'),vertexColors:true,side:2}),louvre:LM({map:facade('louvre'),vertexColors:true,side:2}),fins:LM({map:facade('fins'),vertexColors:true,side:2}),wall:LM({map:facade('w'),vertexColors:true,side:2}),wall2:LM({map:facade('w2'),vertexColors:true,side:2}),rail:LM({map:facade('rail'),vertexColors:true,side:2}),lib:LM({map:facade('lib'),vertexColors:true,side:2}),arts:LM({map:facade('arts'),vertexColors:true,side:2}),pharm:LM({map:facade('pharm'),vertexColors:true,side:2}),pharm0:LM({map:facade('pharm0'),vertexColors:true,side:2}),admin:LM({map:facade('admin'),vertexColors:true,side:2}),ias:LM({map:facade('ias'),vertexColors:true,side:2}),gs:LM({map:facade('gs'),vertexColors:true,side:2}),roof:LM({map:roofT,vertexColors:true,side:2}),flat:LM({vertexColors:true,side:2}),kerb:LM({vertexColors:true})};
for(const k of Landmarks.kinds){M[k]=LM({map:facade(k),vertexColors:true,side:2});const g=Landmarks.glass[k][0];glow(M[k],g?[g[0]/512,1-(g[1]+g[3])/512,(g[0]+g[2])/512,1-g[1]/512,.7]:0)}
for(const[k,w]of Object.entries({chapel:[.078,.297,.922,.785],stone:0,hedge:0,hostel:[.137,.36,.863,.773],eng:[.07,.383,.62,.785],grille:0,brick:0,lattice:0,louvre:[.12,.36,.9,.82],fins:[.18,.33,.82,.82],wall:[.25,.3,.75,.715],wall2:[.25,.3,.75,.715],rail:[.1,.375,.51,.707],lib:[.117,.297,.88,.746,.45],admin:[.22,.375,.78,.742],arts:[.1,.27,.9,.785],roof:0,flat:0,kerb:0,pharm:0,pharm0:0,ias:0,gs:0}))glow(M[k],w);
// ---------- geometry collector, one set per 260 m square so that hidden parts are skipped
const CS=260,cells=new Map;
const K=c=>c.map?c:(c=>[c.r,c.g,c.b])(new T.Color(c));const kc={};const col=h=>kc[h]||(kc[h]=K(h));
function buf(m,x,y){const k=m+Math.floor(x/CS)+'_'+Math.floor(y/CS);let b=cells.get(k);if(!b)cells.set(k,b={m,p:[],n:[],u:[],c:[]});return b}
// points are [x,y,height]
function tri(b,a,c,d,ua,uc,ud,k){const e=[c[0]-a[0],c[1]-a[1],c[2]-a[2]],f=[d[0]-a[0],d[1]-a[1],d[2]-a[2]];let nx=e[1]*f[2]-e[2]*f[1],ny=e[2]*f[0]-e[0]*f[2],nz=e[0]*f[1]-e[1]*f[0];const l=Math.hypot(nx,ny,nz)||1;for(const[p,u]of[[a,ua],[c,uc],[d,ud]]){b.p.push(p[0],p[2],-p[1]);b.n.push(nx/l,nz/l,-ny/l);b.u.push(u[0],u[1]);b.c.push(...k)}}
const O=[0,0];
function quad(b,p,q,r,s,k,uv){const[a,c,d,e]=uv||[O,O,O,O];tri(b,p,q,r,a,c,d,k);tri(b,p,r,s,a,d,e,k)}
function cap(b,rings,z,k){const v=rings.map(r=>r.map(p=>new T.Vector2(p[0],p[1]))),all=rings.flat();for(const t of T.ShapeUtils.triangulateShape(v[0],v.slice(1))){const[p,q,r]=t.map(i=>[...all[i],z]);tri(b,p,q,r,O,O,O,k)}}
function box(b,cx,cy,z0,z1,l,w,a,k){const c=Math.cos(a),s=Math.sin(a),P=[[-1,-1],[1,-1],[1,1],[-1,1]].map(([u,v])=>[cx+u*l/2*c-v*w/2*s,cy+u*l/2*s+v*w/2*c]);for(let i=0;i<4;i++){const p=P[i],q=P[(i+1)%4];quad(b,[...p,z0],[...q,z0],[...q,z1],[...p,z1],k)}quad(b,...P.map(p=>[...p,z1]),k);return P}
// ---------- collisions
const CG=20,grid=new Map,polys=new Map,cell=(x,y)=>Math.floor(x/CG)*10007+Math.floor(y/CG);
const put=(m,k,v)=>{const a=m.get(k);a?a.push(v):m.set(k,[v])};
// h: how high a low wall stands, so that the player can go over it
function seg(a,b,keep,h){const wall=[a[0],a[1],b[0],b[1]];if(h)wall.h=h;keep?.push(wall);const n=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])/8)+1,seen=new Set;for(let i=0;i<=n;i++){const k=cell(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n);if(!seen.has(k)){seen.add(k);put(grid,k,wall)}}}
const ringSeg=r=>r.forEach((p,i)=>seg(p,r[(i+1)%r.length]));
const inside=(r,x,y)=>{let c=false;for(let i=0,j=r.length-1;i<r.length;j=i++){const[a,b]=r[i],[d,e]=r[j];if(b>y!=e>y&&x<(d-a)*(y-b)/(e-b)+a)c=!c}return c};
function addPoly(o){let a=1e9,b=1e9,c=-1e9,d=-1e9;for(const[x,y]of o.r){a=Math.min(a,x);b=Math.min(b,y);c=Math.max(c,x);d=Math.max(d,y)}for(let i=Math.floor(a/CG);i<=Math.floor(c/CG);i++)for(let j=Math.floor(b/CG);j<=Math.floor(d/CG);j++)put(polys,i*10007+j,o)}
const at=(x,y)=>{for(const o of polys.get(cell(x,y))||[])if(inside(o.r,x,y)&&!o.h.some(h=>inside(h,x,y)))return o};
// ---------- buildings
const RC=[0xc9c2b2,0x85888a,0x93583c,0xb0432e,0x3f77b4,0x6fa896],WC=[0xf0dfb4,0xf2eee2,0xe3c48c,0xdfe3d2,0xeacfae];
const list=[];let bi=0;
function wings(ks,top,rc,cx,cy,h1){const b=buf('roof',cx,cy);for(const[x,y,l0,w0,a]of ks){const ov=w0<4?.25:.65,l=l0+2*ov,w=w0+2*ov,t=w0<14?.44:w0<24?.3:.19,h=Math.min(w/2*t,4.6),hip=Math.min(l/2-.05,w/2*(h1?.95:.25)),c=Math.cos(a),s=Math.sin(a),P=(u,v,z)=>[x+u*c-v*s,y+u*s+v*c,z],e=top-.1,A=P(-l/2,-w/2,e),B=P(l/2,-w/2,e),C=P(l/2,w/2,e),E=P(-l/2,w/2,e),r1=P(-l/2+hip,0,e+h),r2=P(l/2-hip,0,e+h),sl=w/4;
 quad(b,A,B,r2,r1,rc,[[0,0],[l,0],[l-hip,sl],[hip,sl]]);quad(b,C,E,r1,r2,rc,[[0,0],[l,0],[l-hip,sl],[hip,sl]]);tri(b,B,C,r2,[0,0],[w,0],[w/2,sl],rc);tri(b,E,A,r1,[0,0],[w,0],[w/2,sl],rc);
 const f=buf('flat',cx,cy),q=col(0xd9d2c0);for(const[p,r]of[[A,B],[B,C],[C,E],[E,A]])quad(f,[p[0],p[1],e-.24],[r[0],r[1],e-.24],r,p,q);quad(f,...[A,B,C,E].map(p=>[p[0],p[1],e-.24]),col(0xbfb8a6))}}
// details copied from ground photos: sun-shade grid, concrete fins, sloping canopy
function dress(k,F,a,c,L,zb,z0,top,PL,FH,lv,front){const ux=(c[0]-a[0])/L,uy=(c[1]-a[1])/L,an=Math.atan2(uy,ux),at2=(s,o)=>[a[0]+ux*s+uy*o,a[1]+uy*s-ux*o],m=at2(L/2,0),bar=(o,z,h,d,q,x=0)=>{const p=at2(L/2,o);box(F,p[0],p[1],z,z+h,L+x,d,an,q)},posts=(st,o,w,d,z,q)=>{const n=Math.max(1,Math.round(L/st));for(let i=0;i<=n;i++){const p=at2(L*i/n,o);box(F,p[0],p[1],zb,z,w,d,an,q)}};
 if(k=='lib'){const q=col(0x1f63a8);posts(3.6,1.25,.16,.32,top+.35,q);for(let f=0;f<lv;f++)for(const h of[.75,1.5,2.95])bar(1.25,z0+PL+f*FH+h,.09,h>2?.5:.3,q,2.4);bar(1.0,top+.1,.35,1.9,q,2.6);bar(.1,zb,z0+PL-zb,.2,col(0xc9b98d))}
 else if(k=='arts'){const q=col(0xb0684c);posts(4.6,.75,.5,1.5,top,q);for(let f=1;f<=lv;f++)bar(.35,z0+PL+f*FH-.5,.35,.7,col(0xbf7a5c));const p=[at2(-2.4,.2),at2(L+2.4,.2),at2(L+3,3.2),at2(-3,3.2)],h=[top-.1,top-.1,top+1.1,top+1.1];quad(F,...p.map((v,i)=>[...v,h[i]]),col(0xb9a48f));quad(F,...p.map((v,i)=>[...v,h[i]+.25]),col(0xc7b7a4));quad(F,[...p[3],h[3]],[...p[2],h[2]],[...p[2],h[2]+.25],[...p[3],h[3]+.25],col(0xb0684c))}
 else if(k=='pharm'){posts(5.4,.45,.6,.9,top,col(0x7f4a35));bar(.5,top-.15,.5,1.1,col(0x3f77b4),1);bar(.2,z0+PL+FH-.2,.3,.4,col(0x7f4a35))}
 else if(k=='admin'){const w=col(0xf4f4f0),q=col(0xe6dfc6);posts(4.4,.75,.35,1.5,top-.6,q);bar(.8,top-1.1,1.9,1.7,w,1.6);bar(.55,z0+PL+FH-.5,.7,1.1,w);bar(.1,zb,z0+PL-zb,.2,w)}
 else if(k=='louvre'){const q=col(0xf0e6cd);posts(3.62,.18,.42,.42,top-.1,q);for(let f=1;f<=lv;f++)bar(.2,z0+PL+f*FH-.3,.34,.46,q);bar(.1,zb,z0+PL-zb,.24,col(0xb9805a))}
 else if(k=='hostel'){const q=col(0xf6f1e2);posts(3.6,.14,.4,.32,top-.1,q);for(let f=1;f<=lv;f++)bar(.16,z0+PL+f*FH-.2,.24,.36,q);bar(.1,zb,z0+PL-zb,.24,col(0xb99c7e))}
 // Civil Engineering, from a 2020 photo: ribbed sheets sloping out between the floors, a tall ribbed band on short posts at the roof, red dwarf wall round the ground-floor passage
 else if(k=='eng'){const q=col(0xefe6cb),R=buf('roof',m[0],m[1]),sh=col(0xd9d2bd),oc=col(0xd9a562),sheet=(o1,h1,o2,h2,sh1=sh)=>quad(R,[...at2(0,o1),h1],[...at2(L,o1),h1],[...at2(L,o2),h2],[...at2(0,o2),h2],sh1,[[0,0],[L*1.6,0],[L*1.6,1],[0,1]]);
  for(let f=1;f<lv;f++){const h=z0+PL+f*FH;if(front){sheet(.02,h+1.12,1.95,h+.15,oc);sheet(1.95,h+.15,2,h-.5,oc);for(const s of[0,L])tri(F,[...at2(s,.02),h+1.12],[...at2(s,1.95),h+.15],[...at2(s,.02),h+.15],O,O,O,oc);bar(1.0,h-.12,.1,1.9,q)}else bar(.2,h-.2,.3,.42,q)}
  sheet(.75,top+1.35,.8,top-.35);posts(3.6,.5,.2,.3,top+.2,q);bar(.4,top-.45,.14,.8,q);bar(.1,zb,z0+PL-zb,.2,col(0x8e4630));
  if(front){posts(7.2,1.8,.3,.3,top-FH*(lv-1)+.1,q);const red=col(0x9c4a30),g=[...(L<26?[L/2]:[L*.2,L/2,L*.8])].flatMap(d=>[d-1.6,d+1.6]),e=[0,...g,L];const fl=[at2(0,0),at2(L,0),at2(L,2.3),at2(0,2.3)];quad(F,...fl.map(v=>[...v,z0+PL-.03]),col(0xb8ab97));for(let i=0;i<e.length;i+=2){const u=e[i],v=e[i+1],p=at2(u,2.3),t=at2(v,2.3),n=at2((u+v)/2,2.3);box(F,n[0],n[1],zb-.4,z0+PL+.85,v-u,.22,an,red);box(F,n[0],n[1],z0+PL+.85,z0+PL+.93,v-u,.32,an,q);seg(p,t,null,z0+PL+.93-hz(...n))}}}
 else if(k=='fins'){const q=col(0xf4f2ea),n=Math.max(1,Math.round(L/3.62));for(let i=0;i<=n;i++){const s=L*i/n;for(const[h,g,o,d]of[[zb,z0+PL+lv*FH*.42,.3,.62],[z0+PL+lv*FH*.42,z0+PL+lv*FH*.56,.4,.85],[z0+PL+lv*FH*.56,z0+PL+lv*FH*.8,.35,.7],[z0+PL+lv*FH*.8,top,.55,1.15]]){const p=at2(s,o);box(F,p[0],p[1],h,g,.36,d,an,q)}}for(let f=1;f<=lv;f++)bar(.4,z0+PL+f*FH-.35,.5,f==lv?1.2:.75,q);bar(.7,top-.1,.42,1.5,col(0xe6dcc3),1);bar(.16,zb,z0+PL-zb+.35,.34,col(0x5b3a2c))}
 else if(k=='chapel'){const q=col(0xf6f4ee);for(let f=0;f<lv;f++)for(const h of[.93,2.72])bar(.32,z0+PL+f*FH-.45+h,.09,.6,q,.3);bar(.12,top-.2,.3,.5,q,.4);const R=buf('stone',m[0],m[1]),H=PL+FH-.3,w=Math.min(5,L/4);for(const s of[0,L-w])quad(R,[...at2(s,.14),zb],[...at2(s+w,.14),zb],[...at2(s+w,.14),z0+H],[...at2(s,.14),z0+H],col(0xffffff),[[0,0],[w/2,0],[w/2,2],[0,2]])}
 else if(k=='ias'){const q=col(0xe3c98c);for(let f=1;f<=lv;f++)bar(.6,z0+PL+f*FH-.35,.7,1.2,q,.6);bar(.7,top-.2,1.1,1.5,q,.8)}
 else if(Landmarks.dress[k])Landmarks.dress[k]({F,a,c,L,zb,z0,top,PL,FH,lv,front,at2,an,m,bar,posts,buf,box,quad,seg,col});
 else{posts(3.6,.15,.35,.4,top,col(0xefe3c6));bar(.25,top-.3,1.1,.6,col(0xefe3c6),.6);bar(.1,zb,z0+PL-zb,.2,col(0xefe3c6))}}
const spell=n=>n&&n.replace('Vertinary','Veterinary').replace('Carpintery','Carpentry').replace('Resturant','Restaurant').replace('ofUNN','of UNN').replace('Loius','Louis').replace('Nkurumah','Nkrumah').replace(/^./,c=>c.toUpperCase());
// hostels matched to captioned photos on studentship.com.ng (looked at, not copied): [floors, floors seen in a photo, facade, roof, wall]
// The sloping sheets of the 'eng' walls: signboard photo by Ucheoma Tochukwu on vicilook.com, 2020 (looked at, not copied). Engineering and the Abuja building are in landmarks.js.
const PHOTO={B0975:[3,2,'hostel',2,0xf3e6c4],B0865:[2,2,'hostel',0,0xf7f0dc],B0920:[4,0,'',0,0xe9c877],B0896:[2,2,'chapel',0],...Landmarks.photo};
for(const row of D.b){let[id,name0,cat,lv,known,rf,fr,hs,ks,cone,area,sty]=row;const name=spell(name0),seen=PHOTO[id];
 if(seen){lv=seen[0];known=seen[1]||known;sty=seen[2]||sty;rf=seen[3]}
 // white blocks with rounded concrete fins stand on the main road in open photos. Which buildings they are is not known, so this choice is a GUESS.
 else if(!sty&&lv==2&&name0&&area>450&&!/hostel|hall|house|shop|church|chapel|bank/i.test(name0))sty='fins';
 const r=pts(fr),holes=hs.map(pts),n=r.length,cx=r.reduce((a,p)=>a+p[0],0)/n,cy=r.reduce((a,p)=>a+p[1],0)/n,zs=r.map(p=>hz(...p)),z0=Math.max(...zs),zb=Math.min(...zs)-.7,own=Landmarks.own[id],o={id,name,cat,lv,known,area,r,h:holes,x:cx,y:cy};list.push(o);bi++;
 const F=buf('flat',cx,cy),kind=D.cats[cat];
 if(kind=='amphitheatre'){o.stand=1;amphi(o);continue}
 if(kind=='unfinished'){ // room walls standing, no roof yet
  const k=col(0xb9ab96),H=2.7,wl=(a,b)=>{const L=Math.hypot(b[0]-a[0],b[1]-a[1]);if(L>.5)box(F,(a[0]+b[0])/2,(a[1]+b[1])/2,zb,z0+H,L+.23,.23,Math.atan2(b[1]-a[1],b[0]-a[0]),k)};
  const e=Math.hypot(r[1][0]-r[0][0],r[1][1]-r[0][1]),f=Math.hypot(r[2][0]-r[1][0],r[2][1]-r[1][1]),q=e>f?r:[r[1],r[2],r[3],r[0]],L=Math.max(e,f),m=(a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t],N=Math.round(L/3.8);
  for(let i=0;i<4;i++)wl(q[i],q[(i+1)%4]);wl(m(q[0],q[3],.34),m(q[1],q[2],.34));wl(m(q[0],q[3],.66),m(q[1],q[2],.66));
  for(let i=1;i<N;i++){const a=m(q[0],q[1],i/N),b=m(q[3],q[2],i/N);wl(a,m(a,b,.34));wl(m(a,b,.66),b)}
  cap(F,[r],z0+.12,col(0xa98f72));ringSeg(r);addPoly(o);o.H=H;continue}
 if(sty=='shade'){const k=col(0x2f8f86),t=z0+2.5;cap(F,[r],t,k);r.forEach((a,i)=>{const c=r[(i+1)%n];quad(F,[...a,t-.25],[...c,t-.25],[...c,t],[...a,t],k);box(F,a[0],a[1],zb,t,.1,.1,0,col(0xdedede))});o.H=2.5;continue}
 const con=kind=='under construction',small=kind=='small shop or shed',hall=/hall/.test(kind),FH=3.3,PL=.45,H=small?2.7:hall?8:PL+lv*FH+.15,top=z0+H;o.H=H;
 const wc=seen&&seen[4]?col(seen[4]):sty?col(sty=='arts'?0xb0684c:sty=='pharm'?0xb6a67e:sty=='admin'?0xf1f1ec:sty=='fins'?0xf4f2ea:sty=='louvre'?0xeadfc4:sty=='eng'?0xeadfbe:sty=='chapel'?0xf2f0ea:0xefe3c6):con?col(0xb5aa98):small?col([0xd8c8a4,0x9fb4b8,0xc8a583][bi%3]):col(WC[(bi*7+(lv>1?1:0))%5]),rail=lv>=3&&lv<6&&!con,RL=seen&&seen[4]?7:18;
 let big=0,bw;const FE=Landmarks.front[id]??(sty=='eng'&&r.map((a,i)=>{const c=r[(i+1)%n],L=Math.hypot(c[0]-a[0],c[1]-a[1]);return[i,L*(seen[5]&&(c[0]-a[0])/L<.9?0:1)]}).sort((a,b)=>b[1]-a[1])[0][0]);
 for(const ring of Landmarks.bare[id]?[]:[r,...holes])ring.forEach((a,i)=>{const c=ring[(i+1)%ring.length],L=Math.hypot(c[0]-a[0],c[1]-a[1]);if(L<.05)return;
  const nb=L>2.6?Math.max(1,Math.round(L/3.6)):0,v0=-PL/FH,v1=small?.85:hall?2:(H-PL)/FH,u0=(bi*7+i*5)%61,u=nb?[u0,u0+nb]:[.02,.04],fk=sty&&Landmarks.face(id,i,sty),b=buf(fk||(rail&&L>RL?'rail':(bi*13)%5<2&&!con&&!small?'wall2':'wall'),cx,cy),tint=sty=='hostel'?wc:sty?col(0xffffff):wc,eave=!small&&!hall&&(ks.length||cone)?.5:0,vm=v1-eave/FH,dk=tint.map(v=>v*.7);
  quad(F,...[[a,zb],[c,zb],[c,z0],[a,z0]].map(([p,z])=>[p[0]-(c[1]-a[1])/L*.04,p[1]+(c[0]-a[0])/L*.04,z]),sty?wc.map((v,i)=>v*[.7,.6,.5][i]):col(0xa98465));quad(b,[...a,z0],[...c,z0],[...c,top-eave],[...a,top-eave],tint,[[u[0],v0],[u[1],v0],[u[1],vm],[u[0],vm]]);if(eave)quad(b,[...a,top-eave],[...c,top-eave],[...c,top],[...a,top],dk,[[u[0],vm],[u[1],vm],[u[1],v1],[u[0],v1]]);
  // on a steep slope the open side shows a lower floor with windows instead of a tall blank base
  const nd=!sty&&nb&&!small&&!hall&&!con?Math.max(0,Math.floor((z0-Math.max(hz(...a),hz(...c))-.1)/FH)):0;if(nd)quad(b,[...a,z0-nd*FH],[...c,z0-nd*FH],[...c,z0],[...a,z0],tint,[[u[0],v0-nd],[u[1],v0-nd],[u[1],v0],[u[0],v0]]);
  if(sty=='pharm')quad(buf('pharm0',cx,cy),...[[a,z0],[c,z0],[c,z0+PL+FH],[a,z0+PL+FH]].map(([p,z])=>[p[0]+(c[1]-a[1])/L*.05,p[1]-(c[0]-a[0])/L*.05,z]),tint,[[u[0],v0],[u[1],v0],[u[1],1],[u[0],1]]);
  if(sty&&ring==r&&L>5)dress(fk,F,a,c,L,zb,z0,top,PL,FH,lv,i===FE||i===Landmarks.also[id]);
  if(ring==r&&(FE!==false?i===FE:L>big)){big=L;bw=[a,c,L]}
  if(L>3&&!small&&!sty){const ux=(c[0]-a[0])/L,uy=(c[1]-a[1])/L,an=Math.atan2(uy,ux),mx=(a[0]+c[0])/2,my=(a[1]+c[1])/2;
   box(F,mx+uy*.09,my-ux*.09,nd?z0-.15:zb,z0+PL,L+.2,.2,an,col(0xa98465));
   for(let f=1;f<lv;f++){const w=rail&&L>RL?1.1:.4,z=z0+PL+f*FH;box(F,mx+uy*w/2,my-ux*w/2,z-.16,z+.04,L,w,an,con?col(0xa59a88):col(0xe9e2d0));if(rail&&L>RL){const o=1.04,G=[a[0]+uy*o,a[1]-ux*o],H=[c[0]+uy*o,c[1]-ux*o],bb=buf('grille',cx,cy);quad(bb,[...G,z+.04],[...H,z+.04],[...H,z+.95],[...G,z+.95],wc,[[0,0],[nb,0],[nb,1],[0,1]]);box(F,mx+uy*o,my-ux*o,z+.95,z+1.03,L,.2,an,col(0xf1ead8))}}
   if(rail&&L>RL&&!ks.length==0)for(let q=0;q<=L;q+=7.2)box(F,a[0]+ux*q+uy*1,a[1]+uy*q-ux*1,zb,top-.1,.28,.28,an,col(0xf1ead8))}});
 if(big>3)o.front=bw;if(sty=='eng'&&!(id in Landmarks.front))o.yard=1;if(!con&&!own&&sty!='bio'&&sty!='lab'&&big>3){const[a,c,L]=bw,ux=(c[0]-a[0])/L,uy=(c[1]-a[1])/L,an=Math.atan2(uy,ux),w=area<300?1.1:2.2;for(const s of L<26?[L/2]:[L*.2,L/2,L*.8]){const x=a[0]+ux*s,y=a[1]+uy*s,g=hz(x+uy,y-ux);box(F,x+uy*.1,y-ux*.1,z0+.4,z0+PL+2.1,w,.22,an,col(small?0x5d6d74:0x5a3620));if(!small){box(F,x+uy*.8,y-ux*.8,Math.min(g,z0)-.4,z0+PL-.02,w+1.2,1.6,an,col(0xb8ad9b));box(F,x+uy*.8,y-ux*.8,z0+PL+2.45,z0+PL+2.6,w+1.4,1.7,an,col(0xe9e2d0))}}}
 const rc=col(RC[rf]);
 const kit={o,F,r,z0,zb,top,PL,FH,lv,buf,box,quad,tri,cap,col,seg,ringSeg,hz};o.top=top;Landmarks.extra[id]?.(kit);
 if(own)own(kit);
 else if(cone){const b=buf('roof',cx,cy),rr=Math.max(...r.map(p=>Math.hypot(p[0]-cx,p[1]-cy))),q=r.map(p=>[cx+(p[0]-cx)*1.07,cy+(p[1]-cy)*1.07,top-.1]);q.forEach((p,i)=>tri(b,p,q[(i+1)%n],[cx,cy,top+rr*.32],[0,0],[4,0],[2,4],rc))}
 else if(ks.length){cap(F,[r,...holes],top-.12,rc);wings(ks,top,rc,cx,cy,lv<2)}
 else{cap(F,[r,...holes],top,con?col(0xc2b8a5):col(small?RC[rf]:0xb9b3a6));if(!small)for(const ring of[r,...holes])ring.forEach((a,i)=>{const c=ring[(i+1)%ring.length],L=Math.hypot(c[0]-a[0],c[1]-a[1]);if(con){box(F,a[0],a[1],top,top+1.1,.3,.3,0,col(0xa59a88));return}if(L>.3)box(F,(a[0]+c[0])/2,(a[1]+c[1])/2,top,top+.85,L,.22,Math.atan2(c[1]-a[1],c[0]-a[0]),wc)})}
 if(!Landmarks.bare[id]){ringSeg(r);holes.forEach(ringSeg);addPoly(o)}}
{const m=new Map;for(const o of list)if(o.cat==1)put(m,cell(o.x,o.y),o);list.near=(x,y,r)=>{for(let i=-1;i<2;i++)for(let j=-1;j<2;j++)for(const o of m.get(cell(x+i*CG,y+j*CG))||[])if(Math.hypot(o.x-x,o.y-y)<r+Math.sqrt(o.area)/2)return true;return false}}
// ---------- stadium, arena, amphitheatre: stepped seating that can be climbed
const stands=[];
function steps(a,b,k,h0,dh,c1=0xb4ab9a,c2=0xc9c1b0){const N=a.length,P=(i,t)=>[a[i][0]+(b[i][0]-a[i][0])*t,a[i][1]+(b[i][1]-a[i][1])*t],z=Math.min(...a.map(p=>hz(...p))),q=buf('flat',a[N>>1][0],a[N>>1][1]);
 for(let s=0;s<k;s++)for(let i=0;i<N-1;i++){const p=P(i,s/k),e=P(i+1,s/k),f=P(i+1,(s+1)/k),g=P(i,(s+1)/k),lo=s?z+h0+dh*(s-1):z-1,hi=z+h0+dh*s;quad(q,[...p,lo],[...e,lo],[...e,hi],[...p,hi],col(c1));quad(q,[...p,hi],[...e,hi],[...f,hi],[...g,hi],col(s%2?c2:0xbfb6a4))}
 const T1=z+h0+dh*(k-1);for(let i=0;i<N-1;i++){quad(q,[...b[i],z-1.2],[...b[i+1],z-1.2],[...b[i+1],T1+1],[...b[i],T1+1],col(0xa89d8a));seg(b[i],b[i+1])}
 for(const i of[0,N-1])for(let s=0;s<k;s++){const p=P(i,s/k),g=P(i,(s+1)/k);quad(q,[...p,z-1.2],[...g,z-1.2],[...g,z+h0+dh*s],[...p,z+h0+dh*s],col(0xa89d8a))}
 stands.push({a,b,k,z,h0,dh});return T1}
function standZ(x,y){for(const s of stands)for(let i=0;i<s.a.length-1;i++){const r=[s.a[i],s.a[i+1],s.b[i+1],s.b[i]];if(!inside(r,x,y))continue;const ds=(p,q)=>{const dx=q[0]-p[0],dy=q[1]-p[1];return Math.abs((x-p[0])*dy-(y-p[1])*dx)/(Math.hypot(dx,dy)||1)},u=ds(r[0],r[1]),v=ds(r[3],r[2]);return s.z+s.h0+s.dh*Math.min(s.k-1,Math.floor(u/(u+v||1)*s.k))}return -1e9}
function amphi(o){amphi.o=o}
{const s=D.stad,H0=.5,DH=.55;const top=steps(pts(s.inn),pts(s.out),9,H0,DH);s.west.forEach((w,i)=>{const p=pts(w),t=steps([p[0],p[3]],[p[1],p[2]],9,H0,DH);if(i==1){const F=buf('flat',...p[0]),c=[(p[0][0]+p[2][0])/2,(p[0][1]+p[2][1])/2],l=Math.hypot(p[3][0]-p[0][0],p[3][1]-p[0][1]),w2=Math.hypot(p[1][0]-p[0][0],p[1][1]-p[0][1]),an=Math.atan2(p[3][1]-p[0][1],p[3][0]-p[0][0]);
  const q=box(F,c[0]+.6,c[1],t+4.6,t+4.9,l+1,w2+2,an,col(0x4f9a94));for(let k=0;k<=6;k++){const f=k/6,a=[p[1][0]+(p[2][0]-p[1][0])*f,p[1][1]+(p[2][1]-p[1][1])*f],b=[p[0][0]+(p[3][0]-p[0][0])*f,p[0][1]+(p[3][1]-p[0][1])*f];box(F,a[0]+.4,a[1],t-1,t+4.7,.35,.35,0,col(0xe7e0cf));box(F,b[0]-.5,b[1],hz(...b)-.5,t+4.7,.3,.3,0,col(0xe7e0cf))}}});
 const ai=pts(s.ari),ao=pts(s.aro),ac=ai.reduce((a,p)=>[a[0]+p[0]/4,a[1]+p[1]/4],[0,0]),x0=Math.min(...ao.map(p=>p[0])),x1=Math.max(...ao.map(p=>p[0])),y0=Math.min(...ao.map(p=>p[1])),y1=Math.max(...ao.map(p=>p[1])),ix0=Math.min(...ai.map(p=>p[0])),ix1=Math.max(...ai.map(p=>p[0])),iy0=Math.min(...ai.map(p=>p[1])),iy1=Math.max(...ai.map(p=>p[1])),gp=.13*(ix1-ix0);
 // four sides of seats with open corners to walk in through
 for(const[a,b]of[[[[ix0+gp,iy1],[ix1-gp,iy1]],[[ix0+gp-1,y1],[ix1-gp+1,y1]]],[[[ix1-gp,iy0],[ix0+gp,iy0]],[[ix1-gp+1,y0],[ix0+gp-1,y0]]],[[[ix1,iy1-gp],[ix1,iy0+gp]],[[x1,iy1-gp+1],[x1,iy0+gp-1]]],[[[ix0,iy0+gp],[ix0,iy1-gp]],[[x0,iy0+gp-1],[x0,iy1-gp+1]]]])steps(a,b,6,.45,.5);
 D.arena=ac;if(amphi.o){const o=amphi.o,fx=o.x-4,fy=Math.min(...o.r.map(p=>p[1]))-6,d=o.r.map(p=>Math.hypot(p[0]-fx,p[1]-fy)),m=Math.max(...d);let a=o.r.filter((p,i)=>d[i]>.62*m).sort((p,q)=>Math.atan2(p[1]-fy,p[0]-fx)-Math.atan2(q[1]-fy,q[0]-fx));steps(a.map(p=>[fx+(p[0]-fx)*.38,fy+(p[1]-fy)*.38]),a,10,.4,.45)}
 for(const t of s.tents.map(pts)){const F=buf('flat',...t[0]),z=hz(...t[0]),k=col(t==0?0x3f77b4:0xf7f7f4);quad(F,...t.map(p=>[...p,z+2.9]),k);t.forEach((p,i)=>{box(F,p[0],p[1],z-.3,z+2.9,.1,.1,0,col(0xdddddd));const q=t[(i+1)%4];quad(F,[...p,z+2.5],[...q,z+2.5],[...q,z+2.9],[...p,z+2.9],k)})}
}
// ---------- surfaces laid on the ground
const lay={path:0xa9714a,tar:0x68645e,dirt:0xb0653c,foot:0xb98250,edge:0xb8b1a2,court:0x6f8f80,grass:0x8d8048,lawn:0x6f7f3c,track:0xa8502f,water:0x2f93a8,mark:0xf3efe4,pave:0x9d8f79},LG={};
const L=k=>LG[k]||(LG[k]=[]);const lv3=(a,x,y,d)=>a.push(x,hz(x,y)+d,-y);
function ribbon(p,w,d,k,round=true){const a=L(k),q=[p[0]];for(let i=1;i<p.length;i++){const[x0,y0]=p[i-1],[x1,y1]=p[i],l=Math.hypot(x1-x0,y1-y0),n=Math.ceil(l/6);if(l>.05)for(let s=1;s<=n;s++)q.push([x0+(x1-x0)*s/n,y0+(y1-y0)*s/n])}if(q.length<2)return;
 const e=q.map((c,i)=>{const s=q[Math.max(0,i-1)],t=q[Math.min(q.length-1,i+1)],l=Math.hypot(t[0]-s[0],t[1]-s[1])||1,nx=-(t[1]-s[1])/l,ny=(t[0]-s[0])/l;return[-1,0,1].map(m=>[c[0]+nx*w/2*m,c[1]+ny*w/2*m])});
 for(let i=0;i<e.length-1;i++)for(let m=0;m<2;m++){const A=e[i][m],B=e[i+1][m],C=e[i+1][m+1],E=e[i][m+1];for(const v of[A,B,C,A,C,E])lv3(a,v[0],v[1],d)}
 if(round)for(const c of[q[0],q[q.length-1]])for(let s=0;s<10;s++){lv3(a,c[0],c[1],d);for(const t of[s,s+1])lv3(a,c[0]+Math.cos(t*PI/5)*w/2,c[1]+Math.sin(t*PI/5)*w/2,d)}}
function patch(p,d,k){const v=p.map(q=>new T.Vector2(...q)),a=L(k);const split=(t,n)=>{const e=[0,1,2].map(i=>Math.hypot(t[i][0]-t[(i+1)%3][0],t[i][1]-t[(i+1)%3][1])),m=e.indexOf(Math.max(...e));if(e[m]<9||n>12){for(const q of t)lv3(a,q[0],q[1],d);return}const A=t[m],B=t[(m+1)%3],C=t[(m+2)%3],H=[(A[0]+B[0])/2,(A[1]+B[1])/2];split([A,H,C],n+1);split([H,B,C],n+1)};for(const t of T.ShapeUtils.triangulateShape(v,[])){let q=t.map(i=>p[i]);const[a1,b1,c1]=q;if((b1[0]-a1[0])*(c1[1]-a1[1])-(b1[1]-a1[1])*(c1[0]-a1[0])<0)q=[a1,c1,b1];split(q,0)}}
{ // The new gate has one lane each side of a middle pillar, with a round pedestal in front, so the two lanes part earlier than on the older map
 const g=D.gates[0],c=Math.cos(g.a),s=Math.sin(g.a),W=(u,v)=>[Math.round((g.p[0]+u*c-v*s)*10),Math.round((g.p[1]+u*s+v*c)*10)];for(const r of D.roads){const p=r[0],n=p.length,h=(i,u,v)=>{const q=W(u,v);return Math.hypot(p[i]-q[0],p[i+1]-q[1])<9};if(n==4&&h(0,-30.9,0)&&h(2,30.9,0)){const q=W(20,0);p[2]=q[0];p[3]=q[1]}else if(h(0,30.9,0)&&h(2,47.5,-4.8))r[4]=p.splice(0,4,...W(20,0),...W(30,-6),...W(44,-6.2),...W(62,-5.6));else if(h(n-2,30.9,0)&&h(n-4,47,4.7))r[4]=p.splice(n-4,4,...W(62,5.6),...W(44,6.2),...W(30,6),...W(20,0))}}
const roads=D.roads.map(([p,w,s,n,one])=>({p:pts(p),w,s,n:spell(n),one:!!one}));
for(const r of roads){if(r.s==0){if(r.w>=7)ribbon(r.p,r.w+4.4,.08,'path');else if(r.w>5)ribbon(r.p,r.w+.8,.1,'edge');ribbon(r.p,r.w,.17,'tar')}else ribbon(r.p,r.w,r.s==1?.13:.09,r.s==1?'dirt':'foot')}
const lines=(p,cl=true)=>ribbon(cl?[...p,p[0]]:p,.12,.24,'mark',false),mid=(a,b,t=.5)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t];
for(const[k,s,f]of D.lei){const p=pts(f);if(k=='swimming_pool'){patch(p,.2,'water');lines(p);continue}if(k=='park'){patch(p,.06,'lawn');continue}patch(p,.12,s=='soccer'?'grass':'court');if(p.length==4){const c=p.reduce((a,q)=>[a[0]+q[0]/4,a[1]+q[1]/4],[0,0]),i=p.map(q=>mid(q,c,.12));lines(i);const e=Math.hypot(i[1][0]-i[0][0],i[1][1]-i[0][1])>Math.hypot(i[2][0]-i[1][0],i[2][1]-i[1][1])?0:1;lines([mid(i[e],i[e+1]),mid(i[(e+2)%4],i[(e+3)%4])],false)}}
const inFront=(o,s,d)=>{const[a,c,L]=o.front,x=(c[0]-a[0])/L,y=(c[1]-a[1])/L;return[a[0]+x*s+y*d,a[1]+y*s-x*d]};for(const o of list)if(o.yard){const L=o.front[2];patch([[-3,1],[-3,17],[L+3,17],[L+3,1]].map(q=>inFront(o,...q)),.07,'dirt')}
{const g=D.gates[0],c=Math.cos(g.a),s=Math.sin(g.a);patch([[8,-4],[16,-11],[62,-11],[62,11],[16,11],[8,4]].map(([u,v])=>[g.p[0]+u*c-v*s,g.p[1]+u*s+v*c]),.15,'tar')}
for(const[p,d,k]of Landmarks.ground)patch(p,d,k);
D.park.forEach(f=>patch(pts(f),.12,'tar'));{
 const strip=(p,q,w,d,k)=>{const l=Math.hypot(q[0]-p[0],q[1]-p[1])||1,x=-(q[1]-p[1])/l*w/2,y=(q[0]-p[0])/l*w/2,a=L(k);for(const[u,v]of[[p[0]-x,p[1]-y],[q[0]-x,q[1]-y],[q[0]+x,q[1]+y],[p[0]-x,p[1]-y],[q[0]+x,q[1]+y],[p[0]+x,p[1]+y]])lv3(a,u,v,d)};
 // one raised kerb block: top and two long sides
 const kerb=(x,y,h,l,dark)=>{const F=buf('kerb',x,y),k=col(dark?0x26262a:0xd9d5c9),c=Math.cos(h)*l/2,s=Math.sin(h)*l/2,u=-Math.sin(h)*.11,v=Math.cos(h)*.11,A=[x-c,y-s],B=[x+c,y+s],za=hz(...A),zb=hz(...B),P=(p,e,z)=>[p[0]+u*e,p[1]+v*e,z];quad(F,P(A,-1,za+.33),P(B,-1,zb+.33),P(B,1,zb+.33),P(A,1,za+.33),k);quad(F,P(A,-1,za),P(B,-1,zb),P(B,-1,zb+.33),P(A,-1,za+.33),k);quad(F,P(B,1,zb),P(A,1,za),P(A,1,za+.33),P(B,1,zb+.33),k)};
 Scenery.ground({D,roads,pts,ribbon,strip,kerb,at})}
{const s=D.stad,g=pts(s.ground),p=pts(s.pitch),c=[(p[0][0]+p[2][0])/2,(p[0][1]+p[2][1])/2];patch(g,.08,'dirt');
 const oval=(o,n=72)=>{const hx=36+o,st=66,q=[];for(let i=0;i<n;i++){const a=i/n*2*PI;q.push([c[0]+Math.cos(a)*hx,c[1]+Math.sin(a)*hx+(Math.sin(a)>=0?1:-1)*st*.72])}return q};
 patch(oval(8.5),.12,'track');patch(oval(0),.16,'grass');for(let k=0;k<8;k++)lines(oval(k*1.2+.1));
 const X0=c[0]-27,X1=c[0]+27,Y1=c[1]+48,Y2=c[1]-48;lines([[X0,Y2],[X1,Y2],[X1,Y1],[X0,Y1]]);lines([[X0,c[1]],[X1,c[1]]],false);lines(Array.from({length:24},(_,i)=>[c[0]+Math.cos(i*PI/12)*9,c[1]+Math.sin(i*PI/12)*9]));
 for(const[y,d]of[[Y1,-1],[Y2,1]]){lines([[c[0]-16,y],[c[0]-16,y+d*14],[c[0]+16,y+d*14],[c[0]+16,y]],false);const F=buf('flat',...c),z=hz(c[0],y),w=col(0xffffff);for(const e of[-3.66,3.66])box(F,c[0]+e,y,z,z+2.44,.12,.12,0,w);box(F,c[0],y,z+2.38,z+2.5,7.4,.12,0,w)}
 D.sc=c;patch(pts(D.stad.aro).map(q=>[q[0]*.72+D.arena[0]*.28,q[1]*.72+D.arena[1]*.28]),.1,'pave');const a=pts(s.ari).map(q=>mid(q,D.arena,.14));lines(a)}
for(const k in LG){const g=new T.BufferGeometry,p=new Float32Array(LG[k]),n=new Float32Array(p.length);for(let i=1;i<n.length;i+=3)n[i]=1;g.setAttribute('position',new T.BufferAttribute(p,3));g.setAttribute('normal',new T.BufferAttribute(n,3));g.setAttribute('uv',new T.BufferAttribute(new Float32Array(p.length/3*2),2));const mat=detail(LM({color:lay[k],side:2,polygonOffset:true,polygonOffsetFactor:-1,polygonOffsetUnits:-2}),k=='mark'?.1:.55);if(k=='edge'){const f=mat.onBeforeCompile;mat.onBeforeCompile=s=>{f(s);s.fragmentShader=s.fragmentShader.replace('diffuseColor.rgb*=1.+nn','diffuseColor.rgb*=mix(mix(.12,1.35,step(.5,fract((vWp.x+vWp.z)*.36))),.75,smoothstep(25.,70.,length(vViewPosition)));diffuseColor.rgb*=1.+nn')};mat.customProgramCacheKey=()=>'edge'}const m=new T.Mesh(g,mat);m.receiveShadow=true;S.add(m)}
// ---------- terrain
{const g=new T.BufferGeometry,n=D.nx*D.ny,p=new Float32Array(n*3),u=new Float32Array(n*2),ix=[];for(let i=0;i<D.ny;i++)for(let j=0;j<D.nx;j++){const k=i*D.nx+j,x=X0+j*G,y=Y0-i*G;p.set([x,Z(i,j),-y],k*3);u.set([(x-X0)/IW,1-(Y0-y)/IH],k*2);if(i<D.ny-1&&j<D.nx-1)ix.push(k,k+D.nx,k+1,k+D.nx,k+D.nx+1,k+1)}
 g.setAttribute('position',new T.BufferAttribute(p,3));g.setAttribute('uv',new T.BufferAttribute(u,2));g.setIndex(ix);g.computeVertexNormals();const t=new T.Texture(gi);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;t.needsUpdate=true;const m=new T.Mesh(g,detail(LM({map:t}),.8));m.receiveShadow=true;S.add(m)}
$('bar').firstChild.style.width='88%';await new Promise(r=>setTimeout(r));
// ---------- town outside
D.town.forEach((f,i)=>{const r=pts(f),z=r.map(p=>hz(...p)),a=Math.min(...z)-.5,b=Math.max(...z)+3.2,F=buf('flat',...r[0]),k=col([0xd8c39a,0xcdb8a0,0xb9a88e,0xe0d3b8][i%4]);r.forEach((p,j)=>{const q=r[(j+1)%r.length];quad(F,[...p,a],[...q,a],[...q,b],[...p,b],k)});cap(F,[r],b,col([0x93583c,0x85888a,0xc9c2b2,0x7e4a33][i*3%4]));ringSeg(r);addPoly({r,h:[],town:1})});
// ---------- map picture, also used to know where roads are
const MW=1500,MS=MW/IW,MH=Math.round(IH*MS),mx=x=>(x-X0)*MS,my=y=>(Y0-y)*MS,[mapC,mg]=cv(MW,MH),[mk,mkg]=cv(MW,MH);
{const path=(g,p,c)=>{g.beginPath();p.forEach((q,i)=>g[i?'lineTo':'moveTo'](mx(q[0]),my(q[1])));if(c)g.closePath()};
 mg.fillStyle='#d9cba4';mg.fillRect(0,0,MW,MH);mg.fillStyle='#8fae6b';for(let i=0;i<D.trees.length;i+=3){mg.beginPath();mg.arc(mx(D.trees[i]/10),my(D.trees[i+1]/10),Math.max(1,D.trees[i+2]/10*MS),0,7);mg.fill()}
 mg.fillStyle='#c4b795';D.town.forEach(f=>{path(mg,pts(f),1);mg.fill()});mg.lineCap=mkg.lineCap='round';mkg.strokeStyle='#f00';
 for(const s of[2,1,0])for(const r of roads)if(r.s==s){path(mg,r.p);mg.strokeStyle=['#55565a','#b0653c','#c59568'][s];mg.lineWidth=Math.max(1,r.w*MS);mg.stroke();path(mkg,r.p);mkg.lineWidth=(r.w+1.5)*MS;mkg.stroke()}
 mkg.fillStyle='#f00';for(const f of[...D.park,...D.lei.filter(l=>l[0]!='park'&&l[1]!='soccer').map(l=>l[2])]){path(mkg,pts(f),1);mkg.fill()}
 for(const o of list){path(mg,o.r,1);mg.fillStyle=['#c0392b','#2f6fb0','#6b4fa0','#e0a100','#6b6b6b','#6b6b6b'][o.cat]||'#0f8b8d';mg.fill();path(mkg,o.r,1);mkg.fill()}
 const st=[...pts(D.stad.inn),...pts(D.stad.out).reverse()];mg.fillStyle='#0f8b8d';path(mg,st,1);mg.fill();mkg.beginPath();path(mkg,pts(D.stad.out),1);mkg.fill();path(mg,pts(D.stad.aro),1);mg.fill();path(mkg,pts(D.stad.aro),1);mkg.fill();D.stad.west.forEach(w=>{path(mg,pts(w),1);mg.fill()});
 path(mg,pts(D.bnd),1);mg.strokeStyle='#a8182f';mg.lineWidth=4;mg.stroke()}
const md=mkg.getImageData(0,0,MW,MH).data,busy=(x,y)=>md[((my(y)|0)*MW+(mx(x)|0))*4]>90;
const[gc,gg]=cv(1024,796);gg.drawImage(gi,0,0,1024,796);const gd=gg.getImageData(0,0,1024,796).data,green=(x,y)=>{const i=(((Y0-y)/IH*796|0)*1024+((x-X0)/IW*1024|0))*4;return gd[i]-gd[i+1]<20};
// ---------- boundary wall and gates
// Near the Main Gate the wall is white with green pillars and a black rail, as in 2026 videos of the new gate. How far that part runs is not known. The rest is a plain guess.
function fence(p,q,smart,ok=()=>1){const l=Math.hypot(q[0]-p[0],q[1]-p[1]),n=Math.max(1,Math.round(l/4)),an=Math.atan2(q[1]-p[1],q[0]-p[0]);for(let s=0;s<n;s++){const a=mid(p,q,s/n),c=mid(p,q,(s+1)/n),m=mid(a,c);if([a,c,m].some(v=>busy(...v)||at(...v))||!ok(m))continue;const z=hz(...m),F=buf('flat',...m),L=l/n;
 if(smart(m)){const w=col(0xf1f2ec),gn=col(0x14573a),bk=col(0x23272a);box(F,...m,z-1,z+1.25,L,.2,an,w);box(F,...m,z+1.25,z+1.33,L,.3,an,gn);for(const h of[1.5,1.78,2.06])box(F,...m,z+h,z+h+.05,L,.05,an,bk);for(const t of[.25,.5,.75])box(F,...mid(a,c,t),z+1.33,z+2.11,.05,.05,an,bk);box(F,...a,z-1,z+2.35,.46,.46,an,gn);box(F,...a,z+2.35,z+2.47,.62,.62,an,w)}
 else{const k=col(0xc9b48e),k2=col(0xa97e58);box(F,...m,z-1,z+.35,L+.05,.26,an,col(0xa8704e));box(F,...m,z+.35,z+2.2,L+.05,.2,an,k);box(F,...m,z+2.2,z+2.32,L+.05,.34,an,k2);box(F,...a,z-1,z+2.45,.36,.36,an,k);box(F,...a,z+2.45,z+2.57,.5,.5,an,k2)}seg(a,c)}}
{const b=pts(D.bnd),g0=D.gates[0].p,smart=m=>Math.hypot(m[0]-g0[0],m[1]-g0[1])<170;b.push(b[0]);for(let i=0;i<b.length-1;i++)fence(b[i],b[i+1],smart,m=>!D.gates.some(g=>Math.hypot(g.p[0]-m[0],g.p[1]-m[1])<g.w/2+(g.w>20?9:3)))}
const sign=(txt,w,h,bg,fg)=>{const[c,g]=cv(1024,Math.round(1024*h/w));g.fillStyle=bg;g.fillRect(0,0,c.width,c.height);g.fillStyle=fg;g.textAlign='center';g.textBaseline='middle';let f=c.height*.62;do{g.font=`900 ${f}px Overpass,Arial,sans-serif`;f-=3}while(g.measureText(txt).width>950&&f>10);g.fillText(txt,512,c.height*.53);return tex(c,false)};
for(const g of D.gates){const[x,y]=g.p,z=hz(x,y),c=Math.cos(g.a),s=Math.sin(g.a),F=buf('flat',x,y),P=(u,v)=>[x+u*c-v*s,y+u*s+v*c],main=/Main/.test(g.n),h=main?6:4.8,W=g.w;
 if(main){ // the gate finished in 2026, shaped by eye from video thumbnails on YouTube. Sizes are estimates. No lion statues and no university crest: they belong to UNN, so the pedestal is empty and the shield is plain.
  const U=58,Z=Math.max(...[-16,-6,0,6,16].map(v=>hz(...P(U,v)))),B=Math.min(...[-18,0,18].map(v=>hz(...P(U,v))))-1,wh=col(0xf4f4ef),bk=col(0x202426),gn=col(0x14573a),bz=buf('brick',...P(U,0)),lt=buf('lattice',...P(U,0)),bx=(u,v,a,b,l,w,q)=>box(F,...P(u,v),a,b,l,w,g.a,q);
  const face=(b,q,u,k=wh,m=2)=>{for(const e of[-1,1]){const w=q.map(([v,h])=>[...P(U+u*e,v),Z+h]);for(let i=1;i<q.length-1;i++)tri(b,w[0],w[i],w[i+1],[q[0][0]/m,q[0][1]/m],[q[i][0]/m,q[i][1]/m],[q[i+1][0]/m,q[i+1][1]/m],k)}},side=(b,q,u,k=wh,open)=>q.forEach(([v,h],i)=>{if(open&&i==q.length-1)return;const[v2,h2]=q[(i+1)%q.length],l=Math.hypot(v2-v,h2-h)/2;quad(b,[...P(U-u,v),Z+h],[...P(U+u,v),Z+h],[...P(U+u,v2),Z+h2],[...P(U-u,v2),Z+h2],k,[[0,0],[u,0],[u,l],[0,l]])}),one=col(0xffffff);
  // middle: brick pillar under a white shell with a pointed foot
  const mp=[[-1.75,B-Z],[1.75,B-Z],[1.75,7],[-1.75,7]];face(bz,mp,1.6,one);side(bz,mp,1.6,one);ringSeg([[-1.6,-1.75],[1.6,-1.75],[1.6,1.75],[-1.6,1.75]].map(([u,v])=>P(U+u,v)));
  const shell=[[0,4.9]];for(let i=1;i<=6;i++)shell.push([2.9*Math.pow(i/6,.8),4.9+2.9*Math.pow(i/6,1.35)]);for(let i=1;i<12;i++){const a=i*PI/12;shell.push([2.9*Math.cos(a),7.8+1.75*Math.sin(a)])}for(let i=6;i>0;i--)shell.push([-2.9*Math.pow(i/6,.8),4.9+2.9*Math.pow(i/6,1.35)]);face(F,shell,1.95);side(F,shell,1.95);
  const sh=[[0,6.2],[.62,6.8],[.7,8.1],[-.7,8.1],[-.62,6.8]];face(F,sh.map(([v,h])=>[v*1.15,(h-7.2)*1.15+7.2]),1.98,wh);face(F,sh,2.02,gn);
  for(const e of[-1,1]){const V=v=>e*v;
   // two white ribs curve up and out over each lane
   for(const u of[-1.35,1.35])for(let i=0;i<12;i++){const f=t=>[1.9+t*10.6,6.9+3.5*Math.sin(Math.pow(t,.85)*1.62)],[v1,h1]=f(i/12),[v2,h2]=f((i+1)/12),t=.42,A=(du,v,h)=>[...P(U+u+du,V(v)),Z+h];for(const d of[-.32,.32])quad(F,A(d,v1,h1),A(d,v2,h2),A(d,v2,h2+t),A(d,v1,h1+t),wh);quad(F,A(-.32,v1,h1+t),A(.32,v1,h1+t),A(.32,v2,h2+t),A(-.32,v2,h2+t),wh);quad(F,A(-.32,v1,h1),A(.32,v1,h1),A(.32,v2,h2),A(-.32,v2,h2),col(0xd5d5cd));if(i==11)quad(F,A(-.32,v2,h2),A(.32,v2,h2),A(.32,v2,h2+t),A(-.32,v2,h2+t),wh)}
   for(const u of[-1.35,1.35])for(const[v,h]of[[9.35,10.1],[11.7,8]]){ringSeg(bx(U+u,V(v),B,Z+h,.62,.55,wh))}
   for(const u of[-1.35,1.35])bx(U+u,V(6.8),Z+5.7,Z+6.95,.5,10.2,wh);for(const v of[9.35,11.7])bx(U,V(v),Z+5.9,Z+6.5,2.7,.4,wh);
   const t=sign(e>0?'UNIVERSITY  OF  NIGERIA  NSUKKA':'TO  RESTORE  THE  DIGNITY  OF  MAN',9.6,1.05,'#f4f4ef','#14573a');for(const k of[-1,1]){const m=new T.Mesh(new T.PlaneGeometry(9.6,1.05),LM({map:t})),p=P(U+k*1.63,V(6.75));m.position.set(p[0],Z+6.32,-p[1]);m.rotation.y=g.a+(k>0?PI/2:-PI/2);S.add(m)}
   // open gate leaves with flat black bars, and the small gate for people on foot
   for(const v of[1.95,8.95]){for(let h=.15;h<2.9;h+=.3)bx(U+1.8,V(v),Z+h,Z+h+.1,3.3,.06,bk);for(const u of[.2,1.8,3.4])bx(U+u,V(v),Z+.1,Z+3,.09,.09,bk);seg(P(U+.2,V(v)),P(U+3.4,V(v)))}
   for(let h=.15;h<2.9;h+=.3)bx(U+2.2,V(11.35),Z+h,Z+h+.1,1.7,.06,bk);
   // brick wing with a slanting white screen and a low screen at its foot
   const w=[[12,B-Z],[17.2,B-Z],[18.6,8],[12,8]].map(([v,h])=>[V(v),h]);face(bz,w,1.1,one);side(bz,w,1.1,one);bx(U,V(15.35),Z+8,Z+8.35,3,7.4,wh);
   const sc=[[14.7,2.9],[17.55,2.9],[18.5,7.95],[16.2,7.95]].map(([v,h])=>[V(v),h]),lo=[[12.3,0],[17.5,0],[17.6,2.9],[12.3,2.9]].map(([v,h])=>[V(v),h]);face(lt,sc,1.35,one);side(F,sc,1.34);face(lt,lo,1.5,one);side(F,lo,1.49);ringSeg([[-1.5,12],[1.5,12],[1.5,18],[-1.5,18]].map(([u,v])=>P(U+u,V(v))));
   fence(P(U,V(18.9)),P(-9.5,V(22)),()=>1)}
  // round brick pedestal
  const pz=hz(...P(37,0)),cyl=(R,a,b,k,m,n=20)=>{const q=Array.from({length:n},(_,i)=>{const t=i*2*PI/n;return P(37+Math.cos(t)*R,Math.sin(t)*R)});q.forEach((p,i)=>{const d=q[(i+1)%n],l=2*PI*R/n/2;quad(m,[...p,a],[...d,a],[...d,b],[...p,b],k,[[i*l,0],[i*l+l,0],[i*l+l,(b-a)/2],[i*l,(b-a)/2]])});cap(F,[q],b,k==one?wh:k);return q};
  ringSeg(cyl(2.35,pz-.6,pz+.5,one,bz));cyl(1.7,pz,pz+2.5,one,bz);cyl(1.95,pz+2.5,pz+2.8,wh,F);
  continue}
 for(const e of[-1,1]){const p=P(0,e*W/2);const q=box(F,...p,z-1,z+(g.ok?h:3),1.2,1.2,g.a,col(0xf1ead8));ringSeg(q);box(F,...p,z-1,z+.9,1.4,1.4,g.a,col(0xa8472a));const l=P(-W/8,e*(W/2-.5));for(let b=0;b<9;b++){const t=P(-W/4+b*W/36,e*(W/2-.7));box(F,...t,z+.1,z+2.3,.06,.06,g.a,col(0x23282c))}for(const t of[.3,2.1])box(F,...P(-W/8,e*(W/2-.7)),z+t,z+t+.09,W/4,.08,g.a,col(0x23282c))}
 if(g.ok){box(F,x,y,z+h-.2,z+h+1.6,1.3,W+2.4,g.a,col(0xf1ead8));box(F,x,y,z+h+1.6,z+h+1.85,1.8,W+3,g.a,col(0xa8472a));const p=P(4,W/2+3.4);ringSeg(box(F,...p,hz(...p)-.6,hz(...p)+3,3.4,3.2,g.a,col(0xf0dfb4)));box(F,...p,hz(...p)+3,hz(...p)+3.2,4.4,4.2,g.a,col(0x93583c));
  const t=sign(main?'UNIVERSITY OF NIGERIA, NSUKKA':'UNN SECOND GATE',W,1.5,'#f1ead8','#17382b');for(const e of[-1,1]){const m=new T.Mesh(new T.PlaneGeometry(W,1.5),LM({map:t}));const p=P(e*.67,0);m.position.set(p[0],z+h+.7,-p[1]);m.rotation.y=g.a+(e>0?PI/2:-PI/2);S.add(m)}}}
{ // garden fountain in front of the administration building, with a plain pedestal, and its rounded porch
 const[x,y]=D.fountain,z=hz(x,y),F=buf('flat',x,y),ring=(r,n=24)=>Array.from({length:n},(_,i)=>[x+Math.cos(i*2*PI/n)*r,y+Math.sin(i*2*PI/n)*r]),wall=(r,a,b,k)=>{const q=ring(r);q.forEach((p,i)=>quad(F,[...p,a],[...q[(i+1)%24],a],[...q[(i+1)%24],b],[...p,b],k));cap(F,[q],b,k)};
 wall(6,z-1,z+.55,col(0xcfcabd));wall(5.6,z-1,z+.6,col(0x5fa9ae));wall(2,z-1,z+.9,col(0xc4b8a2));wall(.8,z,z+3.6,col(0xb9ad97));wall(1.5,z+3.6,z+4.3,col(0xc4b8a2));ringSeg(ring(6));
 const px=86,py=-207.5,pz=hz(px,py),w=col(0xf1ead2),P2=Array.from({length:13},(_,i)=>[px+Math.cos(PI+i*PI/12)*6,py+Math.sin(PI+i*PI/12)*6]);P2.forEach((p,i)=>{if(i<12){const e=P2[i+1];quad(F,[...p,pz+3.6],[...e,pz+3.6],[...e,pz+5],[...p,pz+5],w)}if(i%3==0)ringSeg(box(F,p[0]*.94+px*.06,p[1]*.94+py*.06,pz-1,pz+3.6,.5,.5,0,col(0xe9e6da)))});cap(F,[P2],pz+5,w);cap(F,[P2],pz+3.6,w)}
{const F=buf('flat',124,-80),z=hz(124,-80),w=col(0xf0eee6),gn=col(0x17613f);box(F,124,-80,z+3.5,z+4.1,14,12,0,w);for(const x of[118.5,129.5])for(const y of[-76,-85])ringSeg(box(F,x,y,z-1,z+3.5,.6,.6,0,col(0xefdba6)));for(const[a,b]of[[66,114],[134,181]]){for(let x=a;x<b;x+=6){const zz=hz(x+3,-91);box(F,x+3,-91,zz-1,zz+1.5,6,.25,0,w);box(F,x+3,-91,zz+1.5,zz+1.75,6,.35,0,gn)}seg([a,-91],[b,-91],null,1.75)}ringSeg(box(F,112,-93,hz(112,-93)-.6,hz(112,-93)+3,5,4,0,col(0xefdba6)));box(F,112,-93,hz(112,-93)+3,hz(112,-93)+3.4,6.4,5.4,0,w)}
// ---------- details of single places, from open photos. Exact positions along each front are estimates.
const flags=[];{
 const by=id=>list.find(o=>o.id==id),W=col(0xffffff);
 // clipped hedge, low enough to jump over
 const hedge=(p,q,h=.85,w=.9,k=0xffffff)=>{const L=Math.hypot(q[0]-p[0],q[1]-p[1]),n=Math.max(1,Math.round(L/2.4)),x=-(q[1]-p[1])/L*w/2,y=(q[0]-p[0])/L*w/2,c=col(k);let run=null;for(let i=0;i<=n;i++){const a=mid(p,q,i/n),e=mid(p,q,(i+1)/n),m=mid(a,e),ok=i<n&&![a,m,e].some(v=>busy(v[0]+x,v[1]+y)||busy(v[0]-x,v[1]-y)||at(...v));
  if(ok){const H=buf('hedge',...m),P=(v,s,z)=>[v[0]+x*s,v[1]+y*s,hz(...v)+z],u=L/n/1.5;run=run||a;for(const s of[-1,1])quad(H,P(a,s,-.2),P(e,s,-.2),P(e,s*.92,h),P(a,s*.92,h),c,[[0,0],[u,0],[u,.6],[0,.6]]);quad(H,P(a,-.92,h),P(e,-.92,h),P(e,.92,h),P(a,.92,h),c,[[0,0],[u,0],[u,.6],[0,.6]]);for(const v of[a,e])quad(H,P(v,-1,-.2),P(v,1,-.2),P(v,.92,h),P(v,-.92,h),c,[[0,0],[.6,0],[.6,.6],[0,.6]])}
  else if(run){for(const s of[-1,1])seg([run[0]+x*s,run[1]+y*s],[a[0]+x*s,a[1]+y*s],null,h);run=null}}};
 const rows=(id,d,gaps,k)=>{const o=by(id),L=o.front[2];let s=1;for(const g of[...gaps.map(f=>f*L),L+2]){if(g-3-s>2)hedge(inFront(o,s,d),inFront(o,Math.min(L-1,g-2.2),d),.85,.9,k);s=g+2.2}};
 rows('B0896',5,[.2,.5,.8]);{const o=by('B0896'),L=o.front[2],z=Math.max(...o.r.map(p=>hz(...p)))+o.H,p=inFront(o,L*.42,-15),a=Math.atan2(o.front[1][1]-o.front[0][1],o.front[1][0]-o.front[0][0]);hedge(inFront(o,-6,11),inFront(o,L*.42,11));hedge(inFront(o,L*.58,11),inFront(o,L+6,11));const F=buf('flat',...p);box(F,...p,z-.5,z+4.2,15,10,a,col(0x74857c));box(F,...p,z+4.2,z+4.35,15.6,10.6,a,col(0x5d6b64))}
 for(const id of['B0713','B0860'])rows(id,6.5,[.2,.5,.8]);
 for(const o of list)if(/^(Princess Alexandra|Mary Slessor|School of General|University of Nigeria, Post Graduate)/.test(o.name||'')&&o.front)rows(o.id,7,[.2,.5,.8],/Princess/.test(o.name)?0xffe9a0:0xffffff);
 // Institute of African Studies: wide flat canopy on round white columns, carved wall beside the door
 {const o=by('B0876'),L=o.front[2],[A,C]=o.front,a=Math.atan2(C[1]-A[1],C[0]-A[0]),z=Math.max(...o.r.map(p=>hz(...p))),q=col(0xe3c98c),w=col(0xf5f3ec),m=inFront(o,L/2,4.4),F=buf('flat',...m);box(F,...m,z+4.2,z+4.9,13,9,a,q);box(F,...m,z+4.9,z+5.05,13.5,9.5,a,w);for(const s of[-5,5]){const c=inFront(o,L/2+s,7.6),g=hz(...c);for(let i=0;i<14;i++){const f=j=>[c[0]+Math.cos(j*PI/7)*.42,c[1]+Math.sin(j*PI/7)*.42];quad(F,[...f(i),g-.5],[...f(i+1),g-.5],[...f(i+1),z+4.2],[...f(i),z+4.2],w)}ringSeg([0,1,2,3].map(i=>[c[0]+Math.cos(i*PI/2)*.42,c[1]+Math.sin(i*PI/2)*.42]))}const R=buf('stone',...m),e=[inFront(o,L/2-11,1.3),inFront(o,L/2-3,1.3)];quad(R,[...e[0],z-.5],[...e[1],z-.5],[...e[1],z+3.4],[...e[0],z+3.4],col(0xd9a98a),[[0,0],[5,0],[5,2.4],[0,2.4]])}
 // Saint Peter's monument beside the chaplaincy: robed figure on a dark plinth, stone bench wall round it (Commons photo, 2023). A simple likeness.
 {const o=by('B1224'),L=o.front[2];let c=inFront(o,L*.2,7);if(busy(...c))c=inFront(o,L*.35,5);const g=hz(...c),F=buf('flat',...c),a=Math.atan2(o.front[1][1]-o.front[0][1],o.front[1][0]-o.front[0][0]),bk=col(0x23262a),gn=col(0x2f5d50),R=buf('stone',...c);
  box(F,...c,g-.4,g+.25,2.5,2.5,a,bk);for(let i=0;i<5;i++)box(F,...c,g+.25+i*.24,g+.5+i*.24,2-i*.13,2-i*.13,a,i%4?gn:bk);box(F,...c,g+1.45,g+1.62,1.8,1.8,a,bk);
  const rob=col(0x2f6655),gold=col(0x94832f),skin=col(0xc4b28c),hair=col(0xd8d2c2),P=(u,v)=>[c[0]+u*Math.cos(a)+v*Math.sin(a),c[1]+u*Math.sin(a)-v*Math.cos(a)],g0=g+1.62;
  // rings [across, forward, height, half width, half depth], joined into one smooth shape
  const limb=(rings,n,k)=>{const f=(q,j)=>{const s=j*2*PI/n;return[...P(q[0]+Math.cos(s)*q[3]*(1+(q[5]||0)*Math.sin(j*2.7+q[2])),q[1]+Math.sin(s)*q[4]*(1+(q[5]||0)*Math.sin(j*2.7+q[2]))),g0+q[2]]};for(let i=1;i<rings.length;i++)for(let j=0;j<n;j++)quad(F,f(rings[i-1],j+1),f(rings[i-1],j),f(rings[i],j),f(rings[i],j+1),typeof k=='function'?k(j/n,(rings[i-1][2]+rings[i][2])/2):k)};
  const body=[[0,.46,.4,.09],[.25,.43,.37,.1],[.5,.4,.34,.1],[.8,.37,.3,.09],[1.05,.36,.28,.08],[1.3,.36,.27,.06],[1.5,.39,.27,.04],[1.68,.41,.25,.03],[1.8,.33,.21,.02],[1.88,.16,.15,0]].map(q=>[0,0,q[0],q[1],q[2],q[3]]);
  limb(body,20,(s,h)=>{const u=Math.cos(s*2*PI);return h<.3+u*.25||(h>1.25&&u<-.05-(1.7-h)*.6)?rob:gold}); // a gold cloth thrown over a green robe
  limb([[0,.02,1.84,.1,.1],[0,.03,1.98,.1,.11],[0,.05,2.04,.13,.15],[0,.05,2.16,.145,.17],[0,.03,2.28,.14,.165],[0,.02,2.36,.09,.11],[0,.02,2.39,.01,.01]],12,(s,h)=>h<2.02?hair:h>2.3?hair:Math.sin(s*2*PI)>.1?skin:hair);
  limb([[0,.13,1.86,.03,.03],[0,.17,1.95,.09,.07],[0,.17,2.08,.1,.06],[0,.16,2.12,.04,.03]],8,hair);
  limb([[.4,.02,1.7,.13,.13],[.5,.06,1.5,.15,.15],[.53,.14,1.28,.15,.15],[.5,.2,1.2,.1,.1]],10,gold);limb([[.5,.16,1.22,.13,.13],[.42,.34,1.42,.12,.12],[.36,.42,1.56,.09,.09],[.34,.44,1.6,.045,.045]],10,gold);limb([[.34,.44,1.56,.045,.045],[.33,.46,1.72,.06,.04],[.33,.47,1.84,.02,.02]],8,skin);
  limb([[-.4,0,1.7,.13,.13],[-.5,.02,1.45,.15,.16],[-.5,.08,1.18,.16,.17],[-.4,.24,1.05,.14,.12],[-.24,.32,1.04,.05,.05]],10,rob);limb([[-.44,.1,1.2,.12,.16],[-.46,.1,.8,.1,.16],[-.46,.08,.45,.04,.1]],8,gold);limb([[-.26,.3,1,.05,.05],[-.18,.36,1.08,.05,.05],[-.16,.37,1.14,.02,.02]],6,skin);
  box(F,...P(.33,.5),g0+1.76,g0+2.08,.03,.03,a,col(0xc9a227));box(F,...P(.37,.5),g0+2,g0+2.06,.1,.03,a,col(0xc9a227));
  ringSeg([[-1.25,-1.25],[1.25,-1.25],[1.25,1.25],[-1.25,1.25]].map(q=>P(...q)));const w=[P(-4,3.2),P(4,3.2)],m=mid(...w);if(!busy(...m)&&!at(...m)){const N=[P(-4,2.97),P(4,2.97),P(4,3.43),P(-4,3.43)];N.forEach((q,i)=>{const r=N[(i+1)%4],l=i%2?.2:3.4;quad(R,[...q,g-.5],[...r,g-.5],[...r,g+.5],[...q,g+.5],W,[[0,0],[l,0],[l,.45],[0,.45]])});box(F,...m,g+.5,g+.6,8.2,.6,a,col(0xb9b0a0));seg(...w,null,.6)}}
 Landmarks.yards({buf,box,quad,cap,col,hz,hedge,sign,seg,ringSeg,by,stands,plane:(t,w,h,x,y,z,ry)=>{const m=new T.Mesh(new T.PlaneGeometry(w,h),LM({map:t}));m.position.set(x,z,-y);m.rotation.y=ry;S.add(m)}});
 // Nigerian flag in front of the administration building. The pole is a GUESS.
 {const o=by('B0860'),L=o.front[2];let c=inFront(o,L*.5+5,10);if(busy(...c))c=inFront(o,L*.5+5,5);const z=hz(...c);box(buf('flat',...c),...c,z-.3,z+9,.09,.09,0,col(0xdfe2e2));box(buf('flat',...c),...c,z-.3,z+.25,1.2,1.2,0,W);put(grid,cell(...c),[c[0],c[1],c[0]+.01,c[1],.5]);flags.push([c[0],c[1],z+8.9]);const g=new T.PlaneGeometry(2.7,1.5,3,1).toNonIndexed(),k=[];for(let i=0;i<3;i++)for(let j=0;j<6;j++)k.push(...(i%2?col(0xf4f4f0):col(0x0b7a45)));g.setAttribute('color',new T.BufferAttribute(new Float32Array(k),3));const m=new T.Mesh(g,LM({vertexColors:true,side:2}));m.name='flag';m.position.set(c[0]+1.4,z+8.1,-c[1]);S.add(m)}
}
// ---------- finish building meshes
for(const b of cells.values()){const g=new T.BufferGeometry;for(const[n,a,s]of[['position',b.p,3],['normal',b.n,3],['uv',b.u,2],['color',b.c,3]])g.setAttribute(n,new T.BufferAttribute(new Float32Array(a),s));const m=new T.Mesh(g,M[b.m]);m.castShadow=b.m!='kerb';m.receiveShadow=true;m.matrixAutoUpdate=false;S.add(m)}cells.clear();
// ---------- trees, placed where the photo shows greenery
// a crown is a handful of round clumps, each a ball of leaf cards, held up by a thin bent trunk with a branch to every clump
function treeGeo(lobes,per,size,shrub,sd,tone,flat=.78){const p=[],q=[],u=[],c=[],ix=[];let r=sd;const R1=()=>(r=(r*16807)%2147483647)/2147483647;for(let i=0;i<4;i++)R1();
 const cy=shrub?.45:1.3,tube=(a,b,w0,w1,n)=>{const d=b.clone().sub(a),x=new T.Vector3(0,0,1).cross(d).normalize(),z=d.clone().normalize().cross(x);for(let i=0;i<n;i++){const k=p.length/3;for(const[t,o,w]of[[i,a,w0],[i+1,a,w0],[i+1,b,w1],[i,b,w1]]){const e=t*2*PI/n,v=x.clone().multiplyScalar(Math.cos(e)).addScaledVector(z,Math.sin(e));p.push(o.x+v.x*w,o.y+v.y*w,o.z+v.z*w);q.push(v.x,v.y,v.z);u.push(.02,.98);c.push(1,1,1)}ix.push(k,k+1,k+2,k,k+2,k+3)}};
 const C=[];for(let i=0;i<lobes;i++){const f=lobes>1?(i+.5)/lobes:.5,y=1-1.7*f,a=i*2.39996+sd,rr=Math.sqrt(Math.max(0,1-y*y)),e=lobes>1?(shrub?.34:.56)*(.82+R1()*.36):0;C.push([new T.Vector3(Math.cos(a)*rr*e,cy+y*flat*e,Math.sin(a)*rr*e),.3+R1()*.12])}
 if(!shrub){const V=(x,y,z)=>new T.Vector3(x,y,z),k1=V((R1()-.5)*.1,.5,(R1()-.5)*.1),k2=V((R1()-.5)*.16,.86,(R1()-.5)*.16);if(per==1)tube(V(0,-.15,0),k2,.065,.04,4);else{tube(V(0,-.15,0),k1,.07,.05,6);tube(k1,k2,.05,.04,5);for(const[o]of C)if(lobes>3||o.y>cy)tube(k2,o.clone().lerp(k2,.12),.03,.01,3)}}
 let n=0;for(const[o,R]of C)for(let i=0;i<per;i++,n++){const y=1-2*(i+.5)/per,a=i*2.39996+n,rr=Math.sqrt(1-y*y),d=new T.Vector3(Math.cos(a)*rr,y*.85,Math.sin(a)*rr),m=new T.Matrix4().makeRotationFromEuler(new T.Euler(R1()*6,R1()*6,R1()*6)),z=size*(.82+R1()*.36)/2,A=new T.Vector3(z,0,0).applyMatrix4(m),B=new T.Vector3(0,z,0).applyMatrix4(m),e=o.clone().addScaledVector(d,R*(per>2?1:.4)),k=p.length/3,H=(e.y-cy)/flat,out=Math.min(1,Math.hypot(e.x,H,e.z)/.85),sh=(.5+.32*(H*.5+.5)+.3*out*out)*(.86+R1()*.28);
  for(const[s,t]of[[-1,-1],[1,-1],[1,1],[-1,1]]){const v=e.clone().addScaledVector(A,s).addScaledVector(B,t);p.push(v.x,v.y,v.z);const nn=v.clone().sub(o).multiplyScalar(1.3).add(new T.Vector3(v.x,v.y-cy+.35,v.z)).normalize();q.push(nn.x,nn.y,nn.z);u.push(.06+(s+1)*.44,.06+(t+1)*.44);const w=tone?tone(n,sh,H):[sh*(.94+.12*(n%3)/2),sh,sh*.92];c.push(...w)}ix.push(k,k+1,k+2,k,k+2,k+3)}
 const g=new T.BufferGeometry;for(const[a,b,s]of[['position',p,3],['normal',q,3],['uv',u,2],['color',c,3]])g.setAttribute(a,new T.BufferAttribute(new Float32Array(b),s));g.setIndex(ix);return g}
const leafM=LM({map:leafT,alphaTest:.42,side:2,vertexColors:true});const leafShade=leafy=>s=>{s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>','float faceDirection=1.;vec3 normal=normalize(vNormal);vec3 nonPerturbedNormal=normal;');if(leafy)s.fragmentShader=s.fragmentShader.replace('#include <alphatest_fragment>',`#include <alphatest_fragment>
if(vMapUv.x>.05){vec3 gn=normalize(cross(dFdx(vViewPosition),dFdy(vViewPosition)));if(abs(dot(gn,normalize(vViewPosition)))<.3)discard;}`).replace('#include <color_fragment>','#include <color_fragment>\nif(vMapUv.x<.04&&vMapUv.y>.96)diffuseColor.rgb=vec3(.15,.105,.07);')};leafM.onBeforeCompile=leafShade(1);leafM.customProgramCacheKey=()=>'leaf';
const palmT=(()=>{const[c,g]=cv(256,64);g.strokeStyle='#cfe08a';g.lineWidth=5;g.beginPath();g.moveTo(0,32);g.lineTo(256,32);g.stroke();for(let x=4;x<252;x+=5){const l=30*Math.sin(Math.min(1,(256-x)/150)*1.57)*Math.min(1,.35+x/70);g.strokeStyle=`rgb(${130+rnd()*60|0},${180+rnd()*70|0},80)`;g.lineWidth=3;for(const s of[-1,1]){g.beginPath();g.moveTo(x,32);g.lineTo(x+14,32+s*l);g.stroke()}}return tex(c,false)})(),palmM=LM({map:palmT,alphaTest:.35,side:2,vertexColors:true});palmM.onBeforeCompile=leafShade(0);
const palm=(()=>{const p=[],n=[],u=[],c=[],ix=[];for(let i=0;i<7;i++){const k=p.length/3;for(const[t,y,w]of[[i,-.3,.34],[i+1,-.3,.34],[i+1,8,.2],[i,8,.2]]){const a=t*2*PI/7;p.push(Math.cos(a)*w,y,Math.sin(a)*w);n.push(Math.cos(a),0,Math.sin(a));u.push(.5,.5);c.push(.42,.3,.24)}ix.push(k,k+1,k+2,k,k+2,k+3)}for(let f=0;f<20;f++){const a=f*2.4,up=.95-f*.085,C=Math.cos(a),s=Math.sin(a);let r=.1,y=8;for(let q=0;q<4;q++){const an=up-q*.52,r2=r+Math.cos(an)*1.15,y2=y+Math.sin(an)*1.15,k=p.length/3,w=.62;for(const[R1,Y,sd,U]of[[r,y,-1,q/4],[r2,y2,-1,(q+1)/4],[r2,y2,1,(q+1)/4],[r,y,1,q/4]]){p.push(C*R1-s*sd*w,Y,s*R1+C*sd*w);n.push(C*.3,.95,s*.3);u.push(U,(sd+1)/2);c.push(.8,.95,.75)}ix.push(k,k+1,k+2,k,k+2,k+3);r=r2;y=y2}}const g=new T.BufferGeometry;for(const[a,b,s]of[['position',p,3],['normal',n,3],['uv',u,2],['color',c,3]])g.setAttribute(a,new T.BufferAttribute(new Float32Array(b),s));g.setIndex(ix);return g})();
const near=[treeGeo(8,6,.62,0,3),treeGeo(7,6,.68,0,71),treeGeo(4,4,.72,1,19)],far=[treeGeo(6,1,1.35,0,5),treeGeo(6,1,1.4,0,9),treeGeo(3,1,1.3,1,8)];near.push(treeGeo(9,5,.6,0,29),palm);far.push(treeGeo(7,1,1.2,0,31),palm);
// flame tree: wide flat crown, mostly orange-red. Plantain: a clump of broad torn leaves near houses
{const red=(i,s,h)=>i%5&&h>-.35?[2.3*s,(.36+.2*(i%3))*s,.12*s]:[.62*s,.9*s,.3*s];near.push(treeGeo(9,6,.62,0,43,red,.36));far.push(treeGeo(8,1,1.25,0,43,red,.36));
 const g=(stems,leaves)=>{const p=[],n=[],u=[],c=[],ix=[],q4=(v,k)=>{const o=p.length/3;for(const a of v){p.push(...a);n.push(a[0]*.3,1,a[2]*.3);u.push(0,0);c.push(...k)}ix.push(o,o+1,o+2,o,o+2,o+3)};for(let s=0;s<stems;s++){const sx=s?Math.cos(s*2.4)*.55:0,sz=s?Math.sin(s*2.4)*.55:0,H=.62+.12*(s%2);for(let i=0;i<5;i++){const a=i*1.2566,b=a+1.2566,w=.1;q4([[sx+Math.cos(a)*w,-.1,sz+Math.sin(a)*w],[sx+Math.cos(b)*w,-.1,sz+Math.sin(b)*w],[sx+Math.cos(b)*w*.6,H,sz+Math.sin(b)*w*.6],[sx+Math.cos(a)*w*.6,H,sz+Math.sin(a)*w*.6]],[.55,.52,.28])}
  for(let f=0;f<leaves;f++){const a=f*2.4+s,C=Math.cos(a),Z=Math.sin(a);let r=0,y=H-.03;for(let k=0;k<3;k++){const up=1.05-f*.09-k*.75,r2=r+Math.cos(up)*.34,y2=y+Math.sin(up)*.34,w1=[.03,.16,.15][k],w2=[.16,.15,.02][k],e=.8+.2*(f%2);q4([[sx+C*r-Z*w1,y,sz+Z*r+C*w1],[sx+C*r2-Z*w2,y2,sz+Z*r2+C*w2],[sx+C*r2+Z*w2,y2,sz+Z*r2-C*w2],[sx+C*r+Z*w1,y,sz+Z*r-C*w1]],[.3*e,.62*e,.14*e]);r=r2;y=y2}}}
  const o=new T.BufferGeometry;for(const[a,b,s]of[['position',p,3],['normal',n,3],['uv',u,2],['color',c,3]])o.setAttribute(a,new T.BufferAttribute(new Float32Array(b),s));o.setIndex(ix);return o};near.push(g(4,8));far.push(g(2,5))}
const plainM=LM({vertexColors:true,side:2});plainM.onBeforeCompile=leafShade(0);
const house=(x,y)=>list.near(x,y,9);
const TC=170,tcell=new Map;
const plant=(x,y,k,r,h)=>{put(tcell,Math.floor(x/TC)+','+Math.floor(y/TC)+','+k,[x,y,r,h]);put(grid,cell(x,y),[x,y,x+.01,y,.3])},GP=D.gates[0].p;for(const[x,y,k,r,h]of Landmarks.plants)if(!at(x,y))plant(x,y,k,r,h);for(const o of list)if(o.yard){const L=o.front[2];for(let q=1;q<L;q+=1.5)if(Math.abs(q-L/2)>3&&Math.abs(q-L*.2)>2.4&&Math.abs(q-L*.8)>2.4){const p=inFront(o,q,17.6);if(!busy(...p))plant(...p,2,.95,.95)}for(const[q,d,r]of[[-5,13,5.2],[L+4,20,4.6],[L*.36,23,5.6]]){const p=inFront(o,q,d);if(!busy(...p)&&!at(...p))plant(...p,3,r,r*1.15)}}for(let x=70;x<180;x+=6.5)if(Math.abs(x-124)>10)plant(x,-87,3,1.25,4.6+rnd()*1.2);
// the photo shows crowns, not trunks, so a trunk that lands on a road or wall is moved to the nearest free ground, or left out
const root=(x,y)=>{for(let d=0;d<6;d+=1)for(let a=0;a<(d?10:1);a++){const u=x+Math.cos(a*PI/5)*d,v=y+Math.sin(a*PI/5)*d;if(!busy(u,v))return[u,v]}return null};
for(let i=0;i<D.trees.length;i+=3){const at0=root(D.trees[i]/10,D.trees[i+1]/10);if(!at0)continue;const[x,y]=at0,r=D.trees[i+2]/10,gx=x-GP[0],gy=y-GP[1];if(x>62&&x<184&&y<-74&&y>-95)continue;if(Math.hypot(x-D.fountain[0],y-D.fountain[1])<9)continue;if(gx>-45&&gx<75&&Math.abs(gy-gx*.108)<(gx>4?23:12))continue;if(gx>-45&&gx<48&&gy<-10&&gy>-75){if(r>1.5)plant(x,y,4,.85+rnd()*.35,.8+rnd()*.5);continue}const k=r<1.9?(rnd()<.3&&house(x,y)?6:2):r>2.6&&rnd()<.035?5:rnd()<.55?0:1,h=k==6?1.9+rnd()*.9:k==5?r*.95:k==2?r*(.95+rnd()*.3):Math.max(2.7,r*(1.05+rnd()*.35));put(tcell,Math.floor(x/TC)+','+Math.floor(y/TC)+','+k,[x,y,k==6?1.7+rnd()*.5:r,h]);if(k!=2)put(grid,cell(x,y),[x,y,x+.01,y,.25])}
const groves=[],dm=new T.Object3D,tc=new T.Color;
for(const[k,a]of tcell){const[i,j,t]=k.split(',').map(Number),mt=t==4?palmM:t==6?plainM:leafM,n=new T.InstancedMesh(near[t],mt,a.length),f=new T.InstancedMesh(far[t],mt,a.length);a.forEach(([x,y,r,h],q)=>{dm.position.set(x,hz(x,y)-.05,-y);dm.rotation.y=rnd()*7;dm.scale.set(r,h,r);dm.updateMatrix();n.setMatrixAt(q,dm.matrix);f.setMatrixAt(q,dm.matrix);t>4?tc.setScalar(.75+rnd()*.25):t==4?tc.setHSL(.23+rnd()*.04,.4,.34+rnd()*.08):t==3?tc.setHSL(.27+rnd()*.03,.42,.19+rnd()*.05):tc.setHSL(.2+rnd()*.1,.34+rnd()*.18,.27+rnd()*.13);n.setColorAt(q,tc);f.setColorAt(q,tc)});n.castShadow=true;n.receiveShadow=true;n.visible=false;for(const m of[n,f]){m.matrixAutoUpdate=false;m.computeBoundingSphere();S.add(m)}groves.push({n,f,x:(i+.5)*TC,y:(j+.5)*TC})}
// ---------- grass close to the player
const tuftN=1500,tuft=(()=>{const[c,g]=cv(64);for(let i=0;i<26;i++){const x=6+rnd()*52;g.strokeStyle=`hsl(${46+rnd()*30},38%,${26+rnd()*24}%)`;g.lineWidth=2.6;g.beginPath();g.moveTo(x,64);g.quadraticCurveTo(x+(rnd()-.5)*8,34,x+(rnd()-.5)*24,6+rnd()*26);g.stroke()}const a=new T.PlaneGeometry(.9,.42);a.translate(0,.2,0);const p=[],n=[],u=[],ix=[];for(const r of[0,1.6]){const b=a.clone().rotateY(r),k=p.length/3;p.push(...b.attributes.position.array);for(let i=0;i<4;i++)n.push(0,1,0);u.push(...b.attributes.uv.array);ix.push(...[...b.index.array].map(v=>v+k))}const g2=new T.BufferGeometry;g2.setAttribute('position',new T.Float32BufferAttribute(p,3));g2.setAttribute('normal',new T.Float32BufferAttribute(n,3));g2.setAttribute('uv',new T.Float32BufferAttribute(u,2));g2.setIndex(ix);const m=LM({map:tex(c,false),alphaTest:.4,side:2});m.onBeforeCompile=leafShade(0);const o=new T.InstancedMesh(g2,m,tuftN);o.frustumCulled=false;o.receiveShadow=true;S.add(o);return o})();
const placed=Scenery.place({S,D,LM,glow,roads,list,pts,hz,busy,at,inside,put,grid,cell,seg,rnd,cv,tex,night,rides:actors.rides});
let tx=1e9,ty=1e9;function grass(x,y){if(Math.hypot(x-tx,y-ty)<4)return;tx=x;ty=y;let n=0;const s=1.25,R0=30,a=Math.floor((x-R0)/s),b=Math.floor((y-R0)/s);for(let i=a;i<a+2*R0/s&&n<tuftN;i++)for(let j=b;j<b+2*R0/s&&n<tuftN;j++){const h=Math.abs(Math.sin(i*127.1+j*311.7)*43758.5)%1,px=(i+h)*s,py=(j+(h*7.7)%1)*s;if((px-x)**2+(py-y)**2>R0*R0||busy(px,py)||!green(px,py))continue;dm.position.set(px,hz(px,py)-.02,-py);dm.rotation.y=h*40;const k=.4+(h*13)%1*.6;dm.scale.set(k,k,k);dm.updateMatrix();tuft.setMatrixAt(n++,dm.matrix)}tuft.count=n;tuft.instanceMatrix.needsUpdate=true}
// ---------- the student, a walking model with real recorded movement (see actors.js)
const man=actors.student,me=man.root;S.add(me);
// ---------- play
const g0=D.gates[0],P={x:g0.p[0]-Math.cos(g0.a)*11,y:g0.p[1]-Math.sin(g0.a)*11,z:0,vz:0,yaw:g0.a,pit:.16,face:g0.a,mode:0,h:90};let run=false,jump=false,playing=false,air=false;
const floor=(x,y)=>Math.max(hz(x,y)+(busy(x,y)?.12:0),standZ(x,y));P.z=floor(P.x,P.y);
const key={},joy={x:0,y:0};
// pushes a round body out of walls. s[4] is the size of a post or trunk, s[5] marks a wall that is lifted (a vehicle being driven)
function push(Q,r){for(let k=0;k<2;k++)for(let i=-1;i<2;i++)for(let j=-1;j<2;j++)for(const s of grid.get(cell(Q.x+i*CG*.5,Q.y+j*CG*.5))||[]){if(s[5])continue;const dx=s[2]-s[0],dy=s[3]-s[1],t=Math.max(0,Math.min(1,((Q.x-s[0])*dx+(Q.y-s[1])*dy)/(dx*dx+dy*dy||1))),ex=Q.x-s[0]-dx*t,ey=Q.y-s[1]-dy*t,d=Math.hypot(ex,ey),q=s[4]?s[4]+(r>.6?r-.3:0):r;if(d<q&&d>1e-5){Q.x+=ex/d*(q-d);Q.y+=ey/d*(q-d)}}}
const solve=r=>push(P,r),lim=()=>{P.x=Math.min(Math.max(P.x,X0+30),X0+IW-60);P.y=Math.min(Math.max(P.y,Y0-IH+60),Y0-30)},wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
const vel={x:0,y:0};let turning=0,drive=null,looked=0;
function step(dt){let f=joy.y+(key.KeyW||key.ArrowUp?1:0)-(key.KeyS||key.ArrowDown?1:0),s=joy.x+(key.KeyD||key.ArrowRight?1:0)-(key.KeyA||key.ArrowLeft?1:0);looked+=dt;
 if(drive&&P.mode!=2)return steer(dt,Math.max(-1,Math.min(1,f)),Math.max(-1,Math.min(1,s)));
 const m=Math.hypot(f,s);if(m>1){f/=m;s/=m}
 const fast=run||key.ShiftLeft||key.ShiftRight,c=Math.cos(P.yaw),n=Math.sin(P.yaw),vx=c*f+n*s,vy=n*f-c*s;
 if(P.mode==2){const v=fast?110:42;P.x+=vx*v*dt;P.y+=vy*v*dt;P.h=Math.max(6,Math.min(600,P.h+((jump||key.Space?1:0)-(key.KeyC?1:0))*40*dt));lim();return 0}
 // a light push on the stick walks, a full push jogs, Run sprints. Speed builds up and dies away as it does for a real body
 const p=Math.min(1,m),v=p<.08?0:fast?6.2:p<.6?1.45:1.45+(p-.6)/.4*1.95,e=Math.min(1,dt*(air?1.5:v?7:10));vel.x+=((p<.08?0:vx/(p||1)*v)-vel.x)*e;vel.y+=((p<.08?0:vy/(p||1)*v)-vel.y)*e;let sp=Math.hypot(vel.x,vel.y);if(sp<.04&&!v)sp=vel.x=vel.y=0;
 const ax=P.x,ay=P.y,k=Math.ceil(sp*dt/.2)||1;if(sp)for(let i=0;i<k;i++){const ox=P.x,oy=P.y;P.x+=vel.x*dt/k;P.y+=vel.y*dt/k;if(floor(P.x,P.y)>P.z+.95){P.x=ox;P.y=oy}solve(.42)}lim();
 const g=floor(P.x,P.y);if((jump||key.Space)&&!air){P.vz=4.8;air=true}if(air){P.z+=P.vz*dt;P.vz-=12*dt;if(P.z<=g){P.z=g;air=false;P.vz=0}}else if(P.z-g>1){air=true}else P.z+=(g-P.z)*Math.min(1,dt*14);
 turning=0;if(sp>.1){const d=wrap(Math.atan2(vel.y,vel.x)-P.face),q=d*Math.min(1,dt*9);P.face+=q;turning=dt?q/dt:0}
 return Math.min(sp,Math.hypot(P.x-ax,P.y-ay)/(dt||1)+.3)} // legs slow down against a wall
// ---------- driving. drive = {o: the parked vehicle's record, k: its kind, car: the moving model, v: speed, a: heading, st: front wheels}
function reach(){let b=null,bd=1.7;if(drive||P.mode==2)return null;for(const o of placed.rides){const dx=P.x-o.x,dy=P.y-o.y;if(Math.abs(dx)>6||Math.abs(dy)>6)continue;const k=actors.rides[o.type],c=Math.cos(o.a),s=Math.sin(o.a),u=Math.max(0,Math.abs(dx*c+dy*s)-k.long/2),w=Math.max(0,Math.abs(dy*c-dx*s)-k.wide/2),d=Math.hypot(u,w);if(d<bd){bd=d;b=o}}return b}
function board(o){const k=actors.rides[o.type],car=k.make(o.c);o.gone=true;for(const w of o.segs)w[5]=1;Scenery.moved(o);S.add(car.g);drive={o,k,car,v:0,a:o.a,st:0,z:o.z,pit:0,rol:0,spin:0};P.x=o.x;P.y=o.y;P.yaw=o.a;P.pit=.2;looked=9;vel.x=vel.y=0;air=false;hudT=0;buttons()}
function leave(){const{o,k,car,a}=drive;Object.assign(o,{x:P.x,y:P.y,z:drive.z,a,pitch:drive.pit,gone:false});placed.solid(o);Scenery.moved(o);S.remove(car.g);drive=null;
 const c=Math.cos(a),s=Math.sin(a);for(const[u,v]of[[.2,1],[.2,-1],[-1,0],[1,0]]){const x=o.x+c*u*(v?1:k.long/2+.8)-s*v*(k.wide/2+.6),y=o.y+s*u*(v?1:k.long/2+.8)+c*v*(k.wide/2+.6),t={x,y};push(t,.42);if(!at(x,y)&&Math.hypot(t.x-x,t.y-y)<.25){P.x=x;P.y=y;break}}
 P.z=floor(P.x,P.y);P.face=a+PI/2;P.pit=.12;hudT=0;buttons()}
const hit={x:0,y:0};
function steer(dt,f,s){const d=drive,k=d.k,stop=jump||key.Space,tar=busy(P.x,P.y),top=k.top*(tar?1:.5);
 let a=f>.05?(d.v<-.3?9:k.pull*f*Math.max(0,1-d.v/top)):f<-.05?(d.v>.3?-9*-f:-2.6*-f*Math.max(0,1+d.v/5)):0;a-=Math.sign(d.v)*Math.min(Math.abs(d.v)/(dt||1),(stop?11:0)+(f?0:.9)+(Math.abs(d.v)>top?4:0));d.v+=a*dt;if(stop&&Math.abs(d.v)<.2)d.v=0;
 d.st+=(-s*.6/(1+Math.abs(d.v)*.085)-d.st)*Math.min(1,dt*7);
 const n=Math.ceil(Math.abs(d.v)*dt/.3)||1;for(let i=0;i<n&&d.v;i++){const go=d.v*dt/n,ox=P.x,oy=P.y,oa=d.a;d.a+=go/k.base*Math.tan(d.st);const c=Math.cos(d.a),q=Math.sin(d.a);P.x+=c*go;P.y+=q*go;
  let bx=0,by=0;const R=k.wide/2+.04,E=k.long/2-R;for(const e of[E,0,-E]){hit.x=P.x+c*e+bx;hit.y=P.y+q*e+by;const hx=hit.x,hy=hit.y;push(hit,R);const mx=hit.x-hx,my=hit.y-hy;if(mx||my){bx+=mx;by+=my;if(e)d.a+=(my*c-mx*q)/e*.35}}
  const b=Math.hypot(bx,by);if(b>1e-4){P.x+=bx;P.y+=by;d.v*=1-.85*Math.min(1,Math.abs(bx*c+by*q)/Math.abs(go))}
  const e=Math.sign(go)*k.long*.45;if(floor(P.x+Math.cos(d.a)*e,P.y+Math.sin(d.a)*e)>d.z+.35*k.long){P.x=ox;P.y=oy;d.a=oa;d.v=0}}
 lim();const c=Math.cos(d.a),q=Math.sin(d.a),h=(u,v)=>floor(P.x+c*u-q*v,P.y+q*u+c*v),l=k.base/2,w=k.wide*.42,F=(h(l,w)+h(l,-w))/2,B=(h(-l,w)+h(-l,-w))/2,Lf=(h(l,w)+h(-l,w))/2,Rt=(h(l,-w)+h(-l,-w))/2,e=Math.min(1,dt*12)||1;
 d.z+=((F+B)/2-d.z)*e;d.pit+=(Math.atan2(F-B,k.base)-d.pit)*e;d.rol+=(Math.atan2(Rt-Lf,2*w)-d.rol)*e;P.z=d.z;P.face=d.a;d.spin=d.v*dt;
 if(looked>1.1&&Math.abs(d.v)>.8){P.yaw+=wrap(d.a-P.yaw)*Math.min(1,dt*(1.6+Math.abs(d.v)*.12));if(P.mode==0)P.pit+=(.17-P.pit)*Math.min(1,dt*1.5)}
 const lean=Math.max(-.05,Math.min(.05,d.v*d.v*Math.tan(d.st)/k.base*.006)),dip=Math.max(-.03,Math.min(.03,a*.004)),g=d.car.g;g.position.set(P.x,d.z,-P.y);g.rotation.order='YZX';g.rotation.set(d.rol,d.a,d.pit);d.car.body.rotation.set(lean,0,dip);d.car.roll(d.spin);d.car.steer(d.st);return 0}
// parked vehicles that would hide the view: the camera stays on this side of them
let around=[],ax=1e9,ay=1e9;const hidden=(x,y,z)=>{if(Math.hypot(P.x-ax,P.y-ay)>2){ax=P.x;ay=P.y;around=placed.rides.filter(o=>Math.abs(o.x-ax)<12&&Math.abs(o.y-ay)<12)}
 return around.some(o=>{if(o.gone)return false;const k=actors.rides[o.type],c=Math.cos(o.a),s=Math.sin(o.a),dx=x-o.x,dy=y-o.y;return z<o.z+k.high&&Math.abs(dx*c+dy*s)<k.long/2+.25&&Math.abs(dy*c-dx*s)<k.wide/2+.25})};
const look=new T.Vector3,cp=new T.Vector3;let tour=0;
function camera(mv){if(!playing){tour+=.0016;const[a,b]=D.sc,r=250,x=a+Math.cos(tour-1.9)*r,y=b+Math.sin(tour-1.9)*r;cam.position.set(x,hz(a,b)+95,-y);cam.lookAt(a,hz(a,b)-25,-b);me.visible=false;return[a,b]}
 const c=Math.cos(P.yaw),s=Math.sin(P.yaw);me.visible=P.mode==0&&(!drive||!!drive.k.open);
 if(drive&&P.mode<2){const k=drive.k,cq=Math.cos(P.pit);if(P.mode==1){const[u,v,h]=k.eye,x=P.x+Math.cos(drive.a)*u-Math.sin(drive.a)*v,y=P.y+Math.sin(drive.a)*u+Math.cos(drive.a)*v,z=drive.z+h+Math.sin(drive.pit)*u;cam.position.set(x,z,-y);cam.lookAt(x+c*cq,z-Math.sin(P.pit)+.06,-(y+s*cq));return[P.x+c*40,P.y+s*40]}
  let d=k.long+3.4;const top=k.high+.1;for(let t=2;t<=d;t+=.4){const x=P.x-c*cq*t,y=P.y-s*cq*t;if(at(x,y)||floor(x,y)>drive.z+top+Math.sin(P.pit)*t-.2||hidden(x,y,drive.z+top+Math.sin(P.pit)*t)){d=Math.max(2.6,t-.5);break}}
  cam.position.set(P.x-c*cq*d,drive.z+top+Math.sin(P.pit)*d,-(P.y-s*cq*d));look.set(P.x+c*4,drive.z+top-.25-Math.sin(P.pit)*2.5,-(P.y+s*4));cam.lookAt(look);return[P.x+c*40,P.y+s*40]}
 if(P.mode==2){const z=hz(P.x,P.y)+P.h,q=P.pit+.35;cam.position.set(P.x,z,-P.y);cam.lookAt(P.x+c*Math.cos(q),z-Math.sin(q),-(P.y+s*Math.cos(q)));return[P.x+c*60,P.y+s*60]}
 if(P.mode==1){const z=P.z+1.64+(air?0:(man.hips()-.93)*.7);cam.position.set(P.x,z,-P.y);cam.lookAt(P.x+c*Math.cos(P.pit),z-Math.sin(P.pit),-(P.y+s*Math.cos(P.pit)));return[P.x+c*30,P.y+s*30]}
 let d=4.3;const cq=Math.cos(P.pit),ez=P.z+1.55;for(let t=.6;t<=4.3;t+=.3){const x=P.x-c*cq*t,y=P.y-s*cq*t;if(at(x,y)||floor(x,y)>ez+Math.sin(P.pit)*t-.15||hidden(x+s*.3,y-c*.3,ez+Math.sin(P.pit)*t)){d=Math.max(.9,t-.4);break}}
 cp.set(P.x-c*cq*d+s*.45,ez+Math.sin(P.pit)*d,-(P.y-s*cq*d-c*.45));if(d<1.3)me.visible=false;cam.position.copy(cp);look.set(P.x+c*3,ez-Math.sin(P.pit)*2.2,-(P.y+s*3));cam.lookAt(look);return[P.x+c*30,P.y+s*30]}
function pose(dt,mv){if(drive){if(drive.k.open){const[u,v,h]=drive.k.seat,c=Math.cos(drive.a),s=Math.sin(drive.a);man.sit();me.position.set(P.x+c*u-s*v,drive.z+h-man.hips()+.07,-(P.y+s*u+c*v));me.rotation.y=drive.a}return}
 me.position.set(P.x,P.z,-P.y);me.rotation.y=P.face;if(me.visible||!playing||P.mode==1)man.animate(dt,mv,air,turning)}
// ---------- name boards over buildings
const named=list.filter(o=>o.name),boards=[];
for(const o of named){const w=Math.min(17,4+o.name.length*.33);boards.push({o,w,m:null})}
const extra=[{name:'Akanu Ibiam Stadium',x:D.sc[0],y:D.sc[1]},{name:'Seated arena',x:D.arena[0],y:D.arena[1]},...D.gates.map(g=>({name:g.n+(g.ok?'':' (position estimated)'),x:g.p[0],y:g.p[1]}))];
let hudT=0;function hud(){buttons();let b=null,bd=1e9;for(const o of list){const d=Math.hypot(o.x-P.x,o.y-P.y);if(d>120)continue;let e=1e9;o.r.forEach((p,i)=>{const q=o.r[(i+1)%o.r.length],dx=q[0]-p[0],dy=q[1]-p[1],t=Math.max(0,Math.min(1,((P.x-p[0])*dx+(P.y-p[1])*dy)/(dx*dx+dy*dy||1)));e=Math.min(e,Math.hypot(P.x-p[0]-dx*t,P.y-p[1]-dy*t))});if(e<bd){bd=e;b=o}}
 let n='',near=1e9;for(const q of[...extra,...named]){const d=Math.hypot(q.x-P.x,q.y-P.y)-(q.r?Math.sqrt(q.area)/2:q.name[0]=='A'?70:15);if(d<near){near=d;n=q.name}}
 let rn='';for(const r of roads)if(r.n)for(let i=1;i<r.p.length;i++){const[p,q]=[r.p[i-1],r.p[i]],dx=q[0]-p[0],dy=q[1]-p[1],t=Math.max(0,Math.min(1,((P.x-p[0])*dx+(P.y-p[1])*dy)/(dx*dx+dy*dy||1)));if(Math.hypot(P.x-p[0]-dx*t,P.y-p[1]-dy*t)<9)rn=r.n}
 $('wn').textContent=near<28?n:rn||(near<140?'Near '+n:'UNN campus');const kd=b&&D.cats[b.cat];$('wd').textContent=P.mode==2?'Drone, '+Math.round(P.h)+' m up':b&&bd<18?`${b.id}: ${kd=='unfinished'?'part-built rooms':kd}, ${b.lv} floor${b.lv>1?'s':''}${b.known==2?' (from photo)':b.known?'':' (estimate)'}`:'';if(drive&&P.mode<2)$('wd').textContent=Math.round(Math.abs(drive.v)*3.6)+' km/h';else if(P.mode<2&&b&&bd<18&&b.dep)$('wd').textContent+=' Departments: '+b.dep.slice(0,3).join(', ')+(b.dep.length>3?' and '+(b.dep.length-3)+' more':'')+'.';
 for(const q of boards){const on=playing&&P.mode==2&&Math.hypot(q.o.x-P.x,q.o.y-P.y)<320;if(on&&!q.m){q.m=new T.Sprite(new T.SpriteMaterial({map:sign(q.o.name,q.w,1.7,'#17382b','#fbf1da'),fog:false}));q.m.scale.set(q.w,1.7,1);q.m.position.set(q.o.x,hz(q.o.x,q.o.y)+q.o.H+6,-q.o.y);S.add(q.m)}if(q.m)q.m.visible=on}
 const c=$('mini').firstChild,g=c.getContext('2d'),R2=170;g.fillStyle='#d9cba4';g.fillRect(0,0,232,232);g.drawImage(mapC,mx(P.x)-R2*MS,my(P.y)-R2*MS,2*R2*MS,2*R2*MS,0,0,232,232);g.save();g.translate(116,116);g.rotate(-P.yaw);g.fillStyle='#a8182f';g.strokeStyle='#fff';g.lineWidth=4;g.beginPath();g.moveTo(18,0);g.lineTo(-12,12);g.lineTo(-6,0);g.lineTo(-12,-12);g.closePath();g.stroke();g.fill();g.restore()}
// ---------- loop
const fit=()=>{R.setPixelRatio(pr);R.setSize(innerWidth,innerHeight,false);cam.aspect=innerWidth/innerHeight;cam.fov=innerHeight>innerWidth?70:58;cam.updateProjectionMatrix()};addEventListener('resize',fit);fit();
let last=0,slow=0,fr=0,fs=0,paused=false;
function frame(dt){const mv=playing?step(dt):0;pose(dt,mv);const[fx,fy]=camera(mv),high=!playing||P.mode==2;S.fog.near=high?500:150;S.fog.far=high?2600:1050;
 for(const g of groves){const d=Math.hypot(g.x-cam.position.x,g.y+cam.position.z)+(high?80:0);g.n.visible=d<(slow>1?130:215);g.f.visible=!g.n.visible&&d<(high?2400:1100)}
 Scenery.update(fx,fy,high,LU.uL.value);if(drive)LU.uL.value[7].set(P.x+Math.cos(drive.a)*8,drive.z+3,-(P.y+Math.sin(drive.a)*8));hills.follow(cam.position);grass(P.x,P.y);tuft.visible=!high;const w=high?230:80,sc=sun.shadow.camera;if(sc.right!=w){sc.left=sc.bottom=-w;sc.right=sc.top=w;sc.far=900;sc.updateProjectionMatrix()}
 const z=hz(fx,fy);sun.target.position.set(Math.round(fx),z,-Math.round(fy));sun.position.copy(sun.target.position).addScaledVector(sd,high?420:200);sky.position.copy(cam.position);R.render(S,cam)}
function loop(t){requestAnimationFrame(loop);if(paused||!$('map').hidden)return;const dt=Math.min(.06,(t-last)/1000||.016);last=t;frame(dt);if(playing&&t-hudT>220){hudT=t;hud()}
 fs+=dt;if(++fr==90){const f=fr/fs;fr=fs=0;if(f<25&&slow<4){slow++;if(slow==2){sun.shadow.mapSize.set(1024,1024);sun.shadow.map?.dispose();sun.shadow.map=null}else if(slow==4)sun.castShadow=false;else{pr=Math.max(.7,pr*.75);fit()}}}}
// ---------- controls
const V=$('view'),pt=new Map;
const stick=(x,y)=>{const b=$('stick').getBoundingClientRect(),dx=(x-b.left-b.width/2)/50,dy=(y-b.top-b.height/2)/50,m=Math.max(1,Math.hypot(dx,dy));joy.x=dx/m;joy.y=-dy/m;$('nub').style.transform=`translate(${dx/m*38}px,${dy/m*38}px)`};
V.addEventListener('pointerdown',e=>{if(!playing)return;V.setPointerCapture(e.pointerId);const j=e.pointerType!='mouse'&&e.clientX<innerWidth*.45&&e.clientY>innerHeight*.4&&![...pt.values()].some(p=>p.j);pt.set(e.pointerId,{x:e.clientX,y:e.clientY,j});if(j)stick(e.clientX,e.clientY)});
V.addEventListener('pointermove',e=>{const p=pt.get(e.pointerId);if(!p)return;if(p.j)return stick(e.clientX,e.clientY);looked=0;P.yaw-=(e.clientX-p.x)*.0052;P.pit=Math.max(-.6,Math.min(1.25,P.pit+(e.clientY-p.y)*.004));p.x=e.clientX;p.y=e.clientY});
for(const n of['pointerup','pointercancel'])V.addEventListener(n,e=>{const p=pt.get(e.pointerId);pt.delete(e.pointerId);if(p?.j){joy.x=joy.y=0;$('nub').style.transform=''}});
addEventListener('keydown',e=>{if(e.target.id=='find')return;key[e.code]=1;if(/Arrow|Space/.test(e.code)&&playing)e.preventDefault();if(e.code=='KeyM'&&playing)openMap();if((e.code=='KeyF'||e.code=='KeyE')&&playing&&!e.repeat)use()});addEventListener('keyup',e=>key[e.code]=0);addEventListener('blur',()=>{for(const k in key)key[k]=0});
$('run').onclick=()=>{run=!run;$('run').setAttribute('aria-pressed',run)};
$('jump').addEventListener('pointerdown',()=>jump=true);for(const n of['pointerup','pointercancel','pointerleave'])$('jump').addEventListener(n,()=>jump=false);
const use=()=>{if(drive)leave();else{const o=reach();if(o)board(o)}};$('use').onclick=use;
const NAME={sedan:'car',suv:'jeep',bus:'bus',keke:'keke'};
function buttons(){const o=reach();$('use').hidden=!(drive&&P.mode<2)&&!o;$('use').textContent=drive?'Get out':o?'Drive '+NAME[o.type]:'';$('jump').textContent=P.mode==2?'Rise':drive?'Brake':'Jump';$('run').hidden=!!drive&&P.mode<2}
const setMode=m=>{if(drive&&m!=1&&P.mode==2){P.x=drive.car.g.position.x;P.y=-drive.car.g.position.z}P.mode=m;$('mode').textContent=['Eye view','Drone view',drive?'Drive':'Walk'][m];if(m==2){P.h=70;P.pit=.2}else{P.pit=.12;if(!drive)P.z=floor(P.x,P.y)}free();buttons()};$('mode').onclick=()=>setMode((P.mode+1)%3);// Follows Nsukka's own clock (one hour ahead of world time) until the player picks a time. The app also has the real sun, moon and weather, see android/weather.gd
let own=false;const nsukka=()=>{const h=(Date.now()/36e5+1)%24;return h<6.3||h>=18.7?3:h<11?0:h<16?1:2};setInterval(()=>{if(!own&&ti!=nsukka())setTime(nsukka())},3e4);
$('time').onclick=()=>{own=true;setTime((ti+1)%4)};
// never land inside a building
function free(){if(P.mode==2||drive)return;for(let r=0;r<60;r+=1.5)for(let a=0;a<12;a++){const x=P.x+Math.cos(a*PI/6)*r,y=P.y+Math.sin(a*PI/6)*r;if(!at(x,y)){P.x=x;P.y=y;solve(.5);P.z=floor(P.x,P.y);air=false;return}}}
const go=(x,y,yaw,m)=>{if(drive){if(P.mode==2)setMode(0);leave()}vel.x=vel.y=0;P.x=x;P.y=y;if(yaw!=null)P.yaw=P.face=yaw;if(m!=null&&m!=P.mode)setMode(m);free();$('map').hidden=true;hudT=0};
const f1=n=>named.find(o=>o.name.includes(n)),to=(n,l,d=1)=>{const o=f1(n);if(!o)return;const r=Math.sqrt(o.area)*.75+14;return[l,()=>go(o.x,o.y-d*r,d>0?PI/2:-PI/2,0)]};
const LP=Landmarks.places.map(([n,x,y,a])=>[n,()=>go(x,y,a,0)]);
const PL=[['Main Gate',()=>go(g0.p[0]-Math.cos(g0.a)*11,g0.p[1]-Math.sin(g0.a)*11,g0.a,0)],['2nd Gate',()=>{const g=D.gates[1];go(g.p[0]-Math.cos(g.a)*11,g.p[1]-Math.sin(g.a)*11,g.a,0)}],...LP,['Stadium',()=>go(D.sc[0]-26,D.sc[1]-30,.75,0)],['Arena',()=>go(D.arena[0],D.arena[1]-6,PI/2,0)],['New blocks',()=>go(-520,752,-2.0,0)],['Library',()=>go(124,-112,PI/2,0)],to('Wing A','Arts'),to('Pharmaceutical','Pharmacy'),['General Studies',()=>go(-215,-262,PI/2,0)],['Admin and fountain',()=>go(83,-112,-PI/2,0)],['African Studies',()=>{const o=f1('likely spot');go(o.x,o.y+34,-PI/2,0)}],to('Eni Njoku','Hostels'),['Staff houses',()=>go(300,816,-.1,0)]].filter(Boolean);
const byId=new Map(list.map(o=>[o.id,o])),near2=o=>go(o.x,o.y-Math.sqrt(o.area)*.75-14,PI/2,0);
for(const[f,d,b]of D.dep)if(b){const o=byId.get(b);if(o)(o.dep||(o.dep=[])).push(d)}
const idx=[...D.dep.map(([f,d,b,k])=>({t:d,s:k?'':b?'Faculty of '+f+', exact rooms unknown':'Faculty of '+f+', location not known yet',o:byId.get(b),q:(d+' '+f).toLowerCase()})),...named.map(o=>({t:o.name,s:o.id,o,q:(o.name+' '+o.id).toLowerCase()}))];
$('find').oninput=()=>{const q=$('find').value.trim().toLowerCase(),r=q?idx.filter(e=>q.split(/\s+/).every(w=>e.q.includes(w))).slice(0,6):[];$('res').replaceChildren(...r.map(e=>{const b=document.createElement('button'),s=document.createElement('span');b.textContent=e.t;s.textContent=e.s;b.append(s);b.disabled=!e.o;b.onclick=()=>{$('find').blur();near2(e.o)};return b}));if(q&&!r.length)$('res').textContent='Nothing found. Try part of a name.';$('pl').hidden=!!q};
for(const[l,f]of PL){const b=document.createElement('button');b.textContent=l;b.onclick=f;$('pl').append(b)}
const[bm,bg]=cv(MW,MH);$('mc').append(bm);function openMap(){bg.drawImage(mapC,0,0);bg.fillStyle='#fff';bg.strokeStyle='#a8182f';bg.lineWidth=9;bg.beginPath();bg.arc(mx(P.x),my(P.y),15,0,7);bg.fill();bg.stroke();$('map').hidden=false}
$('mini').onclick=openMap;$('mx').onclick=()=>$('map').hidden=true;bm.onclick=e=>{const b=bm.getBoundingClientRect();go(X0+(e.clientX-b.left)/b.width*IW,Y0-(e.clientY-b.top)/b.height*IH)};
const play=()=>{playing=true;$('start').hidden=true;$('hud').hidden=false;hudT=0};$('go').onclick=play;
setTime(nsukka());setMode(0);free();
window.game={P,at,use,reach,man,get drive(){return drive},go,setMode,setTime,frame,hud,play,R,PL,openMap,list,step,joy,pause:v=>paused=v,floor,D,placed};
const h=window.claude?.hot;h?.snapshot?.(()=>({x:P.x,y:P.y,yaw:P.yaw,m:P.mode,t:ti,own,on:playing}));const st=d=>{if(d?.on){own=!!d.own;setTime(own?d.t|0:nsukka());setMode(d.m|0);go(d.x,d.y,d.yaw);play()}};h?.ready?h.ready(st):st(h?.data);
$('bar').hidden=true;$('go').disabled=false;$('go').textContent='Start at the Main Gate';requestAnimationFrame(loop)}
if(!window.THREE)fail('The 3D library did not load. Check your connection and reopen.');else (document.fonts?Promise.all(['500','700','900'].map(w=>document.fonts.load(w+' 40px Overpass'))).catch(()=>{}):Promise.resolve()).then(boot).catch(e=>{console.error(e);fail(/WebGL/i.test(e+'')?'This browser has 3D graphics turned off.':'The campus did not load. Please reopen the page.')});
}
