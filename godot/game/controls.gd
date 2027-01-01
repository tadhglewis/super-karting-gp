class_name Controls
extends CanvasLayer
## Steering, gas and brake from a keyboard, a controller or a touchscreen. It notices which one you use, and you can change over at any time.

signal used(device: int)
signal pressed(what: String)     ## camera, rescue, pause, tap (for the wheel nuts), pit

enum { KEYS, PAD, TOUCH }
enum { SLIDE, BUTTONS, TILT }
var device := KEYS
var steer := 0.0                 ## 1 is left, as in the simulation
var gas := 0.0
var brake := 0.0
var back := false                ## Looking behind
var driving := false:            ## The touch controls only show while you drive
	set(on): driving = on; if not on: _touch.clear()
# Settings
var help := 1                    ## 0 simulator, 1 realistic, 2 arcade
var sense := 1.0                 ## Steering strength
var touch_steer := SLIDE
var auto_gas := false
var own_gears := false           ## You change the gears yourself, on a kart that has them
var _gears := false              ## This kart has them, and they wait for you
var _wish := 0                   ## The gear change you asked for, and how long it still counts
var _wish_for := 0.0
var swap := false                ## Pedals on the left
var rumble := true
var pad := -1
var _touch := {}                 ## Finger to [what, where it started]
var _view: Control
var _tilt := 0.0
var _tilt_from := 0.0
var _tilt_ready := false
var _tilt_hear: JavaScriptObject
var _shape := {}
var _loose := 0.0         ## How much of its grip the loaded rear tyre uses, and how much of that sideways
var _side := 0.0
var _along := 0.0
var _tuck := 0.0
var _ease := 1.0
var _was_slip := 0.0
var _weight := 600.0      ## On the rear axle, evened out
var _drive := 1.0
var _feed := 1.0
var _ramp := 0.0
var _asked := 0.0         ## What you ask for, after the keys were made smooth
var _turned := 0.0        ## Seconds the steering has been well over
var _braked := false
var _still := 0.0
var _flick := false       ## The brake came after the steering: throw the back out

func _ready() -> void:
	layer = 5; _view = Control.new(); _view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _view.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_view); _view.draw.connect(_paint); _view.visible = false
	for a: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN]]:
		var e := InputEventJoypadButton.new(); e.device = -1; e.button_index = a[1]
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)
	for a: Array in [["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0], ["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new(); e.device = -1; e.axis = a[1]; e.axis_value = a[2]
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)
	Input.joy_connection_changed.connect(func(id: int, on: bool) -> void:
		if on and device != TOUCH: _use(PAD); pad = id
		elif not on and id == pad: pad = -1; if device == PAD: _use(KEYS); if driving: pressed.emit("pause"))
	if DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile") or OS.has_feature("web") and str(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches")) in ["true", "1"]): device = TOUCH      # An iPad says that it is a Mac

func _process(_delta: float) -> void:
	_view.visible = driving and device == TOUCH
	if _view.visible: _view.queue_redraw()

func _use(d: int) -> void:
	if d == device: return
	device = d; used.emit(d)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		_use(KEYS)
		if driving:
			match e.physical_keycode:
				KEY_C, KEY_V: pressed.emit("camera")
				KEY_R, KEY_BACKSPACE: pressed.emit("rescue")
				KEY_T: pressed.emit("again")
				KEY_E, KEY_X: _ask_gear(1)
				KEY_Q, KEY_Z: _ask_gear(-1)
				KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: pressed.emit("tap")
				KEY_ESCAPE, KEY_P: pressed.emit("pause"); get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		pad = e.device; _use(PAD)
		if driving:
			match e.button_index:
				JOY_BUTTON_Y: pressed.emit("camera")
				JOY_BUTTON_BACK, JOY_BUTTON_X: pressed.emit("rescue" if e.button_index == JOY_BUTTON_BACK else "tap")
				JOY_BUTTON_A: pressed.emit("tap")
				JOY_BUTTON_RIGHT_SHOULDER: _ask_gear(1)
				JOY_BUTTON_LEFT_SHOULDER: _ask_gear(-1)
				JOY_BUTTON_START: pressed.emit("pause"); get_viewport().set_input_as_handled()
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.35: pad = e.device; _use(PAD)
	elif e is InputEventScreenTouch:
		_use(TOUCH)
		if not driving: return
		if e.pressed: _finger(e.index, e.position)
		else: _touch.erase(e.index)
	elif e is InputEventScreenDrag and _touch.has(e.index):
		var t: Array = _touch[e.index]
		if t[0] in ["gas", "brake"]:       # A thumb can roll from one pedal to the other
			var k := _pedal_at(e.position); if k: t[0] = k      # and one that slides off keeps pressing until it lifts
		elif t[0] in ["left", "right"]: t[0] = "left" if e.position.x < (_shape.left as Rect2).end.x + 6 else "right"
		t[2] = e.position

