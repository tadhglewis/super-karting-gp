"""Real browsers racing each other, with the delay of a real connection. First: export.sh Local, the rooms server of Devs Listened on port 9400 with build/local, slow.py 9401 60 and slow.py 9402 90 30.
python3 friends.py <friends|public|merge|link|replay> <out folder> [address]. With an address, everyone opens that instead. TRACK=1 lets the host of the friends story pick another track, that many further in the row, and SKY=2,4 a rainy night."""
import json, sys, asyncio, time, os
from playwright.async_api import async_playwright
H=os.environ.get('HOST_IP','192.0.2.2')
for k in ('no_proxy','NO_PROXY'): os.environ[k]=os.environ.get(k,'')+','+H   # This machine's own address
STORY,OUT=sys.argv[1:3]; FIXED=sys.argv[3] if len(sys.argv)>3 else ''; AT=lambda n: FIXED+'?kw-debug=blind' if FIXED else f'http://{H}:9400/?kw-debug=blind&dl-site=http://{H}:9400&dl-server=ws://{H}:{9400+n}'
A=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required','--ignore-gpu-blocklist','--mute-audio','--unsafely-treat-insecure-origin-as-secure='+','.join(f'http://{H}:{9400+n}' for n in range(3)),'--disable-renderer-backgrounding','--disable-background-timer-throttling','--disable-backgrounding-occluded-windows']
t0=time.time(); bad=[]
def say(*a): print(f'[{time.time()-t0:.0f}]',*a,flush=True)
def check(ok,what): say('ok   ' if ok else 'FAIL ',what); ok or bad.append(what)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=os.environ.get('CHROMIUM','/opt/pw-browsers/chromium'),args=A); kw=lambda g: g.evaluate('window.kw')
        async def person(n,url):
            c=await b.new_context(viewport=dict(width=320,height=180)); g=await c.new_page(); g.on('pageerror',lambda e: check(False,f'{n} PAGE ERROR {str(e)[:200]}')); g.on('console',lambda m: say(n,m.text[:250]) if m.type=='error' else None); await g.goto(url); await until(g,"window.kw&&kw.state!=='loading'",40); return g
        async def until(g,js,secs=20):
            try: await g.wait_for_function(js,timeout=secs*1000,polling=100); return True
            except Exception: say('NEVER',js,str(await kw(g))[:700]); return False
        async def name(g,n): await g.wait_for_selector('#sheet input'); await g.fill('#sheet input',n); await g.click('#sheet button.main')
        async def pick(g,row):      # Goes to a row by its name with Tab, and presses it
            for _ in range(24):
                if ((await kw(g)).get('menu') or {}).get('focus')==row: break
                await g.keyboard.press('Tab',delay=60); await g.wait_for_timeout(250)
            else: check(False,'there is no row '+row)
            await g.keyboard.press('Enter',delay=120)
        async def pick_up(g,n):
            for _ in range(n): await g.keyboard.press('ArrowUp',delay=120); await g.wait_for_timeout(120)
        async def same(gs,what,most=4.5):
            ks=await asyncio.gather(*[kw(g) for g in gs]); far=max(((x[3]-y[3])**2+(x[4]-y[4])**2)**.5 for k in ks[1:] for x,y in zip(ks[0]['all'],k['all'])); ts=[k['time'] for k in ks]; check(far<most+30*min(max(ts)-min(ts),0.6) and len({len(k['all']) for k in ks})==1,f"{what}: karts at most {far:.1f} m apart, clocks {ts}, fps {[k['fps'] for k in ks]}")
            if 'sky' in ks[0] and ks[0]['sky']['kind']: q=[k['sky'] for k in ks]; check(len({(x['kind'],x['hour'],str(x['wets'])) for x in q})==1 and max(x['film'] for x in q)-min(x['film'] for x in q)<0.03,f"{what}: the same weather and tyres, {q}")
            if far>6: say('     ',[(x[0],x[1],'done',[k['all'][i][2] for k in ks],'at',[k['all'][i][3:5] for k in ks]) for i,x in enumerate(ks[0]['all']) if max(((x[3]-k['all'][i][3])**2+(x[4]-k['all'][i][4])**2)**.5 for k in ks)>3])
        green="kw.phase===2&&kw.state==='race'"
        if STORY=='friends':
            a=await person('Ada',AT(0)); await pick(a,'RACE FRIENDS'); await pick(a,'OPEN A ROOM'); await name(a,'Ada'); check(await until(a,"kw.net?.code&&kw.page==='room'"),'a room'); code=(await kw(a))['net']['code']
            want={}      # TRACK=savannah, SKY=weather,hour as in "2,4", CFG=any other settings of a room, as JSON. Computer karts join in unless CFG says otherwise, so that a latecomer takes over one that is going
            if os.environ.get('TRACK'): want['track']=os.environ['TRACK']
            if os.environ.get('SKY'): want['sky'],want['hour']=map(int,os.environ['SKY'].split(','))
            want.update(json.loads(os.environ.get('CFG','{"cars":8}')))
            if want: await a.evaluate('c=>{window.kwCfg=c}',want); await a.wait_for_timeout(1500); check(await until(a,"kw.net&&kw.track===kw.net.track&&kw.state==='menu'",40),f'the host picked {want}')
            g=await person('Ben',AT(1)+'&dl-room='+code); await name(g,'Ben'); check(await until(a,"kw.net.here===2"),'Ben came by the link'); await g.wait_for_timeout(500); await a.screenshot(path=OUT+'/room.png')
            if os.environ.get('TRACK'): check(await until(g,"kw.net&&kw.track===kw.net.track&&kw.state==='menu'",40),'and Ben got it too')
            await a.keyboard.press('Enter',delay=150); check(all(await asyncio.gather(until(a,green),until(g,green))),'racing'); await a.keyboard.down('ArrowUp'); await g.wait_for_timeout(5000); await same([a,g],'both see the same')
            c=await person('Cat',AT(2)+'&dl-room='+code); await name(c,'Cat'); check(await until(c,green),'a latecomer races'); await c.wait_for_timeout(2500); k=await kw(c); check(k['kmh']>15 and k['net']['auto'],f"in a kart that is going, {k['kmh']} km/h"); await same([a,g,c],'all three see the same')
            for q,n in ((a,'ada'),(c,'cat')): await q.screenshot(path=f'{OUT}/race-{n}.png')
            await c.keyboard.down('ArrowUp'); check(await until(c,"!kw.net.auto",3),'and takes the wheel'); await c.keyboard.up('ArrowUp')
            await c.reload(); await until(c,"window.kw&&kw.state!=='loading'",40); check(await until(c,green),'page loaded again: straight back in the race'); await c.wait_for_timeout(1500)
            before=(await kw(g))['all']; await a.context.close(); await g.wait_for_timeout(10000); k=await kw(g); q=await kw(c); check(k['net']['host']!=q['net']['host'],'the host left: another one took over'); moved=[(w[0],w[1],round(w[2]-v[2])) for v,w in zip(before,k['all'])]; check(all(w[2]>v[2]+30 for v,w in zip(before,k['all']) if v[1]!=0 and v[0]!='Ada'),f"everyone drives on: {moved}"); await same([g,c],'and both still see the same')
            await g.keyboard.press('Escape',delay=100); await g.wait_for_timeout(3000); k=await kw(g); check(k['net']['auto'] and k['kmh']>10,'menu open: the kart drives itself')
        elif STORY=='link':      # Ada presses SEND THE LINK, and Ben opens what it copied
            a=await person('Ada',AT(0)); await pick(a,'RACE FRIENDS'); await pick(a,'OPEN A ROOM'); await name(a,'Ada'); check(await until(a,"kw.net?.code&&kw.page==='room'"),'a room'); await a.wait_for_timeout(700); await pick(a,'SEND THE LINK'); await a.wait_for_selector('#sheet-link',timeout=8000); await a.wait_for_timeout(500); says=await a.inner_text('#sheet button.main'); link=await a.input_value('#sheet-link'); await a.click('#sheet button.main'); check('copied' in await a.inner_text('#sheet button.main'),f'the panel says: {says}, the link is {link}'); await a.screenshot(path=OUT+'/link.png')
            code=(await kw(a))['net']['code']; j=await a.context.new_page(); await j.goto(link); check(('dl-room='+code in link) or await j.input_value('[name=code]')==code,'it leads to this room'); await j.close()      # The local rooms have a plain page for joining, which knows nothing of these tests
            g=await person('Ben',AT(1)+'&dl-room='+code); await name(g,'Ben'); check(await until(a,"kw.net.here===2"),'Ben opened it and is in the room')
        elif STORY=='replay':    # A race to the end, and Ben still watches the replay when the host starts the next one. Takes four minutes
            a=await person('Ada',AT(0)); await pick(a,'RACE FRIENDS'); await pick(a,'OPEN A ROOM'); await name(a,'Ada'); check(await until(a,"kw.net?.code&&kw.page==='room'"),'a room'); g=await person('Ben',AT(1)+'&dl-room='+(await kw(a))['net']['code']); await name(g,'Ben'); await until(a,"kw.net.here===2"); await a.wait_for_timeout(500)
            await a.keyboard.press('Enter',delay=150); check(all(await asyncio.gather(until(a,green),until(g,green))),'racing')
            for q in (a,g): await q.keyboard.press('Escape',delay=100)      # Their karts drive themselves
            check(all(await asyncio.gather(*[until(q,"kw.state==='result'&&kw.phase===3",300) for q in (a,g)])),'over'); await g.wait_for_timeout(600); await g.screenshot(path=OUT+'/result.png'); await pick(g,'WATCH THE REPLAY'); check(await until(g,"kw.state==='replay'",5),'Ben watches the replay'); await g.wait_for_timeout(1500); await g.screenshot(path=OUT+'/replay.png')
            await a.keyboard.press('Enter',delay=150); check(await until(a,"kw.page==='room'&&kw.state==='menu'",5),'Ada is back in the room'); await a.wait_for_timeout(700); await a.keyboard.press('Enter',delay=150)
            check(all(await asyncio.gather(until(a,green,30),until(g,green,30))),'both are in the next race'); await g.wait_for_timeout(3000); await same([a,g],'both see the same')
        elif STORY=='quali':     # Qualifying, and the race that follows it by itself. Takes four minutes
            a=await person('Ada',AT(0)); await pick(a,'RACE FRIENDS'); await pick(a,'OPEN A ROOM'); await name(a,'Ada'); check(await until(a,"kw.net?.code&&kw.page==='room'"),'a room'); await a.wait_for_timeout(700)
            await a.evaluate('c=>{window.kwCfg=c}',{'quali':True}); await a.wait_for_timeout(800); await a.screenshot(path=OUT+'/quali-row.png'); g=await person('Ben',AT(1)+'&dl-room='+(await kw(a))['net']['code']); await name(g,'Ben'); await until(a,"kw.net.here===2"); await g.wait_for_timeout(700); await g.screenshot(path=OUT+'/quali-guest.png')
            await a.keyboard.press('Enter',delay=150); check(all(await asyncio.gather(until(a,green+"&&kw.net.part===1"),until(g,green+"&&kw.net.part===1"))),'both are in the qualifying')
            for q in (a,g): await q.keyboard.press('Escape',delay=100)      # Their karts drive themselves
            await g.wait_for_timeout(8000); await same([a,g],'both see the same')
            check(all(await asyncio.gather(*[until(q,"kw.state==='result'&&kw.phase===3",300) for q in (a,g)])),'over'); await g.wait_for_timeout(700); await g.screenshot(path=OUT+'/quali-result.png'); order=[w[0] for w in (await kw(g))['all']]
            check(all(await asyncio.gather(*[until(q,green+"&&kw.net.part===0",40) for q in (a,g)])),f'and the race follows by itself {order}'); await g.wait_for_timeout(3000); await g.screenshot(path=OUT+'/quali-race.png'); await same([a,g],'both see the same')
        elif STORY=='merge':     # Two people press RACE ONLINE in the same moment, so both open a room. After that race they are together. Takes four minutes
            a,g=await asyncio.gather(person('Ada',AT(0)),person('Ben',AT(1))); await asyncio.gather(pick(a,'RACE ONLINE'),pick(g,'RACE ONLINE')); await asyncio.gather(name(a,'Ada'),name(g,'Ben')); check(all(await asyncio.gather(until(a,green),until(g,green))),'racing'); ka,kg=await kw(a),await kw(g); say('rooms',ka['net']['code'],kg['net']['code'])
            for i in range(110):
                for q in (a,g): await q.keyboard.press(['ArrowLeft','ArrowRight','ArrowUp'][i%3],delay=300)
                await a.wait_for_timeout(1400); ka,kg=await kw(a),await kw(g)
                if i%15==0: say(ka['state'],ka.get('time'),kg['state'],kg.get('time'),ka['net']['next'])
                if ka['net']['run']>0 and ka['net']['code']==kg['net']['code'] and ka['state']==kg['state']=='race' and ka['phase']==2: break
            check(ka['net']['code']==kg['net']['code'] and ka['net']['here']==2,f"together in {ka['net']} {kg['net']}")
        else:
            a=await person('Ada',AT(0)); await pick(a,'RACE ONLINE'); await name(a,'Ada'); check(await until(a,green,14),'alone in a public race, with %d karts'%len((await kw(a))['all'])); await a.wait_for_timeout(4000)
            g,c=await asyncio.gather(person('Ben',AT(1)),person('Cat',AT(2)))
            for q,n in ((g,'Ben'),(c,'Cat')): await pick(q,'RACE ONLINE'); await name(q,n); check(await until(q,green,8),n+' races at once')
            await c.wait_for_timeout(3000); codes={(await kw(q))['net']['code'] for q in (a,g,c)}; check(len(codes)==1,f'all in one room {codes}'); await same([a,g,c],'all see the same'); await c.screenshot(path=OUT+'/public.png')
        await b.close(); say('DONE',f'with {len(bad)} FAIL' if bad else 'ok')
asyncio.run(asyncio.wait_for(main(),{'merge':280,'replay':400,'quali':400}.get(STORY,115)))
