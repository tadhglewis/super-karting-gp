class_name Photo
extends Node
## Takes pictures of a moment of the race. Blur is made the way a real camera makes it: the picture is drawn many times, each a little later or from another point of the lens, and all of them become one.
## So wheels turn while the shutter is open, and only what is in focus stays sharp. No game engine effect is needed, and it works in every browser.

const LOOKS := ["As it is", "Warm", "Cold", "Faded", "Black and white", "Hard"]
const SHAPES := ["Screen", "Wide", "Square", "Upright", "Story"]
const RATIOS := [0.0, 16.0 / 9.0, 1.0, 4.0 / 5.0, 9.0 / 16.0]
const MOVES := ["Off", "A little", "Medium", "A lot"]
const OPEN := [0.0, 0.010, 0.022, 0.050]      ## Seconds the shutter stays open
const DEPTHS := ["Off", "A little", "Medium", "A lot"]
const LENS := [0.0, 0.010, 0.022, 0.045]     ## How far something far away moves in the picture, in halves of its height

var replay: Replay
var on := false
var busy := false
var look := 0
var shape := 0
var moving := 1
var depth := 1
var words := true
var only := false                 ## Opened from the pause page, so BACK goes there and not to the replay
var _all: SubViewport            ## Where the many become one
var _one: TextureRect
var _print: SubViewport          ## and where that gets its look and its words
var _film: ShaderMaterial
var _show: TextureRect           ## The same on the screen, before you take it
var _top: CanvasLayer
var _wait := 0.0
var _n := 0
var _key := 0
var _name: Label
var times := 40                   ## How often the picture is drawn when there is blur
var long := 0                     ## The long side of a photo in pixels, when a test wants its own
var last: Image                   ## The last picture, for tests
var file := ""

func _ready() -> void:
	_all = SubViewport.new(); _all.disable_3d = true; _all.use_hdr_2d = true; _all.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; _all.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_all)
	_one = TextureRect.new(); _one.set_anchors_preset(Control.PRESET_FULL_RECT); _one.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _one.stretch_mode = TextureRect.STRETCH_SCALE; _all.add_child(_one)
	_film = ShaderMaterial.new(); _film.shader = load("res://shaders/film.gdshader")
	var l := CanvasLayer.new(); l.layer = -9; add_child(l); _show = TextureRect.new(); _show.set_anchors_preset(Control.PRESET_FULL_RECT); _show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _show.mouse_filter = Control.MOUSE_FILTER_IGNORE; _show.visible = false; _show.material = _plain(); l.add_child(_show)
	_top = CanvasLayer.new(); _top.layer = 2; _top.visible = false; add_child(_top); _looks(_top)      # Over the last step of the picture (World.grade), under the menus

static func _plain() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/show.gdshader"); return m

## The look, as the last thing over a picture that is already there.
func _looks(on_: Node) -> void:
	var b := BackBufferCopy.new(); b.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; on_.add_child(b); var c := ColorRect.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.material = _film; on_.add_child(c)

func open(alone := false) -> void:
	on = true; only = alone; if long == 0: times = 16 if replay.main.light else 40
	replay.main.picture.layers = true; replay.grab(); replay.play(false); _wait = 0.0; _key = 0; _one.texture = _view().get_texture(); _show.visible = false; replay.bar.fill()

func close() -> void:
	if not on: return
	on = false; busy = false; _n = 0; replay.main.picture.layers = false; _show.visible = false; _top.visible = false; _all.render_target_update_mode = SubViewport.UPDATE_DISABLED; _resize(Vector2i.ZERO); replay.bar.fill(); replay._still = false

func _view() -> SubViewport: return replay.main.picture.view
func _screen() -> Vector2: return get_viewport().get_visible_rect().size

## The part of the screen that will be in the picture.
func frame() -> Rect2:
	var s := _screen(); if shape == 0: return Rect2(Vector2.ZERO, s)
	var r: float = RATIOS[shape]; var z := Vector2(minf(s.x, s.y * r), 0); z.y = z.x / r; return Rect2((s - z) * 0.5, z)

func blurs() -> bool: return moving > 0 or depth > 0