## One gear up or down. If the kart is still too fast for the lower one, it goes in as soon as it can.
func _ask_gear(way: int) -> void:
	if _gears: _wish = clampi(_wish + way, -2, 2) if signi(_wish) == way and _wish_for > 0.0 else way; _wish_for = 0.45

## The pedal under a thumb. Everything in the lower corner belongs to one of them, so you never have to look: split halfway between the two.
func _pedal_at(p: Vector2) -> String:
	if not _shape.has("brake"): return ""
	var b: Rect2 = _shape.brake; if auto_gas: return "brake" if b.grow(b.size.x * 0.35).has_point(p) else ""
	var g: Rect2 = _shape.gas; var all := b.merge(g); var spare := g.size.x * 0.45; if p.y < g.position.y - g.size.y * 0.45 or p.x < all.position.x - spare or p.x > all.end.x + spare: return ""
	var mid := (b.end.x + g.position.x) * 0.5 if b.position.x < g.position.x else (g.end.x + b.position.x) * 0.5
	return "gas" if (p.x > mid) == (g.position.x > b.position.x) else "brake"

func _finger(i: int, p: Vector2) -> void:
	if _shape.is_empty(): _paint_shapes(_view.size)
	for k: String in ["up", "down"]: if _shape.has(k) and (_shape[k] as Rect2).grow(4.0 * Hud.pt).has_point(p): _touch[i] = [k, p, p]; _ask_gear(1 if k == "up" else -1); return
	var pedal := _pedal_at(p); if pedal: _touch[i] = [pedal, p, p]; pressed.emit("tap"); return
	for k: String in ["pause", "camera", "rescue", "left", "right"]:
		if _shape.has(k) and (_shape[k] as Rect2).grow(16 if k in ["gas", "brake", "left", "right"] else 6).has_point(p):
			if k in ["pause", "camera", "rescue"]: pressed.emit(k); return
			_touch[i] = [k, p, p]; pressed.emit("tap"); return
	pressed.emit("tap")
	var half := _view.size.x * 0.5
	if touch_steer == SLIDE and ((p.x > half) if swap else (p.x < half)): _touch[i] = ["wheel", p, p]
	else: _touch[i] = ["none", p, p]

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: _touch.clear()

static func curve(x: float) -> float: return signf(x) * pow(absf(x), 1.5)

## How far the player turns the wheel, from -1 to 1. `steer` has the help in it as well, which steers against a slide by itself.
func asked() -> float: return _asked

