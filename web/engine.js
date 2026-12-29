// Godot's engine is 38 MB and the site takes files up to 25 MB, so it is packed as engine.bin (about 9 MB) and unpacked here on the way in.
{
  const get = window.fetch.bind(window)
  window.fetch = async (what, ...more) => {
    if (!String(what?.url ?? what).split('?')[0].endsWith('index.wasm')) return get(what, ...more)
    const packed = await get('engine.bin', ...more)
    return packed.ok ? new Response(packed.body.pipeThrough(new DecompressionStream('gzip')), { headers: { 'content-type': 'application/wasm' } }) : packed
  }
}
