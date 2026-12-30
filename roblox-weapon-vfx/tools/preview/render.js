// node tools/preview/render.js <dump.json> <salida.png> <arma> <golpe> [side] [skin,skin]
// Requiere playwright y three (THREE_DIR = carpeta build de three).
const http=require('http'),fs=require('fs'),path=require('path'),{chromium}=require('playwright');
const [,,dump,out,weapon,step,cam='main',only='']=process.argv, root=path.join(__dirname,'../..');
const all=JSON.parse(fs.readFileSync(dump)); 
all.shots=all.shots.filter(s=>s.weapon===weapon&&s.step===+step&&(!only||only.split(',').includes(s.skin)));
for(const s of all.shots)for(const k of ['parts','beams','emits'])if(!Array.isArray(s[k]))s[k]=[]; // Luau vacía -> {}
all.tex=fs.readdirSync(path.join(root,'assets/textures')).filter(f=>f.endsWith('.png')).map(f=>f.slice(0,-4));
const srv=http.createServer((q,r)=>{const u=q.url;
  const f=u==='/'?path.join(__dirname,'view.html'):u.startsWith('/three/')?path.join(process.env.THREE_DIR,u.slice(7)):u.startsWith('/tex/')?path.join(root,'assets/textures',u.slice(5)):null;
  if(u==='/dump.json')return r.end(JSON.stringify(all)); if(!f||!fs.existsSync(f)){r.statusCode=404;return r.end()}
  r.setHeader('content-type',f.endsWith('.js')?'text/javascript':f.endsWith('.png')?'image/png':'text/html');r.end(fs.readFileSync(f))}).listen(0,async()=>{
  const b=await chromium.launch(),p=await b.newPage(); p.on('pageerror',e=>console.error(e.message));
  await p.goto('http://localhost:'+srv.address().port); await p.waitForFunction('window.ready',null,{timeout:40000});
  const cells=[]; for(let i=0;i<all.shots.length;i++) cells.push(await p.evaluate(([i,c])=>window.shot(i,c),[i,cam]));
  const cols=5; await p.setViewportSize({width:cols*384,height:Math.ceil(cells.length/cols)*240});
  await p.setContent('<body style="margin:0;display:grid;grid-template-columns:repeat(5,384px);font:600 15px sans-serif;color:#fff">'+cells.map((c,i)=>`<div style="position:relative;height:240px"><img src="${c}" width=384 height=240><span style="position:absolute;left:8px;top:6px;text-shadow:0 1px 3px #000">${i%5?'':all.shots[i].skin+'  '}${all.shots[i].t.toFixed(2)} s</span></div>`).join(''));
  await p.screenshot({path:out}); await b.close(); srv.close();
});