## Reads everything, and helps the steering as much as the player asked for.
func read(delta: float, s: KartSim) -> void:
	var want := 0.0; var g := 0.0; var b := 0.0; var digital := false; back = false; _gears = s.gears and own_gears; s.by_itself = not _gears
	if _wish != 0:
		_wish_for -= delta
		if _wish_for <= 0.0 or not _gears: _wish = 0
		elif s.shift(signi(_wish)): _wish -= signi(_wish)
	if device == PAD and pad >= 0:
		var x := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X); x = signf(x) * clampf((absf(x) - 0.10) / 0.86, 0.0, 1.0); want = -curve(x)
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT): want = 1.0; digital = true
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT): want = -1.0; digital = true
		g = maxf(_trigger(JOY_AXIS_TRIGGER_RIGHT), 1.0 if Input.is_joy_button_pressed(pad, JOY_BUTTON_A) else 0.0); b = maxf(_trigger(JOY_AXIS_TRIGGER_LEFT), 0.8 if Input.is_joy_button_pressed(pad, JOY_BUTTON_B) else 0.0)
		back = Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_STICK) or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN) or not _gears and (Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER))
	elif device == TOUCH:
		for f: Array in _touch.values():
			match f[0]:
				"gas": g = 1.0
				"brake": b = 0.9
				"left": want += 1.0; digital = true
				"right": want -= 1.0; digital = true
				"wheel": want = -clampf((f[2].x - f[1].x) / _span(), -1.0, 1.0); want = signf(want) * pow(absf(want), 1.25)
		if touch_steer == TILT: want = -signf(_tilt) * pow(clampf((absf(_tilt) - 1.5) / 24.0, 0.0, 1.0), 1.2)
		if auto_gas and b == 0.0: g = 1.0
	else:
		if _key([KEY_LEFT, KEY_A]): want += 1.0
		if _key([KEY_RIGHT, KEY_D]): want -= 1.0
		if _key([KEY_UP, KEY_W]): g = 1.0
		if _key([KEY_DOWN, KEY_S]): b = 0.9
		back = _key([KEY_B, KEY_SHIFT]); digital = true
	var v := s.speed(); var asked := clampf(want * sense, -1.0, 1.0); s.calm = [0.7, 0.85, 1.0][help]; var rear := s.slip[2] if s.load[2] > s.load[3] else s.slip[3]; _loose = lerpf(_loose, rear, 1.0 - exp(-delta * 12.0)); _side = lerpf(_side, absf(s._slip_y[2] if s.load[2] > s.load[3] else s._slip_y[3]) / 0.115, 1.0 - exp(-delta * 14.0))
	# Keys go from nothing to all the way in a third of a second, starting gently, and let go faster than that, so a tap is a small correction at any speed
	if digital: _ramp = move_toward(_ramp, asked, delta * (3.4 if asked * _asked >= 0.0 and absf(asked) > absf(_asked) else 6.5)); _asked = lerpf(_asked, _ramp, 1.0 - exp(-delta * 26.0))
	else: _asked = move_toward(lerpf(_asked, asked, 1.0 - exp(-delta * 19.0)), asked, delta * 0.3); _ramp = _asked
	if help == 0:     # The wheel itself. It turns no further than halfway to where the front tyres only slide
		var need := atan(1.04 * 23.0 / maxf(v * v, 12.0)) * (1.0 + v * v * 0.0011) + 0.075; steer = move_toward(steer, _asked * lerpf(1.0, clampf(need / 0.40, 0.12, 1.0), 0.5), delta * (4.0 if digital else 14.0)); s.goal = NAN
	else:
		# You say how tight the bend should be, out of what the tyres can do at this speed on this ground, and good hands do the rest: they turn the wheel
		# until the front tyres push just that hard, and steer against it when the back comes round
		var side := s.bite * (0.93 if help == 1 else 0.88); _along = lerpf(_along, minf(absf(s.g_force.z) * 9.81, side * 0.6), 1.0 - exp(-delta * 5.0)); var along := minf(_along, side * 0.6); side = sqrt(side * side - along * along * 0.8)
		var goal := _asked * minf(0.40 * v, side / maxf(v, 1.0)); goal *= 1.0 - clampf((_side - 0.95) * 0.8, 0.0, 0.40)
		# Lift, and the weight goes to the front: the nose tucks in. On the gas it runs a little wide
		_tuck = lerpf(_tuck, clampf(-s.g_force.z * 0.45, -0.045, 0.10) * smoothstep(5.0, 10.0, v), 1.0 - exp(-delta * 9.0)); goal *= 1.0 + _tuck; s.goal = goal
		var share := clampf(absf(goal) * v / maxf(s.bite, 2.0), 0.0, 0.97); var push := share * (0.66 + 0.24 * share * share)      # How far the front tyres must slip for that push, 1 is the most
		if s.hang > 0.0: push = lerpf(push, 0.62, minf(s.hang * 1.6, 1.0))
		var ahead := maxf(s.vel.dot(-s.basis.z), 2.0); var goes := atan((-s.vel.dot(s.basis.x) + s.spin.y * KartSim.A) / ahead); var turned := goes + signf(_asked) * push * 0.125 + clampf((goal - s.spin.y) * 0.05, -0.05, 0.05) * (1.0 if s.hang <= 0.0 else 0.0)
		var plain := atan(goal * 1.04 / maxf(v, 1.0)); steer = move_toward(steer, clampf(lerpf(plain, turned, clampf((v - 4.0) / 4.0, 0.0, 1.0)) / 0.40, -1.0, 1.0), delta * 7.5)
	gas = move_toward(gas, g, delta * (7.0 if digital or device == TOUCH else 30.0)); brake = move_toward(brake, b, delta * (6.0 if digital or device == TOUCH else 30.0))
	# Turn in, then tap the brake, and the back steps out. Gas and steering hold it, straightening up lets it grip again
	if help > 0:
		_turned = _turned + delta if absf(asked) > 0.55 else 0.0; if b < 0.1: _flick = false
		elif not _braked and _turned > 0.22: _flick = true
		_braked = b > 0.1; var start := _flick and b > 0.3 and absf(asked) > 0.55 and v > 7.5
		s.hang = move_toward(s.hang, 1.0 if start else (0.62 if s.hang > 0.25 and asked * s.hang_way > 0.35 and g > 0.4 and v > 6.0 else 0.0), delta * (3.4 if start else 1.9))
		if start: s.hang_way = signf(asked)
	else: s.hang = 0.0
	var out_b := brake
	if help == 0: out_b = minf(brake, 0.70 * (1.0 - 0.45 * absf(_asked))) if digital or device == TOUCH else brake * brake * 0.35 + brake * 0.65      # A key has no halfway, so it stops just short of locking the axle. A trigger does
	if help > 0:    # Eases off before the rear tyres lock or spin
		# A good foot: as hard as the rear tyres hold, less what the bend takes of their grip, and a little off the moment they start to lock. Steady, so that it never pumps
		var now := rear; var rise := now - _was_slip; _was_slip = now; _weight = lerpf(_weight, s.load[2] + s.load[3], 1.0 - exp(-delta * 7.0)); var bend := minf(absf(s.goal if not is_nan(s.goal) else 0.0) * v / maxf(s.bite, 4.0), 0.94)
		var most := clampf(_weight * 2.05 * KartSim.RADIUS_R / 260.0, 0.35, 1.0) * maxf(sqrt(1.0 - bend * bend), 0.40) * clampf(1.0 + (1.0 - now) * 0.16 - rise * 0.55, 0.45, 1.12); _ease = lerpf(_ease, most, 1.0 - exp(-delta * (34.0 if most < _ease else 14.0))); out_b = minf(out_b, _ease)
	if help == 2 and not s.held: var late := _too_fast(s); gas = minf(gas, 1.0 - late); out_b = maxf(out_b, minf(late * 0.75, _ease))      # Arcade brakes along with you
	# Keep the brake on once you stand still, and you push the kart back
	_still = _still + delta if b > 0.3 and g < 0.1 and (v < 0.5 or s.backing) and not s.held else 0.0; s.backing = _still > 0.45
	s.steer = steer; s.throttle = gas if out_b < 0.05 or help == 0 else 0.0; s.brake = out_b
	_drive = lerpf(_drive, lerpf(1.0, 0.45, clampf((_loose - 1.05) / 0.6, 0.0, 1.0)), 1.0 - exp(-delta * 9.0)); if help > 0: s.throttle *= _drive
	# With 48 hp, full gas in the middle of a corner only pushes it wide. The help feeds it in as you straighten up. The low gears pull hardest, so they get the least:
	# in every gear it leaves about as much pull as the kart without gears has, and the kart keeps gaining speed (test/turn.gd)
	if help > 0 and s.gears and v > 7.0 and not is_nan(s.goal): _feed = lerpf(_feed, lerpf(1.0, minf(6.5 / s.ratio(), 1.0), clampf((absf(s.goal) * v / maxf(s.bite, 4.0) - 0.50) / 0.40, 0.0, 1.0)), 1.0 - exp(-delta * 10.0)); s.throttle *= _feed

