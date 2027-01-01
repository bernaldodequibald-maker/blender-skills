// [DAY=1] node tools/preview/film.js <film.json> <salida.mp4> [hoja.png]   (playwright, three y ffmpeg)
const http=require('http'),fs=require('fs'),path=require('path'),{spawn}=require('child_process'),{chromium}=require('playwright');
const [,,src,out,sheet]=process.argv,root=path.join(__dirname,'../..'),three=process.env.THREE_DIR;
const data=JSON.parse(fs.readFileSync(src)); for(const f of data.frames)for(const k of ['parts','beams','emits','fills','lights'])if(!Array.isArray(f[k]))f[k]=[];
data.tex=fs.readdirSync(path.join(root,'assets/textures')).filter(f=>f.endsWith('.png')).map(f=>f.slice(0,-4));
data.day=!!process.env.DAY;
const body=JSON.stringify(data);
http.createServer((q,r)=>{const u=q.url;if(u==='/film.json')return r.end(body);
  const f=u==='/'?path.join(__dirname,'film.html'):u.startsWith('/three/')?path.join(three,u.slice(7)):u.startsWith('/jsm/')?path.join(three,'../examples/jsm',u.slice(5)):u.startsWith('/tex/')?path.join(root,'assets/textures',u.slice(5)):null;
  if(!f||!fs.existsSync(f)){r.statusCode=404;return r.end()}
  r.setHeader('content-type',f.endsWith('.js')?'text/javascript':f.endsWith('.png')?'image/png':'text/html');r.end(fs.readFileSync(f))}).listen(0,async function(){
  const b=await chromium.launch(),p=await b.newPage({viewport:{width:1280,height:720}});p.on('pageerror',e=>console.error(e.message));p.on('console',m=>m.type()==='error'&&console.error(m.text().slice(0,400)));
  await p.goto('http://localhost:'+this.address().port);await p.waitForFunction('window.ready',null,{timeout:60000});
  const n=await p.evaluate('window.count'),only=(process.env.FRAMES||'').split(',').filter(Boolean).map(Number),list=only.length?only:[...Array(n).keys()],dir=out+'.d';
  fs.mkdirSync(dir,{recursive:true});
  for(let k=0;k<list.length;k++)fs.writeFileSync(path.join(dir,String(k).padStart(4,'0')+'.jpg'),Buffer.from((await p.evaluate(i=>window.shot(i),list[k])).split(',')[1],'base64'));
  await b.close();this.close();
  const ff=(...a)=>new Promise(d=>spawn('ffmpeg',['-v','error','-y',...a],{stdio:'inherit'}).on('close',d));
  if(only.length)await ff('-i',path.join(dir,'%04d.jpg'),'-vf','scale=640:-1,tile=3x'+Math.ceil(list.length/3),'-frames:v','1',out);
  else await ff('-framerate',process.env.FPS||'30','-i',path.join(dir,'%04d.jpg'),'-c:v','libx264','-crf','17','-pix_fmt','yuv420p',out);
  fs.rmSync(dir,{recursive:true});
});