## On the screen: sharp while you look round, and blurred like the picture as soon as you hold still.
func watch(delta: float) -> void:
	var r := replay; _film.set_shader_parameter("look", look); _top.visible = look > 0; var key := hash([r.t, r.yaw, r.pitch, r.far, r.fov, r.lean, r.shift, moving, depth, r.focus.get_instance_id(), _view().size])
	if key != _key: _key = key; _wait = 0.0; _n = 0; _show.visible = false; _all.render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	_wait += delta
	if _wait < 0.35 or not blurs() or r.playing: return
	if _n == 0 and _all.size != _view().size: _all.size = _view().size; return      # The new size takes a frame to arrive: until then the first of the many would miss, and all of it would stay darker
	if _n >= times: _all.render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	_step(_n, r.main.cam, r.fov); _n += 1
	if _n == 2: _show.texture = _all.get_texture(); _show.visible = true

## Draws one of the many: a moment of the open shutter, and a point of the lens.
func _step(i: int, cam: Camera3D, fov_: float) -> void:
	var r := replay; if i == 0: r.turned.clear(); for k in r.tape.karts: if is_instance_valid(k.r.view): r.turned[k.r] = Vector2(k.r.view.turned, k.r.view.axle_turned)
	var at := r.t; var u := fmod(i * 0.61803399 + 0.5, 1.0)
	if moving > 0: r.t = maxf(at - OPEN[moving] * u, r.tape.start()); r.ago = OPEN[moving] * u; r._still = false; r.pose(0.0); r.t = at; r.ago = -1.0; r._still = false
	r.stand(cam, r.middle(), r._way); cam.fov = fov_
	if depth > 0:      # Points spread evenly over a round lens, all of them looking at the kart
		var d := sqrt((i + 0.5) / times); var a := i * 2.39996323; var wide: float = LENS[depth] * r.far * tan(deg_to_rad(r.fov * 0.5)); var to := r.middle() + r.shift; var up := cam.basis.y; var p := cam.position + (cam.basis.x * cos(a) + up * sin(a)) * d * wide; p.y = maxf(p.y, r.main.track.land(p.x, p.z) + 0.05); cam.look_at_from_position(p, to, up)
	_one.modulate = Color(1, 1, 1, 1.0 / (i + 1)); _all.render_target_update_mode = SubViewport.UPDATE_ONCE

func _resize(to: Vector2i) -> void:
	if to == Vector2i.ZERO: replay.main.picture.resize(); return
	_view().size = to; _all.size = to

## How big the picture gets: the long side in pixels.
func _long() -> int: return long if long else 1600 if replay.main.light or replay.main.picture.level == 0 else (2048 if Hud.small else 2560)

func take() -> void:
	if busy or not on: return
	busy = true; replay.play(false); var r := replay; var cam: Camera3D = r.main.cam; var box := frame(); var ratio := box.size.x / box.size.y; var side := _long(); var size := Vector2i(side, roundi(side / ratio)) if ratio >= 1.0 else Vector2i(roundi(side * ratio), side)
	var fov_ := rad_to_deg(2.0 * atan(tan(deg_to_rad(r.fov * 0.5)) * box.size.y / _screen().y)); var before := _view().size; _show.visible = false; r.main.sound.shot("click", 0.8, 0.7); r.bar.flash(); _resize(size)
	await get_tree().process_frame
	var n := times if blurs() else 1
	for i in n:
		if not on: _resize(Vector2i.ZERO); busy = false; return
		_step(i, cam, fov_); r.bar.done = float(i + 1) / n; r.bar.queue_redraw(); await RenderingServer.frame_post_draw
	last = await _finish(size); if not on: busy = false; return
	_view().size = before; r.main.picture.resize(); r._still = false; r.pose(0.0); _key = 0; busy = false; r.bar.done = 0.0; r.bar.queue_redraw(); _give(last)

## The look, and the name of the game in the corner.
func _finish(size: Vector2i) -> Image:
	_print = SubViewport.new(); _print.disable_3d = true; _print.size = size; _print.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_print); var c := TextureRect.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.texture = _all.get_texture(); c.material = _plain(); _print.add_child(c)
	var b := BackBufferCopy.new(); b.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; _print.add_child(b); var g := ColorRect.new(); g.set_anchors_preset(Control.PRESET_FULL_RECT); g.material = replay.main.world.grade.material; _print.add_child(g); if look > 0: _looks(_print)
	if words: var s := Sign.new(); s.set_anchors_preset(Control.PRESET_FULL_RECT); s.text = caption(); s.unit = minf(size.x, size.y) / 720.0; _print.add_child(s)
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := _print.get_texture().get_image(); _print.queue_free(); im.convert(Image.FORMAT_RGB8); return im

