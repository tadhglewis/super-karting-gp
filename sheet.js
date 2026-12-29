// Typing on the web: Godot can't open a phone's keyboard well, so names and codes are asked for by the page itself.
// Sheet.ask(JSON of {title, text, fields: [{name, label, value, max, caps}], ok}) and the answer goes to Sheet.listen's function as JSON, or '' when they went back.
window.Sheet = (() => {
  let tell = () => {}, open = null
  const el = (tag, text, more) => Object.assign(document.createElement(tag), text == null ? {} : { textContent: text }, more)
  const css = `#sheet{position:fixed;inset:0;display:grid;place-items:center;background:#0009;font:600 18px/1.35 "Barlow Condensed","Arial Narrow",system-ui,sans-serif;color:#f7f7f2;z-index:9;padding:max(12px,env(safe-area-inset-top)) max(12px,env(safe-area-inset-right)) 12px max(12px,env(safe-area-inset-left));overflow:auto}
#sheet>div{background:#0b0d0f;border-top:8px solid #f5ba0d;border-radius:8px;padding:18px 22px 20px;width:min(420px,100%);box-sizing:border-box}#sheet h2{font-size:28px;margin:0 0 6px;font-style:italic}#sheet p{margin:0 0 12px;color:#ccc}
#sheet label{display:block;margin:0 0 12px}#sheet input{display:block;width:100%;box-sizing:border-box;margin-top:4px;padding:10px 12px;font:inherit;font-size:20px;color:#0b0d0f;background:#f7f7f2;border:0;border-radius:6px}
#sheet button{font:inherit;font-size:20px;min-height:46px;padding:8px 20px;border:0;border-radius:6px;margin:4px 10px 0 0;cursor:pointer;background:#2b3036;color:#fff}#sheet button.main{background:#f5ba0d;color:#0b0d0f}#sheet :focus-visible{outline:3px solid #fff;outline-offset:2px}`
  const close = (answer) => { if (!open) return; open.remove(); open = null; document.querySelector('canvas')?.focus(); tell(answer) }
  function ask(json) {
    const it = JSON.parse(json); close(''); if (!document.getElementById('sheet-css')) document.head.append(el('style', css, { id: 'sheet-css' }))
    open = el('div', null, { id: 'sheet' }); open.setAttribute('role', 'dialog'); open.setAttribute('aria-modal', 'true'); const box = open.appendChild(el('div')); box.append(el('h2', it.title)); if (it.text) box.append(el('p', it.text))
    const inputs = it.fields.map((f) => { const l = el('label', f.label), i = el('input', null, { value: f.value ?? '', maxLength: f.max ?? 20, autocomplete: 'off', spellcheck: false, enterKeyHint: 'go' }); if (f.caps) i.autocapitalize = 'characters'; l.append(i); box.append(l); return [f, i] })
    const done = () => { const out = {}; for (const [f, i] of inputs) { const v = i.value.trim(); if (!v) return i.focus(); out[f.name] = f.caps ? (/dl-room=([a-z0-9]+)/i.exec(v)?.[1] ?? /\/join\/([a-z0-9]+)/i.exec(v)?.[1] ?? v.replace(/[^a-z0-9]/gi, '')).toUpperCase() : v } close(JSON.stringify(out)) }
    box.append(el('button', it.ok ?? 'OK', { type: 'button', className: 'main', onclick: done }), el('button', 'Back', { type: 'button', onclick: () => close('') }))
    for (const kind of ['keydown', 'keyup', 'keypress', 'pointerdown', 'touchstart']) open.addEventListener(kind, (e) => { e.stopPropagation(); if (kind === 'keydown') { if (e.key === 'Enter' && e.target.tagName === 'INPUT') done(); if (e.key === 'Escape') close('') } })
    document.body.append(open); (inputs.find(([, i]) => !i.value) ?? inputs[0])?.[1].focus()
  }
  /** Sends or copies the room's link. Gives what happened, for the game to show. */
  async function share(code, link) {
    let url = link; if (!url) { const u = new URL(location.origin + location.pathname); u.searchParams.set('dl-room', code); url = u.href }
    if (matchMedia('(pointer: coarse)').matches && navigator.share) try { await navigator.share({ title: 'Kerb Weight', text: 'Race me', url }); return tell('!Sent') } catch (e) { if (e.name === 'AbortError') return }
    try { await navigator.clipboard.writeText(url); return tell('!Link copied') } catch { /* Not allowed in a frame: the old way */ }
    const t = el('textarea', url); document.body.append(t); t.select(); const ok = document.execCommand('copy'); t.remove(); document.querySelector('canvas')?.focus(); tell(ok ? '!Link copied' : '!Copying is blocked here. Tell them the code')
  }
  return { ask, share, listen: (f) => { tell = f }, invited: () => new URLSearchParams(location.search).get('dl-room')?.toUpperCase() ?? '' }
})()
