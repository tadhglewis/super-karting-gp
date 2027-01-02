class_name FakeRoom
extends RefCounted
## A room server and its players' connections inside one program, with the delay of real internet. It behaves like apps/rooms of Devs Listened, so net.gd can't tell the difference.
## Everything runs on one clock, `time` in seconds, so a test can compare what each player sees with what was true at that moment.

const FLUSH := 0.05        ## The SDK sends what changed this often
const HOST_AFTER := 4.0    ## Seconds until someone else becomes the host
const SEAT := 120.0
var time := 1000.0
var links: Array[FakeLink] = []
var members := {}          ## id to {me, away, since, link}
var state := {}
var host := ""
var about: Variant = null
var most := 20
var _post: Array = []      ## [when, seq, what to run]
var _n := 0
var bytes := 0             ## Sent by the server

func later(when: float, run: Callable) -> void: _n += 1; _post.append([when, _n, run])

func step(delta: float) -> void:
	time += delta
	var due := _post.filter(func(p: Array) -> bool: return p[0] <= time); _post = _post.filter(func(p: Array) -> bool: return p[0] > time)
	due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for p: Array in due: p[2].call()
	for l in links: l.flush()
	if host and members.has(host) and members[host].away and time - members[host].since > HOST_AFTER: _next_host()
	for id: String in members.keys(): if members[id].away and time - members[id].since > SEAT: gone(id, "gone")

func _next_host() -> void:
	for id: String in members:
		if not members[id].away: host = id; tell({t = "host", id = id}); return

func tell(m: Dictionary, but := "") -> void:
	for id: String in members: if id != but and not members[id].away: members[id].link.down(m)

func take(id: String, m: Dictionary) -> void:
	if not members.has(id) or members[id].away: return
	match m.t:
		"me":
			var values: Dictionary = m.d
			members[id].me.merge(values, true); for k: String in values: if values[k] == null: members[id].me.erase(k)
			tell({t = "me", id = id, d = values}, id)
		"state": if id == host: state[m.k] = m.v; tell({t = "state", k = m.k, v = m.v}, id)
		"say":
			var to: Array = members.keys().filter(func(k: String) -> bool: return k != id) if m.to == null else [m.to].map(func(x: String) -> String: return host if x == "host" else x)
			for k: String in to: if members.has(k) and not members[k].away: members[k].link.down({t = "say", n = m.n, d = m.d, id = id})
		"kick": if id == host: var l: FakeLink = members[m.id].link; gone(m.id, "removed"); l.down({t = "over", why = "removed"})
		"host": if id == host and members.has(m.id) and not members[m.id].away: host = m.id; tell({t = "host", id = host})
		"public": if id == host: about = m.d
		"bye": gone(id, "left")

func join(l: FakeLink, name: String, look: Dictionary) -> void:
	var back := members.has(l.id)
	if not back and members.size() >= most: l.down({t = "refused", why = "full"}); return
	if back: members[l.id].away = false; members[l.id].link = l
	else: members[l.id] = {me = {}, name = name, away = false, since = 0.0, link = l}
	if host == "" or not members.has(host): host = l.id
	var people := []; for id: String in members: people.append(shown(id))
	l.down({t = "hello", people = people, host = host, state = state.duplicate(true), now = time * 1000.0})
	tell({t = "back", id = l.id} if back else {t = "join", who = shown(l.id)}, l.id)

func shown(id: String) -> Dictionary: var m: Dictionary = members[id]; return {id = id, name = m.name, away = m.away, me = m.me.duplicate(true)}

func away(id: String) -> void:
	if not members.has(id): return
	members[id].away = true; members[id].since = time; tell({t = "away", id = id})

func gone(id: String, why: String) -> void:
	if not members.erase(id): return
	tell({t = "left", id = id, why = why})
	if host == id: host = ""; _next_host()