func caption() -> String:
	var r := replay.focus; return "%s   %d km/h" % [r.name, roundi(r.sim.speed() * 3.6)] if r.sim.speed() > 1.0 else r.name

## The words on a picture: the game on the left, who and how fast on the right.
class Sign:
	extends Control
	var text := ""
	var unit := 1.0
	var _head: Font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf")
	var _bold: Font = load("res://fonts/BarlowCondensed-Bold.ttf")
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := 26.0 * unit; var y := size.y - m; var a := int(34 * unit); var b := int(24 * unit); var w := _bold.get_string_size(text, 0, -1, b).x
		for k in [0, 1]:
			var c := Color(0, 0, 0, 0.45) if k == 0 else Hud.WHITE; var o := Vector2.ONE * (1.6 * unit if k == 0 else 0.0)
			draw_string(_head, Vector2(m, y) + o, "SUPER KARTING GP", 0, -1, a, c if k == 0 else Hud.YELLOW); draw_string(_bold, Vector2(size.x - m - w, y) + o, text, 0, -1, b, c)

## On the web the page shows the picture, with buttons to save and to share it. There you can also hold it with a finger or right-click it, which works even where a page may not save files. Elsewhere it goes into a folder.
func _give(im: Image) -> void:
	var name_ := "super-karting-gp-%s.jpg" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	if not OS.has_feature("web"):
		DirAccess.make_dir_recursive_absolute("user://photos"); file = "user://photos/" + name_; im.save_jpg(file, 0.93); replay.bar.tell("Saved to " + ProjectSettings.globalize_path(file)); return
	JavaScriptBridge.eval(PAGE, true); JavaScriptBridge.eval("kwPhoto(%s,%s)" % [JSON.stringify(Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.93))), JSON.stringify(name_)], true)

const PAGE := """
window.kwPhoto ??= (data, name) => {
  const bytes = Uint8Array.from(atob(data), (c) => c.charCodeAt(0)), file = new File([bytes], name, { type: 'image/jpeg' }), url = URL.createObjectURL(file)
  const el = (tag, more, css) => { const e = Object.assign(document.createElement(tag), more); e.style.cssText = css ?? ''; return e }
  const all = el('div', { id: 'kw-photo' }, 'position:fixed;inset:0;z-index:9;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;background:#08090af2;font:600 20px/1.3 "Barlow Condensed","Arial Narrow",system-ui,sans-serif;color:#f7f7f2;padding:max(14px,env(safe-area-inset-top)) max(14px,env(safe-area-inset-right)) max(14px,env(safe-area-inset-bottom)) max(14px,env(safe-area-inset-left));box-sizing:border-box')
  all.setAttribute('role', 'dialog'); all.setAttribute('aria-modal', 'true'); all.setAttribute('aria-label', 'Your photo')
  const close = () => { all.remove(); URL.revokeObjectURL(url); document.querySelector('canvas')?.focus() }
  for (const kind of ['keydown', 'keyup', 'keypress', 'pointerdown', 'mousedown', 'touchstart', 'wheel']) all.addEventListener(kind, (e) => { e.stopPropagation(); if (kind === 'keydown' && e.key === 'Escape') close() })
  const button = (text, main, onclick) => el('button', { type: 'button', textContent: text, onclick }, `font:inherit;min-height:46px;padding:8px 22px;border:0;border-radius:6px;cursor:pointer;${main ? 'background:#f5ba0d;color:#0b0d0f' : 'background:#2b3036;color:#fff'}`)
  const row = el('div', {}, 'display:flex;flex-wrap:wrap;gap:10px;justify-content:center;flex:none')
  const save = button('Save photo', true, () => { const a = el('a', { href: url, download: name }); document.body.append(a); a.click(); a.remove() }); row.append(save)
  if (matchMedia('(pointer: coarse)').matches && navigator.canShare?.({ files: [file] })) row.append(button('Share…', false, () => navigator.share({ files: [file] }).catch(() => {})))
  row.append(button('Back', false, close))
  all.append(el('img', { src: url, alt: 'Your photo of the race' }, 'min-height:0;flex:0 1 auto;max-width:100%;max-height:calc(100% - 100px);object-fit:contain;border-radius:4px;-webkit-touch-callout:default;user-select:auto'), row)
  document.body.append(all); save.focus()
}
"""
