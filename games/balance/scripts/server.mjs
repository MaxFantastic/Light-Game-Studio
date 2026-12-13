/** 无第三方依赖的本地开发服务器：node scripts/server.mjs */
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {spawn} from 'node:child_process';

const PROJECT_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const HOST = '127.0.0.1';
const PORT = Number(process.env.PORT) || 8131;
const MIME = {
  '.html':'text/html; charset=utf-8', '.css':'text/css; charset=utf-8',
  '.js':'text/javascript; charset=utf-8', '.json':'application/json; charset=utf-8',
  '.mp3':'audio/mpeg', '.svg':'image/svg+xml', '.png':'image/png', '.ico':'image/x-icon',
  '.txt':'text/plain; charset=utf-8', '.md':'text/markdown; charset=utf-8'
};

const server=http.createServer((req,res)=>{
  let filename;
  try {
    const u=new URL(req.url,`http://${HOST}:${PORT}`);
    filename=path.resolve(PROJECT_ROOT,`.`+decodeURIComponent(u.pathname));
  }catch(e){res.writeHead(400);res.end('Bad URL');return;}
  if(!(filename===PROJECT_ROOT || filename.startsWith(PROJECT_ROOT+path.sep))){
    res.writeHead(403);res.end('Forbidden');return;
  }
  if(filename===PROJECT_ROOT)filename=path.join(PROJECT_ROOT,'index.html');
  fs.stat(filename,(err,stat)=>{
    if(err || !stat.isFile()){res.writeHead(404);res.end('File not found');return;}
    const mime=MIME[path.extname(filename).toLowerCase()]||'application/octet-stream';
    const base={
      'Content-Type':mime,
      'Accept-Ranges':'bytes',
      'Cache-Control':'no-store, max-age=0',
      'X-Balance-Version':'1.4.9',
      'X-Content-Type-Options':'nosniff'
    };
    const range=req.headers.range;
    if(range){
      const match=/^bytes=(\d*)-(\d*)$/.exec(range);
      if(!match){res.writeHead(416,{'Content-Range':`bytes */${stat.size}`});res.end();return;}
      let start=match[1]?Number(match[1]):0;
      let end=match[2]?Number(match[2]):stat.size-1;
      if(!match[1]&&match[2]){const len=Number(match[2]);start=Math.max(0,stat.size-len);end=stat.size-1;}
      if(start<0 || start>=stat.size || end<start){res.writeHead(416,{'Content-Range':`bytes */${stat.size}`});res.end();return;}
      end=Math.min(end,stat.size-1);
      res.writeHead(206,{...base,'Content-Range':`bytes ${start}-${end}/${stat.size}`,'Content-Length':end-start+1});
      fs.createReadStream(filename,{start,end}).pipe(res);
      return;
    }
    res.writeHead(200,{...base,'Content-Length':stat.size});
    fs.createReadStream(filename).pipe(res);
  });
});

server.listen(PORT,HOST,()=>{
  const url=process.argv.includes('--editor')?`http://${HOST}:${PORT}/devtools.html`:`http://${HOST}:${PORT}/?version=1.4.9`;
  console.log(`BALANCE v1.4.9 [五分区 + 第二阶段] 已启动：${url}`);
  console.log('停止服务器：在当前终端按 Ctrl+C');
  if(process.argv.includes('--open') || process.argv.includes('--editor')){
    const platform=process.platform;
    const command=platform==='win32'?'explorer.exe':platform==='darwin'?'open':'xdg-open';
    const args=[url];
    try{spawn(command,args,{stdio:'ignore',detached:true}).unref();}catch(e){console.log('请手动访问：'+url);}
  }
});

server.on('error',err=>{
  if(err.code==='EADDRINUSE'){
    console.error('ERROR: Port 8131 is already in use. Close any other BALANCE launcher and try again.');
  }else{console.error('Server error:',err.message);}
  process.exitCode=1;
});
