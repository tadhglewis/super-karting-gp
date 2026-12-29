"""Three browsers in one room: friends with computer karts, a latecomer, and the host leaving. python3 friends.py <out>"""
import sys, asyncio, time, json
from playwright.async_api import async_playwright
import os
for k in ('no_proxy','NO_PROXY'): os.environ[k]=os.environ.get(k,'')+',192.0.2.2'   # This machine's own address
OUT=sys.argv[1]; U='http://192.0.2.2:9400/?kw-debug=blind'
A=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required','--ignore-gpu-blocklist','--unsafely-treat-insecure-origin-as-secure=http://192.0.2.2:9400','--disable-renderer-backgrounding','--disable-background-timer-throttling','--disable-backgrounding-occluded-windows']
t0=time.time()
def say(*a): print(f'[{time.time()-t0:.0f}]',*a,flush=True)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/opt/pw-browsers/chromium',args=A)
        async def person(n,url):
            c=await b.new_context(viewport=dict(width=320,height=180)); g=await c.new_page(); g.on('pageerror',lambda e: say(n,'PAGE ERROR',str(e)[:200])); g.on('console',lambda m: say(n,m.type,m.text[:250]) if m.type=='error' else None); await g.goto(url); return g
        async def until(g,js,secs=20):
            try: await g.wait_for_function(js,timeout=secs*1000); return True
            except Exception: say('NEVER',js,await g.evaluate('JSON.stringify(window.kw)')); return False
        async def name(g,n): await g.wait_for_selector('#sheet input'); await g.fill('#sheet input',n); await g.click('#sheet button.main')
        kw=lambda g: g.evaluate('window.kw')
        a,b1=await asyncio.gather(person('A',U),asyncio.sleep(0)); await until(a,"window.kw?.state==='menu'"); await a.wait_for_timeout(500)
        await a.keyboard.press('ArrowDown',delay=300); await a.wait_for_timeout(500); await a.keyboard.press('Enter',delay=300); await name(a,'Ada'); await until(a,"kw.net?.code&&kw.page==='room'"); code=(await kw(a))['net']['code']; say('room',code)
        bb=await person('B',U+'&dl-room='+code); await until(bb,"window.kw?.state==='menu'"); await name(bb,'Ben'); await until(bb,"kw.net?.code"); await until(a,"kw.net.here===2"); say('both in'); await a.screenshot(path=OUT+'/room.png')
        await a.keyboard.press('Enter',delay=300); await asyncio.gather(until(a,"kw.phase===2"),until(bb,"kw.phase===2")); say('racing')
        await a.keyboard.down('ArrowUp'); await bb.wait_for_timeout(6000); ka,kb=await kw(a),await kw(bb)
        for q,w in zip(ka['all'],kb['all']): say(q,w)
        c=await person('C',U+'&dl-room='+code); await until(c,"window.kw?.state==='menu'"); await name(c,'Cat'); ok=await until(c,"kw.state==='race'"); say('latecomer races',ok); await c.wait_for_timeout(3000); say('C sees',[(r[0],r[1],r[2]) for r in (await kw(c))['all']])
        await a.wait_for_timeout(10); before=[r for r in (await kw(bb))['all']]; await a.context.close(); say('host A left'); await bb.wait_for_timeout(14000); k=await kw(bb); kc=await kw(c); say('B host',k['net'],'C host',kc['net'])
        for q,w in zip(before,k['all']): say(q[0],q[1],q[2],'->',w[0],w[1],w[2])
        await bb.screenshot(path=OUT+'/b.png'); await b.close()
async def public():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/opt/pw-browsers/chromium',args=A); gs=[]
        for n in ('Ada','Ben'):
            c=await b.new_context(viewport=dict(width=320,height=180)); g=await c.new_page(); gs.append(g); g.on('pageerror',lambda e: say('PAGE ERROR',str(e)[:200])); await g.goto(U); await g.wait_for_function("window.kw?.state==='menu'"); await g.wait_for_timeout(500)
            for _ in range(3): await g.keyboard.press('ArrowDown',delay=200); await g.wait_for_timeout(200)
            await g.keyboard.press('Enter',delay=200); await g.wait_for_selector('#sheet input'); await g.fill('#sheet input',n); await g.click('#sheet button.main'); await g.wait_for_function("kw.net?.code&&kw.page==='room'",timeout=15000); say(n,(await g.evaluate('kw.net')))
        await b.close()
asyncio.run(asyncio.wait_for(public() if len(sys.argv)>2 else main(),112))
