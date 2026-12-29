// A Claude artifact serves text but not packed files, so the engine (gzip) and the game are kept as base64 text and turned back here on the way in.
{
  const GAME = ['game0.txt', 'game1.txt', 'game2.txt'], PHONE = ['phone0.txt', 'phone1.txt']
  const get = window.fetch.bind(window)
  const unbase = () => { let rest = ''; return new TransformStream({
    transform(piece, out) { rest += piece; const n = rest.length - (rest.length % 4); if (!n) return; const s = atob(rest.slice(0, n)); rest = rest.slice(n); const b = new Uint8Array(s.length); for (let i = 0; i < b.length; i++) b[i] = s.charCodeAt(i); out.enqueue(b) }
  }) }
  window.fetch = async (what, ...more) => {
    const name = String(what?.url ?? what).split('?')[0]; const engine = name.endsWith('index.wasm')
    if (!engine && !name.endsWith('.pck')) return get(what, ...more)
    const parts = await Promise.all((engine ? ['engine.txt'] : /track-[^/]*\.pck$/.test(name) ? [name.replace(/\.pck$/, '.txt')] : name.endsWith('phone.pck') ? PHONE : GAME).map((n) => get(n, ...more)))      // A file can be 32 MB at most, so the game comes in parts
    const bad = parts.find((p) => !p.ok); if (bad) return bad
    let at = 0, from = parts[0].body.getReader()
    const body = new ReadableStream({ async pull(out) { for (;;) { const { done, value } = await from.read(); if (!done) return out.enqueue(value); if (++at === parts.length) return out.close(); from = parts[at].body.getReader() } } })
    const bytes = body.pipeThrough(new TextDecoderStream()).pipeThrough(unbase())
    return new Response(engine ? bytes.pipeThrough(new DecompressionStream('gzip')) : bytes, { headers: { 'content-type': engine ? 'application/wasm' : 'application/octet-stream' } })
  }
}