## 0 to 1: how much too fast you come up to a corner, if you brake as late as a good driver would.
func _too_fast(s: KartSim) -> float:
	var v := s.speed(); if v < 9.0 or s.ground[2] == Track.GRASS or s.forward().dot(s.track.heads[s.at]) < 0.6: return 0.0
	var worst := 0.0; var from := s.at * s.track.step
	for k in 10: var room := k * 6.0; worst = maxf(worst, sqrt(maxf(v * v - 2.0 * 7.0 * room, 0.0)) - s.track.at(s.track.speed, from + room) * 0.94)
	return clampf(worst / 2.5, 0.0, 1.0)

func _trigger(a: JoyAxis) -> float: return clampf((Input.get_joy_axis(pad, a) - 0.04) / 0.92, 0.0, 1.0)
static func _key(list: Array) -> bool: return list.any(func(k: Key) -> bool: return Input.is_physical_key_pressed(k))

func shake(weak: float, strong: float, secs: float) -> void:
	if not rumble: return
	if device == PAD and pad >= 0:
		if OS.has_feature("web"): JavaScriptBridge.eval("navigator.getGamepads()[%d]?.vibrationActuator?.playEffect?.('dual-rumble',{duration:%d,weakMagnitude:%.2f,strongMagnitude:%.2f})?.catch?.(()=>{})" % [pad, int(secs * 1000), clampf(weak, 0, 1), clampf(strong, 0, 1)])
		else: Input.start_joy_vibration(pad, clampf(weak, 0, 1), clampf(strong, 0, 1), secs)
	elif device == TOUCH and strong > 0.5: Input.vibrate_handheld(int(secs * 200))

