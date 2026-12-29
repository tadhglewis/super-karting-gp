// A Claude artifact serves text but not packed files, so the engine (gzip) and the game are kept as base64 text and turned back here on the way in.
{
  const get = window.fetch.bind(window)
  const unbase = () => { let rest = ''; return new TransformStream({
    transform(piece, out) { rest += piece; const n = rest.length - (rest.length % 4); if (!n) return; const s = atob(rest.slice(0, n)); rest = rest.slice(n); const b = new Uint8Array(s.length); for (let i = 0; i < b.length; i++) b[i] = s.charCodeAt(i); out.enqueue(b) }
  }) }
  window.fetch = async (what, ...more) => {
    const name = String(what?.url ?? what).split('?')[0]; const engine = name.endsWith('index.wasm')
    if (!engine && !name.endsWith('index.pck')) return get(what, ...more)
    const packed = await get(engine ? 'engine.txt' : 'game.txt', ...more)
    if (!packed.ok) return packed
    const bytes = packed.body.pipeThrough(new TextDecoderStream()).pipeThrough(unbase())
    return new Response(engine ? bytes.pipeThrough(new DecompressionStream('gzip')) : bytes, { headers: { 'content-type': engine ? 'application/wasm' : 'application/octet-stream' } })
  }
}
