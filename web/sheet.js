// Typing on the web: Godot can't open a phone's keyboard well, so names and codes are asked for by the page itself.
// Sheet.ask(JSON of {title, text, fields: [{name, label, value, max, caps}], ok}) and the answer goes to Sheet.listen's function as JSON, or '' when they went back.
window.Sheet = (() => {
  let tell = () => {}, open = null
  const el = (tag, text, more) => Object.assign(document.createElement(tag), text == null ? {} : { textContent: text }, more)
  const css = `#sheet{position:fixed;inset:0;box-sizing:border-box;overscroll-behavior:contain;display:grid;place-items:safe center;background:#0009;font:600 18px/1.35 "Barlow Condensed","Arial Narrow",system-ui,sans-serif;color:#f7f7f2;z-index:9;padding:max(12px,env(safe-area-inset-top)) max(12px,env(safe-area-inset-right)) 12px max(12px,env(safe-area-inset-left));overflow:auto}
#sheet>div{background:#0b0d0f;border-top:8px solid #f5ba0d;border-radius:8px;padding:18px 22px 20px;width:min(420px,100%);box-sizing:border-box}#sheet h2{font-size:28px;margin:0 0 6px;font-style:italic}#sheet p{margin:0 0 12px;color:#ccc}
#sheet label{display:block;margin:0 0 12px}#sheet input{display:block;width:100%;box-sizing:border-box;margin-top:4px;padding:10px 12px;font:inherit;font-size:20px;color:#0b0d0f;background:#f7f7f2;border:0;border-radius:6px}
#sheet button{font:inherit;font-size:20px;min-height:46px;padding:8px 20px;border:0;border-radius:6px;margin:4px 10px 0 0;cursor:pointer;background:#2b3036;color:#fff}#sheet button.main{background:#f5ba0d;color:#0b0d0f}#sheet .code{margin:16px 0 0}#sheet .code b{font-size:26px;letter-spacing:.12em;color:#f5ba0d;user-select:text}#sheet #sheet-says{min-height:1.35em;margin:8px 0}#sheet :focus-visible{outline:3px solid #fff;outline-offset:2px}
@media(max-height:430px){#sheet{font-size:16px;padding:8px max(10px,env(safe-area-inset-right)) max(8px,env(safe-area-inset-bottom)) max(10px,env(safe-area-inset-left))}#sheet>div{border-top-width:5px;padding:10px 18px 12px;width:min(520px,100%)}#sheet h2{font-size:22px;margin:0 0 2px}#sheet p,#sheet label{margin-bottom:8px}#sheet input{padding:7px 10px;font-size:18px}#sheet button{font-size:18px;min-height:44px;padding:6px 18px}#sheet .code{margin-top:8px}#sheet .code b{font-size:20px}#sheet #sheet-says{margin:4px 0}}`
  // The part of the page that a phone's keyboard leaves free. The panel stays in there, and what doesn't fit can be scrolled.
  const room = () => { const v = window.visualViewport; if (open && v) Object.assign(open.style, { top: v.offsetTop + 'px', height: v.height + 'px', bottom: 'auto' }) }
  for (const kind of ['resize', 'scroll']) window.visualViewport?.addEventListener(kind, room)
  const close = (answer) => { if (!open) return; open.remove(); open = null; document.querySelector('canvas')?.focus(); tell(answer) }
  /** An empty panel over the game. Gives what to put things in. */
  function panel(title, text) {
    close(''); if (!document.getElementById('sheet-css')) document.head.append(el('style', css, { id: 'sheet-css' }))
    open = el('div', null, { id: 'sheet' }); open.setAttribute('role', 'dialog'); open.setAttribute('aria-modal', 'true'); open.setAttribute('aria-label', title); const box = open.appendChild(el('div')); box.append(el('h2', title)); if (text) box.append(el('p', text))
    for (const kind of ['keydown', 'keyup', 'keypress', 'pointerdown', 'touchstart']) open.addEventListener(kind, (e) => { e.stopPropagation(); if (kind === 'keydown' && e.key === 'Escape') close('') })
    document.body.append(open); room(); return box
  }
  function ask(json) {
    const it = JSON.parse(json), box = panel(it.title, it.text)
    const inputs = it.fields.map((f) => { const l = el('label', f.label), i = el('input', null, { value: f.value ?? '', maxLength: f.max ?? 20, autocomplete: 'off', spellcheck: false, enterKeyHint: 'go' }); if (f.caps) i.autocapitalize = 'characters'; l.append(i); box.append(l); return [f, i] })
    const done = () => { const out = {}; for (const [f, i] of inputs) { const v = i.value.trim(); if (!v) return i.focus(); out[f.name] = f.caps ? (/dl-room=([a-z0-9]+)/i.exec(v)?.[1] ?? /\/join\/([a-z0-9]+)/i.exec(v)?.[1] ?? v.replace(/[^a-z0-9]/gi, '')).toUpperCase() : v } close(JSON.stringify(out)) }
    box.append(el('button', it.ok ?? 'OK', { type: 'button', className: 'main', onclick: done }), el('button', 'Back', { type: 'button', onclick: () => close('') }))
    box.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target.tagName === 'INPUT') done() }); (inputs.find(([, i]) => !i.value) ?? inputs[0])?.[1].focus()
  }
  // The site's own link and invite sheet only work for a game that everyone may see. A hidden one says so in this header, and its friends come straight to the game's address.
  let isHidden = true
  fetch(location.pathname, { method: 'HEAD' }).then((r) => { isHidden = !r.ok || /noindex/.test(r.headers.get('x-robots-tag') ?? '') }, () => {})
  const own = (code) => { const u = new URL(location.origin + location.pathname); u.searchParams.set('dl-room', code); return u.href }
  /** Copies while the page still counts the press: the old way first, as it also works in the site's frame and in Safari. */
  async function copy(input) {
    input.focus(); input.select(); input.setSelectionRange(0, input.value.length)
    try { if (document.execCommand('copy')) return true } catch { /* The new way, then. */ }
    try { await navigator.clipboard.writeText(input.value); return true } catch { return false }
  }
  /** The room's link and code, to send to friends. It is copied at once if the browser lets us, and there is always a button and the text itself. */
  function share(code, link) {
    if (!isHidden && window.DevsListened?.invite()) return
    const url = !isHidden && link ? link : own(code); const box = panel('Invite friends', 'Send them this link. They can join at any time, even in the middle of a race.')
    const input = el('input', null, { value: url, readOnly: true, id: 'sheet-link', onclick: () => input.select() }); input.setAttribute('aria-label', 'Link to this room')
    const button = el('button', 'Copy link', { type: 'button', className: 'main' }); const says = el('p', '', { id: 'sheet-says' }); says.setAttribute('role', 'status')
    const show = (ok, pressed) => { if (ok) { button.textContent = 'Link copied ✓'; says.textContent = 'Paste it in a message to your friends.' } else if (pressed) says.textContent = 'This browser won\'t let the game copy. Select the link above and copy it yourself.' }
    button.onclick = async () => { button.textContent = 'Copy link'; show(await copy(input), true) }
    box.append(input, says, button)
    if (navigator.share && matchMedia('(pointer: coarse)').matches) box.append(el('button', 'Share…', { type: 'button', onclick: () => navigator.share({ title: 'Super Karting GP', text: 'Race me', url }).catch(() => {}) }))
    box.append(el('button', 'Back', { type: 'button', onclick: () => close('') })); const p = el('p', 'Or they pick JOIN WITH A CODE and type '); p.append(el('b', code)); p.className = 'code'; box.append(p); button.focus()
    copy(input).then((ok) => { show(ok, false); button.focus() })
  }
  /** A lap to beat, as a link that holds the whole lap. It goes behind the #, so no server ever sees it. */
  function challenge(code, words) {
    // The site opens the game in a frame, so a link to the game's own address would lose the lap on its way there. The site's play page hands it on.
    const url = (isHidden ? location.origin + location.pathname : 'https://devslistened.tadhglewis.com/games/' + location.hostname.split('.')[0] + '/play') + '#lap=' + code; const box = panel('Send your lap', words + ' Your friend races your ghost.')
    const input = el('input', null, { value: url, readOnly: true, id: 'sheet-link', onclick: () => input.select() }); input.setAttribute('aria-label', 'Link to your lap')
    const button = el('button', 'Copy link', { type: 'button', className: 'main' }); const says = el('p', '', { id: 'sheet-says' }); says.setAttribute('role', 'status')
    button.onclick = async () => { const ok = await copy(input); button.textContent = ok ? 'Link copied ✓' : 'Copy link'; says.textContent = ok ? 'Paste it in a message to your friend.' : 'This browser won\'t let the game copy. Select the link above and copy it yourself.' }
    box.append(input, says, button); if (navigator.share && matchMedia('(pointer: coarse)').matches) box.append(el('button', 'Share…', { type: 'button', onclick: () => navigator.share({ title: 'Super Karting GP', text: words, url }).catch(() => {}) }))
    box.append(el('button', 'Back', { type: 'button', onclick: () => close('') }), el('p', 'They can also pick TIME TRIAL, then RACE A FRIEND\'S LAP, and paste it there.', { className: 'code' })); button.focus()
  }
  return { ask, share, challenge, close: () => close(''), listen: (f) => { tell = f }, invited: () => new URLSearchParams(location.search).get('dl-room')?.toUpperCase() ?? '' }
})()