## Tilt needs a permission on iPhones, which can only be asked for straight from a tap.
func ask_tilt() -> void:
	if not OS.has_feature("web") or _tilt_hear: return
	_tilt_hear = JavaScriptBridge.create_callback(func(a: Array) -> void: _tilt = lerpf(_tilt, float(a[0]) - _tilt_from, 0.5); _tilt_ready = true)
	JavaScriptBridge.get_interface("window").kartTilt = _tilt_hear
	JavaScriptBridge.eval("(()=>{const go=()=>addEventListener('deviceorientation',e=>{const a=(screen.orientation?.angle??window.orientation??0);window.kartTilt(a===90?e.beta:a===270||a===-90?-e.beta:e.gamma)});const D=window.DeviceOrientationEvent;D?.requestPermission?D.requestPermission().then(r=>r==='granted'&&go()).catch(()=>{}):go()})()")

func centre_tilt() -> void: _tilt_from += _tilt; _tilt = 0.0

func hint(what: String) -> String:
	var k: Dictionary = {camera = ["C", "Y", ""], rescue = ["R", "View", ""], tap = ["Space", "A", "Tap"], pause = ["Esc", "Menu", ""], gas = ["W or ↑", "RT", "GO"], brake = ["S or ↓", "LT", "STOP"], back = ["Shift", "RB" if not _gears else "Right stick", ""], up = ["E", "RB", ""], down = ["Q", "LB", ""]}
	return k[what][device]

# --- what a touchscreen shows

