import http from 'http';
import fs from 'fs';
import path from 'path';

const root = process.cwd();
const port = Number(process.env.PORT || 3002);
const mime = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.svg':'image/svg+xml', '.png':'image/png', '.jpg':'image/jpeg' };

http.createServer((req,res)=>{
  const clean = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '');
  let file = path.join(root, clean || 'index.html');
  if (!file.startsWith(root)) file = path.join(root,'index.html');
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(root,'index.html');
  res.writeHead(200, {'Content-Type': mime[path.extname(file)] || 'application/octet-stream', 'Cache-Control':'no-store'});
  fs.createReadStream(file).pipe(res);
}).listen(port, '0.0.0.0', ()=>console.log(`Dungeon Legends running at http://0.0.0.0:${port}`));
