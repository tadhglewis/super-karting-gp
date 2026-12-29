"""Whether SEND THE LINK works: at the game's own address, in the site's frame, and where copying is not allowed. The press arrives a few frames late, as from Godot.
python3 invite.py <chromium|webkit|firefox> [shot.png]. CHROMIUM can hold the path of the browser."""
import sys, os, asyncio, threading, http.server, pathlib
from playwright.async_api import async_playwright
JS=(pathlib.Path(__file__).parent.parent/'web/sheet.js').read_text()
GAME='<body style="margin:0"><canvas tabindex=0 width=700 height=380 style="background:#345"></canvas><script src="/sheet.js"></script><script>document.querySelector("canvas").addEventListener("pointerup",()=>setTimeout(()=>Sheet.share("BCDFG","https://site.example/join/BCDFG"),60))</script>'
FRAME='<iframe src="http://localhost:9471/" width=720 height=420 sandbox="allow-scripts allow-pointer-lock allow-popups allow-orientation-lock allow-same-origin" allow="gamepad *; fullscreen *; autoplay *; screen-wake-lock *"></iframe><textarea id=t></textarea>'
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        js=s.path.startswith('/sheet.js'); b=(JS if js else GAME if s.server.server_port in (9471,9473) else FRAME).encode(); s.send_response(200); s.send_header('content-type','text/javascript' if js else 'text/html; charset=utf-8'); s.server.server_port==9471 and s.send_header('x-robots-tag','noindex'); s.end_headers(); s.command=='GET' and s.wfile.write(b)
    do_HEAD=do_GET
    def log_message(s,*a): pass
for port in (9471,9472,9473): threading.Thread(target=http.server.ThreadingHTTPServer(('127.0.0.1',port),H).serve_forever,daemon=True).start()
async def main():
    bad=0; kind=sys.argv[1]
    async with async_playwright() as p:
        b=await getattr(p,kind).launch(**({'executable_path':os.environ['CHROMIUM']} if kind=='chromium' and 'CHROMIUM' in os.environ else {}))
        for name,url,link in (('own address','http://localhost:9471/','http://localhost:9471/?dl-room=BCDFG'),('in the site','http://localhost:9472/','http://localhost:9471/?dl-room=BCDFG'),('a listed game','http://localhost:9473/','https://site.example/join/BCDFG')):
            g=await b.new_page(); await g.goto(url); f=g.frames[-1]; await f.wait_for_selector('canvas'); await g.wait_for_timeout(400); await f.click('canvas'); await f.wait_for_selector('#sheet'); await g.wait_for_timeout(300)
            at_once=await f.inner_text('#sheet button.main'); await f.click('#sheet button.main'); await g.wait_for_timeout(300); then=await f.inner_text('#sheet button.main'); got=await f.input_value('#sheet-link')
            await f.evaluate("()=>{const t=document.createElement('textarea');t.id='paste';document.body.append(t);Sheet.close();t.focus()}"); await g.keyboard.press('ControlOrMeta+v'); pasted=await f.input_value('#paste')
            ok=got==link and pasted==link and 'copied' in then; bad+=not ok; print('ok  ' if ok else 'FAIL',kind,name,'| at once:',at_once,'| after a press:',then,'| pasted:',pasted); await g.close()
        g=await b.new_page(); await g.add_init_script("document.execCommand=()=>false; Object.defineProperty(navigator,'clipboard',{value:{writeText:()=>Promise.reject()}})"); await g.goto('http://localhost:9471/'); await g.click('canvas'); await g.wait_for_selector('#sheet'); await g.click('#sheet button.main'); await g.wait_for_timeout(200); t=await g.inner_text('#sheet'); ok='copy it yourself' in t and 'BCDFG' in t; bad+=not ok; print('ok  ' if ok else 'FAIL',kind,'copying not allowed: says so'); await b.close()
    print('DONE',f'with {bad} FAIL' if bad else 'ok')
asyncio.run(asyncio.wait_for(main(),60))