## A drilled metal pedal with rubber studs. It fills from the heel with how hard it is pressed.
func _pedal(r: Rect2, much: float, tone: Color, u: float, wide: bool) -> void:
	var tip := 0.06 if wide else 0.13; var dip := much * 1.2 * u; var a := r.position + Vector2(r.size.x * tip, dip); var b := Vector2(r.end.x - r.size.x * tip, r.position.y + dip); var c := r.end; var d := Vector2(r.position.x, r.end.y); var q := PackedVector2Array()
	for e: Array in [[a, b, d], [b, c, a], [c, d, b], [d, a, c]]:      # Rounded corners
		var p: Vector2 = e[0]; var n1 := ((e[2] as Vector2) - p).normalized() * 3.0 * u; var n2 := ((e[1] as Vector2) - p).normalized() * 3.0 * u
		for i in 6: var t := i / 5.0; q.append((p + n1).lerp(p, t).lerp(p.lerp(p + n2, t), t))
	_view.draw_colored_polygon(q, Color(0.03, 0.035, 0.04, 0.52))
	if much > 0.0: var top := r.end.y - (r.size.y - dip) * much; for part in Geometry2D.intersect_polygons(q, PackedVector2Array([Vector2(r.position.x - 9, top), Vector2(r.end.x + 9, top), Vector2(r.end.x + 9, r.end.y + 9), Vector2(r.position.x - 9, r.end.y + 9)])): _view.draw_colored_polygon(part, Color(tone, 0.78))
	q.append(q[0]); _view.draw_polyline(q, Color(1, 1, 1, 0.80), 0.42 * u, true)
	var cols := 3 if wide else 2; var rows := 2 if wide else 4
	for i in cols:
		for k in rows:
			var at := Vector2(r.get_center().x + (i - (cols - 1) * 0.5) * r.size.x * (0.27 if wide else 0.34), r.position.y + dip + r.size.y * (0.20 + 0.60 * k / maxf(rows - 1, 1))); _view.draw_circle(at, 1.55 * u, Color(0, 0, 0, 0.35), true, -1.0, true); _view.draw_circle(at, 1.2 * u, Color(1, 1, 1, 0.72), true, -1.0, true)

## Where everything is on this screen. Gives the size of one unit. A thumb is as big on a tablet as on a phone, so sizes go by points, not by the screen.
func _paint_shapes(z: Vector2) -> float:
	var p := Hud.pt; var u := clampf(minf(z.y, z.x * 0.62) / p / 100.0, 3.2, 4.6) * p; _shape = {}
	var l := Hud.safe.x + 3.0 * u; var r := z.x - Hud.safe.z - 3.0 * u; var low := z.y - Hud.safe.w - 3.0 * u; var gw := 18.0 * u; var gh := 30.0 * u; var bw := 21.0 * u; var bh := 25.0 * u; var right := not swap
	if auto_gas: _shape.brake = Rect2(r - 24 * u if right else l, low - 28 * u, 24 * u, 28 * u)
	else: _shape.gas = Rect2(r - gw if right else l, low - gh, gw, gh); _shape.brake = Rect2(r - gw - bw - 3 * u if right else l + gw + 3 * u, low - bh, bw, bh)
	if _gears:      # Above the pedals: up on the gas side, down on the brake side. The gas goes on by itself while the thumb is there
		var top := low - gh - 7.0 * u if not auto_gas else low - 35.0 * u; var gx: float = (_shape.gas as Rect2).position.x if not auto_gas else r - 21 * u if right else l + 3 * u; var side := -20.0 * u if right else 20.0 * u
		_shape.up = Rect2(gx + gw * 0.5 - 8.5 * u, top - 13 * u, 17 * u, 13 * u); _shape.down = Rect2(gx + gw * 0.5 - 8.5 * u + side, top - 13 * u, 17 * u, 13 * u)
	if touch_steer == BUTTONS: var x := l if right else r - 39 * u; _shape.left = Rect2(x, low - 23 * u, 18 * u, 23 * u); _shape.right = Rect2(x + 21 * u, low - 23 * u, 18 * u, 23 * u)
	# The three small ones: beside the map, or under it when the phone is upright. Devs Listened has its own button in the middle of the top, so nothing of ours goes there
	var m := Hud.map_size(); var names := ["rescue", "camera", "pause"]
	for i in 3: _shape[names[i]] = Rect2(z.x - Hud.safe.z - (14 + 38) * p, Hud.safe.y + (14 + m.y + 18 + i * 41) * p, 38 * p, 34 * p) if z.y > z.x else Rect2(z.x - Hud.safe.z - (14 + m.x + 18 + (3 - i) * 45 - 7) * p, Hud.safe.y + 11 * p, 38 * p, 34 * p)
	return u

## How far a thumb slides to turn the wheel all the way.
func _span() -> float: return clampf(minf(_view.size.x, _view.size.y) / Hud.pt * 0.20, 68.0, 92.0) * Hud.pt

