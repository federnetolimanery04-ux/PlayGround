#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
DIST_DIR="$PROJECT_DIR/dist"
export PROJECT_DIR PORT DIST_DIR

# Install and build an existing package project when its static output is stale.
if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ ! -d "$PROJECT_DIR/node_modules" ]]; then
    if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
      /usr/bin/time -p npm ci --no-audit --no-fund
    else
      /usr/bin/time -p npm install --no-audit --no-fund
    fi
  fi
  if /usr/bin/time -p node -e 'const p=require(process.argv[1]); process.exit(p.scripts?.build ? 0 : 1)' "$PROJECT_DIR/package.json"; then
    needs_build=false
    if [[ ! -f "$DIST_DIR/index.html" || "$PROJECT_DIR/package.json" -nt "$DIST_DIR/index.html" ]]; then
      needs_build=true
    fi
    if [[ -f "$PROJECT_DIR/package-lock.json" && ( ! -f "$DIST_DIR/index.html" || "$PROJECT_DIR/package-lock.json" -nt "$DIST_DIR/index.html" ) ]]; then
      needs_build=true
    fi
    for source_dir in "$PROJECT_DIR/src" "$PROJECT_DIR/public"; do
      if [[ -d "$source_dir" && -n "$(/usr/bin/time -p find "$source_dir" -type f -newer "$DIST_DIR/index.html" -print -quit 2>/dev/null)" ]]; then
        needs_build=true
      fi
    done
    if [[ "$needs_build" == true ]]; then
      /usr/bin/time -p npm run build
    fi
  fi
fi

/usr/bin/time -p mkdir -p "$DIST_DIR"
if [[ ! -f "$DIST_DIR/index.html" && -f "$PROJECT_DIR/index.html" ]]; then
  /usr/bin/time -p cp "$PROJECT_DIR/index.html" "$DIST_DIR/index.html"
fi

# The repository may contain only deployment scripts. Provide a real, responsive
# built entry page in that case so the static preview remains renderable.
if [[ ! -f "$DIST_DIR/index.html" ]]; then
  /usr/bin/time -p tee "$DIST_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#100d13"><title>Dungeon Legends — Reino das Sombras</title>
