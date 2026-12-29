"""Opens the built game in Chromium and plays with it. python3 web.py <url> <out folder> <script>. Script lines: wait 3, key ArrowUp 1.5, press Enter, shot name, eval js."""
import sys, time, asyncio
from playwright.async_api import async_playwright
PAD='''(()=>{const pad={id:'Xbox 360 Controller (STANDARD GAMEPAD Vendor: 045e Product: 028e)',index:0,connected:true,mapping:'standard',timestamp:0,axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0})),vibrationActuator:{playEffect:async(k,o)=>{window.rumbles=(window.rumbles||0)+1}}};window.pad=(b,v)=>{pad.buttons[b]={pressed:v>.1,touched:v>0,value:v};pad.timestamp=performance.now()};window.stick=(x)=>{pad.axes[0]=x;pad.timestamp=performance.now()};let on=false;navigator.getGamepads=()=>[on?pad:null,null,null,null];window.plug=(y)=>{on=y;const e=new Event(y?'gamepadconnected':'gamepaddisconnected');e.gamepad=pad;dispatchEvent(e)}})()'''
async def run(url,out,lines,touch=False,size=(1280,720)):
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/opt/pw-browsers/chromium',args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required','--ignore-gpu-blocklist','--unsafely-treat-insecure-origin-as-secure=http://192.0.2.2:9400,http://localhost:9400'])
        c=await b.new_context(viewport=dict(width=size[0],height=size[1]),has_touch=touch,is_mobile=touch); g=await c.new_page(); t0=time.time(); await g.add_init_script(PAD)
        g.on('console',lambda m: print(f'[{time.time()-t0:.1f}] {m.type}: {m.text[:300]}') if m.type in('error','warning') or 'KW' in m.text else None); g.on('pageerror',lambda e: print('PAGE ERROR',str(e)[:300]))
        await g.goto(url)
        for l in lines:
            a=l.split(' ',1); r=a[1] if len(a)>1 else ''
            if a[0]=='wait': await g.wait_for_timeout(float(r)*1000)
            elif a[0]=='key': k,s=r.split(); await g.keyboard.down(k); await g.wait_for_timeout(float(s)*1000); await g.keyboard.up(k)
            elif a[0]=='press': await g.keyboard.press(r,delay=90); await g.wait_for_timeout(120)
            elif a[0]=='until':
                try: await g.wait_for_function(r,timeout=25000)
                except Exception: print('NEVER',r)
            elif a[0]=='shot': await g.screenshot(path=f'{out}/{r}.png'); print(f'[{time.time()-t0:.1f}] shot {r}')
            elif a[0]=='eval': print(await g.evaluate(r))
            elif a[0]=='pad': b_,s_=r.split(); await g.evaluate(f'pad({b_},1)'); await g.wait_for_timeout(float(s_)*1000); await g.evaluate(f'pad({b_},0)'); await g.wait_for_timeout(200)
            elif a[0]=='touch':   # touch x1 y1 x2 y2 seconds, more fingers after a comma
                cd=await c.new_cdp_session(g); f=[list(map(float,q.split())) for q in r.split(',')]; pts=lambda i:[dict(x=q[i],y=q[i+1],id=k) for k,q in enumerate(f)]
                await cd.send('Input.dispatchTouchEvent',dict(type='touchStart',touchPoints=pts(0))); await g.wait_for_timeout(100); await cd.send('Input.dispatchTouchEvent',dict(type='touchMove',touchPoints=pts(2))); await g.wait_for_timeout(f[0][4]*1000)
                if len(a)>1 and f[0][4]>0: await g.screenshot(path=f'{out}/touching.png')
                await cd.send('Input.dispatchTouchEvent',dict(type='touchEnd',touchPoints=[]))
            elif a[0]=='tap': x,y=map(float,r.split()); await g.touchscreen.tap(x,y); await g.wait_for_timeout(150)
        await b.close()
if __name__=='__main__':
    asyncio.run(run(sys.argv[1],sys.argv[2],[l.strip() for l in sys.argv[3].split(';')],*( [True,(844,390)] if len(sys.argv)>4 else [])))
