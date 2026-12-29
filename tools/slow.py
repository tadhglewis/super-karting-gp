"""Passes everything on to the local rooms server, late: python3 slow.py <port> <ms each way> [jitter ms]. For trying a race with the delay of a real connection."""
import sys, asyncio, random, os
PORT, MS, JIT = int(sys.argv[1]), float(sys.argv[2]), float(sys.argv[3]) if len(sys.argv) > 3 else 0
async def pipe(r, w):
    q = asyncio.Queue(); loop = asyncio.get_running_loop()
    async def out():
        while True:
            at, d = await q.get(); await asyncio.sleep(max(at - loop.time(), 0))
            if not d: w.close(); return
            w.write(d); await w.drain()
    t = asyncio.create_task(out())
    try:
        while d := await r.read(65536): q.put_nowait((loop.time() + (MS + random.random() * JIT) / 1000, d))
    except ConnectionError: pass
    q.put_nowait((loop.time(), b'')); await asyncio.gather(t, return_exceptions=True)
async def one(r, w):
    a, b = await asyncio.open_connection(os.environ.get('ROOMS', '127.0.0.1'), 9400); await asyncio.gather(pipe(r, b), pipe(a, w), return_exceptions=True)
async def main():
    s = await asyncio.start_server(one, '0.0.0.0', PORT); await s.serve_forever()
asyncio.run(main())