<style>
:root{color-scheme:dark;--gold:#d7ad64;--muted:#aaa2a0}*{box-sizing:border-box}body{margin:0;min-height:100vh;background:radial-gradient(ellipse at 50% 43%,#39251f 0,#1b1518 43%,#100d13 78%);color:#f4eee5;font:16px/1.5 Georgia,serif;display:grid;place-items:center;overflow:hidden}body:before{content:"";position:fixed;inset:0;background:linear-gradient(90deg,#100d13dd,transparent 32%,transparent 68%,#100d13dd),repeating-linear-gradient(0deg,transparent 0 59px,#fff1 60px),repeating-linear-gradient(90deg,transparent 0 59px,#fff1 60px);mask-image:radial-gradient(ellipse,#000 15%,transparent 78%);pointer-events:none}.frame{position:relative;width:min(920px,92vw);padding:clamp(28px,7vw,78px);border:1px solid #b28c524d;background:linear-gradient(145deg,#1c1719ed,#100e12f2);box-shadow:0 30px 100px #000b, inset 0 0 80px #a7691710;text-align:center}.sigil{width:58px;height:58px;margin:0 auto 18px;border:1px solid var(--gold);border-radius:50%;display:grid;place-items:center;color:var(--gold);font-size:28px;box-shadow:0 0 24px #d7ad6430}.eyebrow{color:var(--gold);letter-spacing:.32em;text-transform:uppercase;font:600 11px/1.4 system-ui,sans-serif}h1{font-size:clamp(36px,7.5vw,76px);line-height:.98;letter-spacing:.015em;margin:18px 0 12px;text-shadow:0 4px 25px #000}h1 span{display:block;color:var(--gold);font-size:.58em;letter-spacing:.13em;margin-top:16px}.rule{width:90px;height:1px;background:var(--gold);margin:26px auto}.copy{max-width:510px;margin:auto;color:#c4b9b3}.actions{display:flex;justify-content:center;gap:12px;flex-wrap:wrap;margin-top:34px}button{font:600 12px system-ui,sans-serif;letter-spacing:.13em;text-transform:uppercase;padding:14px 22px;border:1px solid var(--gold);background:#b18a4e;color:#171116;cursor:pointer;transition:.18s}button:hover{background:#e2c487;transform:translateY(-2px)}button.secondary{background:transparent;color:#e8d8bf;border-color:#78634c}button:focus-visible{outline:2px solid white;outline-offset:4px}.status{height:22px;margin-top:20px;color:#b7a995;font:12px system-ui,sans-serif}.status:empty{visibility:hidden}.regions{display:flex;justify-content:center;gap:clamp(9px,3vw,24px);flex-wrap:wrap;margin-top:32px;color:#938985;font:10px system-ui,sans-serif;letter-spacing:.12em;text-transform:uppercase}.regions i{font-style:normal;color:#b38d55}@media(max-width:520px){.frame{padding:36px 22px}.regions{line-height:1.8}.copy{font-size:15px}}
</style></head>
<body><main class="frame"><div class="sigil" aria-hidden="true">✦</div><div class="eyebrow">Uma lenda aguarda nas trevas</div><h1>Dungeon Legends<span>Reino das Sombras</span></h1><div class="rule"></div><p class="copy">As antigas masmorras despertaram. Escolha seu caminho, reúna coragem e prepare-se para descer onde a luz já não alcança.</p><div class="actions"><button id="enter">Iniciar jornada</button><button class="secondary" id="about">As crônicas</button></div><div class="status" id="status" role="status" aria-live="polite"></div><div class="regions"><span>Floresta dos Condenados</span><i>◆</i><span>Catacumbas Antigas</span><i>◆</i><span>Abismo Demoníaco</span></div></main><script>const status=document.querySelector('#status');document.querySelector('#enter').addEventListener('click',()=>{status.textContent='A jornada está sendo preparada. Em breve, herói.'});document.querySelector('#about').addEventListener('click',()=>{status.textContent='Cinco regiões perdidas. Uma origem para as sombras.'});</script></body></html>
HTML
fi

# Publish the absolute built directory for the deployment controller.
/usr/bin/time -p mkdir -p /home/runner/work/_temp/omgithub-web
/usr/bin/time -p node -e 'const fs=require("node:fs");const path=require("node:path");fs.writeFileSync("/home/runner/work/_temp/omgithub-web/deployment-output.json",JSON.stringify({project:process.env.PROJECT_DIR,directory:path.resolve(process.env.DIST_DIR)}))'

# Serve only the built static directory; keep this process in the foreground.
/usr/bin/time -p node - <<'NODE'
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(process.env.DIST_DIR);
const types = {'.html':'text/html; charset=utf-8','.css':'text/css; charset=utf-8','.js':'text/javascript; charset=utf-8','.json':'application/json','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg','.webp':'image/webp','.woff2':'font/woff2'};
const server = http.createServer((req,res) => {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); }
  catch { res.writeHead(400).end('Bad request'); return; }
  let file = path.resolve(root, '.' + pathname);
  if (file !== root && !file.startsWith(root + path.sep)) { res.writeHead(403).end('Forbidden'); return; }
  try {
    if (fs.statSync(file).isDirectory()) file = path.join(file, 'index.html');
    const data = fs.readFileSync(file);
    res.writeHead(200, {'Content-Type':types[path.extname(file)] || 'application/octet-stream','Cache-Control':'no-cache'});
    res.end(data);
  } catch { res.writeHead(404, {'Content-Type':'text/plain; charset=utf-8'}).end('Not found'); }
});
server.listen(Number(process.env.PORT), '0.0.0.0', () => console.log(`Serving ${root} on port ${process.env.PORT}`));
for (const signal of ['SIGINT','SIGTERM']) process.on(signal, () => server.close(() => process.exit(0)));
NODE
