extends SceneTree
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var out := []
	for mode in ["sky", "sun", "grey"]:
		var n := Node3D.new(); root.add_child(n); var env := Environment.new(); var sky := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.set_shader_parameter("photo", load("res://art/sky.png")); m.set_shader_parameter("gain", 0.62); var gl := RenderingServer.get_current_rendering_method() != "forward_plus"; m.set_shader_parameter("web", 1.0 if gl else 0.0); env.background_energy_multiplier = 2.0 if gl else 1.0; sky.sky_material = m; sky.radiance_size = Sky.RADIANCE_SIZE_128
		if mode == "grey": var pm := PanoramaSkyMaterial.new(); var im := Image.create(8, 4, false, Image.FORMAT_RGBF); im.fill(Color(0.5, 0.5, 0.5)); pm.panorama = ImageTexture.create_from_image(im); sky.sky_material = pm
		env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if mode != "sun" else Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		var w := WorldEnvironment.new(); w.environment = env; n.add_child(w)
		var b := MeshInstance3D.new(); var sp := SphereMesh.new(); b.mesh = sp; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.5, 0.5, 0.5).linear_to_srgb(); mt.roughness = 1.0; mt.metallic_specular = 0.0; b.material_override = mt; n.add_child(b)
		if mode == "sun": var l := DirectionalLight3D.new(); n.add_child(l); l.rotation.x = -PI / 2; l.light_energy = 1.0
		var c := Camera3D.new(); n.add_child(c); c.position = Vector3(0, 0, 2.2); c.fov = 45
		for k in 12: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); var o := []
		for y in [205, 360, 515]: o.append(im.get_pixel(640, y).srgb_to_linear())
		print(mode, " top/mid/bottom ", o); n.queue_free(); await process_frame
	quit()
