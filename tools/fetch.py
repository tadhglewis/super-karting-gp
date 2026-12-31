"""A real browser that picks another track, which then has to be fetched. First: export.sh Local. python3 tools/fetch.py [folder with the page]. MORE='&pack=phone' tries the phone's files of export.sh Web. Takes half a minute."""
import sys,os,time,asyncio,threading,functools,http.server
from playwright.async_api import async_playwright
D=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(__file__),'../build/local')); asked=[]; gone=[False]; t0=time.time(); bad=[]
class H(http.server.SimpleHTTPRequestHandler):
    def do_GET(s):
        if '.pck' in s.path: asked.append(s.path.split('/')[-1].split('?')[0])
        if gone[0] and 'track-' in s.path: return s.send_error(404)
        super().do_GET()
    def log_message(s,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(H,directory=D)); threading.Thread(target=srv.serve_forever,daemon=True).start()
def say(*a): print(f'[{time.time()-t0:.0f}]',*a,flush=True)
def check(ok,what): say('ok   ' if ok else 'FAIL ',what); ok or bad.append(what)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=os.environ.get('CHROMIUM','/opt/pw-browsers/chromium'),args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--mute-audio']); c=await b.new_context(viewport=dict(width=640,height=360)); g=await c.new_page(); g.on('pageerror',lambda e:check(False,'PAGE ERROR '+str(e)[:200]))
        async def until(js,secs=40):
            try: await g.wait_for_function(js,timeout=secs*1000,polling=100); return True
            except Exception: say('NEVER',js,str(await g.evaluate('window.kw'))[:500]); return False
        async def key(*ks):
            for k in ks: await g.keyboard.press(k,delay=120); await g.wait_for_timeout(150)
        async def start(): await g.goto(f'http://127.0.0.1:{srv.server_port}/?kw-debug=blind'+os.environ.get('MORE','')); return await until("window.kw&&kw.state==='menu'")
        packs=lambda: [a for a in asked if 'track-' in a]
        check(await start() and packs()==[],f'the first page needs no track: {asked}')
        await key('ArrowDown','ArrowRight','Enter','ArrowDown','ArrowRight','ArrowRight'); await g.wait_for_timeout(2500); check(len(packs())==1 and 'savannah' in packs()[0],f'only the one that was picked: {packs()}')
        await key('ArrowUp','ArrowUp','Enter'); check(await until("kw.state==='race'&&kw.track==='savannah'"),'racing there'); check(len(packs())==1,'fetched once'); say(packs())
        await g.wait_for_timeout(500); asked.clear(); check(await start() and await g.evaluate("kw.track")=='savannah',f'back after a reload, on the same track: {packs()}')
        gone[0]=True; await key('ArrowDown','ArrowRight','Enter','ArrowDown','ArrowLeft'); await key('ArrowUp','ArrowUp','Enter'); check(await until("kw.state==='menu'&&kw.page==='home'"),'a track that can not be had: back to the menu'); await g.wait_for_timeout(600)
        await g.screenshot(path='/tmp/fetch.png'); check(await g.evaluate("kw.track")=='savannah','and still on the old one')
        await b.close()
asyncio.run(main()); print('FAIL' if bad else 'all fine'); sys.exit(bool(bad))
