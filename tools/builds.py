"""Finds everything that makes the graphics card stand still in the middle of a race, which takes a second or more on a phone.
All programs have to be built behind the loading screen. This drives the races of the speed test in a browser and fails when one is built after the start.
tools/export.sh Web, serve build/web, then: python3 tools/builds.py http://127.0.0.1:9500/ [graphics setting, 0 is Low]. Takes about five minutes without a graphics card. CHROMIUM can hold the path of the browser."""
import sys, os, asyncio, time
from playwright.async_api import async_playwright
WATCH = """(()=>{const P=WebGL2RenderingContext.prototype,src=new Map(),att=new Map(),B=window.builds={all:0,late:[],passes:{}};let f={},cur=null,view='',kind=new Map();
const wrap=(n,fn)=>{const o=P[n];P[n]=function(...a){fn(a);return o.apply(this,a)}};
wrap('shaderSource',a=>src.set(a[0],a[1]));wrap('attachShader',a=>{att.has(a[0])||att.set(a[0],[]);att.get(a[0]).push(src.get(a[1])||'')});
wrap('linkProgram',a=>{const s=att.get(a[0]).join('\n');kind.set(a[0],/^#define DISABLE_FOG/m.test(s)?'depth ':'picture ');B.all++;
  if(window.kwDrives)B.late.push([window.kwDrives,[...new Set([...s.matchAll(/\\bm_(\\w+)/g)].map(m=>m[1]))].slice(1,7).join(' '),[...new Set([...s.matchAll(/^#define ((?:USE|DISABLE|MODE)_\\w+)/gm)].map(m=>m[1]))].join(' ')])});
wrap('useProgram',a=>cur=a[0]);wrap('viewport',a=>view=a[2]+'x'+a[3]);
const add=(n,k)=>{const e=f[(kind.get(cur)||'')+view]??=[0,0];e[0]++;e[1]+=n*k/3000};
wrap('drawElements',a=>add(a[1],1));wrap('drawElementsInstanced',a=>add(a[1],a[4]));wrap('drawArrays',a=>add(a[2],1));wrap('drawArraysInstanced',a=>add(a[2],a[3]));
const raf=requestAnimationFrame.bind(window);window.requestAnimationFrame=cb=>raf(t=>{f={};cb(t);if(window.kwDrives){const n=Object.values(f).reduce((s,e)=>s+e[1],0),b=B.passes[window.kwDrives];if(!b||n>b.n)B.passes[window.kwDrives]={n,f}}})})()"""
PHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'
async def main():
    url = sys.argv[1]; level = sys.argv[2] if len(sys.argv) > 2 else '0'
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=os.environ.get('CHROMIUM', '/opt/pw-browsers/chromium'), args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--mute-audio', '--ignore-gpu-blocklist'])
        c = await b.new_context(viewport=dict(width=320, height=148), has_touch=True, is_mobile=True, user_agent=PHONE); g = await c.new_page(); await g.add_init_script(WATCH); errors = []
        g.on('pageerror', lambda e: errors.append(str(e)[:200])); await g.goto(f'{url}?pack=phone&kw-debug=speed,full,level{level}'); done = True
        try: await g.wait_for_function('window.kwSpeed', timeout=int(os.environ.get('SECS', '900')) * 1000)
        except Exception: done = False
        r = await g.evaluate('builds'); await b.close()
    for race, most in r['passes'].items(): print(f"{race}: at most {most['n']:.0f} thousand triangles,", ', '.join(f'{k}: {v[0]} draws, {v[1]:.0f}' for k, v in most['f'].items() if v[1] > 1))
    for x in r['late']: print('FAIL  built during a race:', *x, sep=' | ')
    for e in errors: print('FAIL ', e)
    if not done: print('FAIL  the test did not end')
    print(f"{r['all']} programs in all, {len(r['late'])} of them during a race"); sys.exit(1 if r['late'] or errors or not done or not r['passes'] else 0)
asyncio.run(main())
