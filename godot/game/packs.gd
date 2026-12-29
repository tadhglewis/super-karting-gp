class_name Packs
extends Node
## Fetches a track that isn't in the game's own download. Each comes as one file next to the page, made by tools/build.mjs, and stays until the page is closed (after that the browser remembers it).

signal done(id: String, ok: bool)
var _busy := {}      ## id: the request
var _last := ""

## How far the download of a track is, 0 to 1
func progress(id: String) -> float:
	if Track.loaded(id): return 1.0
	var r: HTTPRequest = _busy.get(id); return 0.0 if r == null else clampf(float(r.get_downloaded_bytes()) / maxf(float(Track.packs()[id].size), 1.0), 0.0, 0.99)

## Starts the download, if there's something to download. Nobody has to wait for it.
func want(id: String) -> void:
	if Track.loaded(id) or _busy.has(id) or not Track.packs().has(id): return
	var it: Dictionary = Track.packs()[id]; var r := HTTPRequest.new(); r.download_chunk_size = 262144; r.timeout = 120.0; add_child(r); _busy[id] = r
	r.request_completed.connect(func(result: int, code: int, _head: PackedStringArray, body: PackedByteArray) -> void:
		_busy.erase(id); r.queue_free(); done.emit(id, result == HTTPRequest.RESULT_SUCCESS and code == 200 and _open(id, it, body)))
	if r.request(address(it.file)) != OK: _busy.erase(id); r.queue_free(); done.emit.call_deferred(id, false)

## The same once the player has stopped going through the tracks
func soon(id: String) -> void:
	_last = id; await get_tree().create_timer(0.8).timeout
	if _last == id: want(id)

## Waits until the track is on this device. `tick` hears how far it is. False when it can't be had.
func fetch(id: String, tick := Callable()) -> bool:
	if Track.loaded(id): return true
	if not Track.packs().has(id): return false
	want(id); var said := {}
	var hear := func(which: String, ok: bool) -> void: if which == id: said.ok = ok
	done.connect(hear)
	while not said.has("ok"):
		if tick.is_valid(): tick.call(progress(id))
		await get_tree().process_frame
	done.disconnect(hear); return said.ok and Track.loaded(id)

func address(file: String) -> String:
	if OS.has_feature("web"): return str(JavaScriptBridge.eval("new URL(%s,document.baseURI).href" % JSON.stringify(file)))
	return OS.get_environment("PACKS_AT") + file

## Only the very file this build was made with
func _open(id: String, it: Dictionary, body: PackedByteArray) -> bool:
	if body.size() != int(it.size): return false
	var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(body)
	if h.finish().hex_encode() != it.sha: return false
	var to := OS.get_cache_dir().path_join(it.file) if not OS.has_feature("web") else "/tmp/" + str(it.file)
	var f := FileAccess.open(to, FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(body); f.close(); return ProjectSettings.load_resource_pack(to, false) and Track.loaded(id)