func _paint() -> void:
	var z := _view.size; var u := _paint_shapes(z); var right := not swap
	var on := {}; var whole := u
	for f: Array in _touch.values(): on[f[0]] = f
	for k: String in _shape:
		var r: Rect2 = _shape[k]; u = whole
		if k in ["gas", "brake"]: _pedal(r, (gas if k == "gas" else brake / 0.9) if on.has(k) else 0.0, Color(0.20, 0.72, 0.28) if k == "gas" else Color(0.88, 0.14, 0.09), u, k == "brake"); continue
		var small := k in ["pause", "camera", "rescue"]; var sb := StyleBoxFlat.new(); sb.set_corner_radius_all(int((2.0 if small else 3.5) * u)); sb.bg_color = Color(0.03, 0.035, 0.04, 0.52); sb.border_color = Color(1, 1, 1, 0.0 if small else 0.7); sb.set_border_width_all(maxi(int(0.35 * u), 1))
		if on.has(k): sb.bg_color = Color(0.95, 0.72, 0.05, 0.75) if k != "brake" else Color(0.85, 0.10, 0.06, 0.75)
		_view.draw_style_box(sb, r); var c := r.get_center(); var w := Color(1, 1, 1, 0.92); if small: u = 3.7 * Hud.pt
		match k:
			"left", "right": var d := -1.0 if k == "left" else 1.0; _view.draw_colored_polygon(PackedVector2Array([c + Vector2(d * 5 * u, 0), c + Vector2(-d * 3 * u, -6 * u), c + Vector2(-d * 3 * u, 6 * u)]), w)
			"up", "down": var d := -1.0 if k == "up" else 1.0; _view.draw_polyline(PackedVector2Array([c + Vector2(-3.6 * u, -d * 1.6 * u), c + Vector2(0, d * 1.8 * u), c + Vector2(3.6 * u, -d * 1.6 * u)]), w, 1.1 * u, true)
			"pause": for d: float in [-1.4, 1.4]: _view.draw_rect(Rect2(c + Vector2(d * u - 0.6 * u, -2.2 * u), Vector2(1.2 * u, 4.4 * u)), w)
			"camera":     # An eye
				var lid := PackedVector2Array(); for i in 25: var t := i / 24.0 * TAU; lid.append(c + Vector2(cos(t) * 3.4, sin(t) * 1.9 * absf(sin(t))) * u)
				_view.draw_polyline(lid, w, 0.45 * u, true); _view.draw_circle(c, 1.05 * u, w, true, -1.0, true)
			"rescue":     # An arrow that goes round
				_view.draw_arc(c, 2.3 * u, -1.0, 3.9, 24, w, 0.6 * u, true); var e := c + Vector2.from_angle(-1.0) * 2.3 * u; _view.draw_colored_polygon(PackedVector2Array([e + Vector2(-2.0, -0.9) * u, e + Vector2(0.7, -1.5) * u, e + Vector2(0.3, 1.3) * u]), w)
	if touch_steer == SLIDE:      # Quiet until a thumb is on it
		u = whole; var f: Variant = on.get("wheel"); var full := _span(); var span := full if f else full * 0.62; var side := Hud.safe.x + 4 * u + full if right else z.x - Hud.safe.z - 4 * u - full; var at: Vector2 = f[1] if f else Vector2(side, z.y - Hud.safe.w - 17 * u); var ink := Color(1, 1, 1, 0.42 if f else 0.30)
		_view.draw_line(at - Vector2(span, 0), at + Vector2(span, 0), ink, 0.6 * u, true)
		for d: float in [-1.0, 1.0]: _view.draw_polyline(PackedVector2Array([at + Vector2(d * (span - 2.4 * u), -2.4 * u), at + Vector2(d * span, 0), at + Vector2(d * (span - 2.4 * u), 2.4 * u)]), ink, 0.7 * u, true)
		var x := clampf((f[2].x - f[1].x) if f else 0.0, -span, span); _view.draw_circle(at + Vector2(x, 0), (6.0 if f else 4.4) * u, Color(0.95, 0.72, 0.05, 0.85) if f else Color(1, 1, 1, 0.32), true, -1.0, true)
