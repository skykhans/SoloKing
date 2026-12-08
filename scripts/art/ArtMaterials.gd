class_name ArtMaterials
extends RefCounted

static var _cache: Dictionary = {}


static func get_grass_mat() -> StandardMaterial3D:
	if _cache.has("grass"):
		return _cache["grass"]
	var tex := _make_grass_texture(256)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(22.0, 22.0, 1.0)
	m.roughness = 0.90
	m.metallic = 0.0
	_cache["grass"] = m
	return m


static func get_road_mat() -> StandardMaterial3D:
	if _cache.has("road"):
		return _cache["road"]
	var tex := _make_stone_tile_texture(256, Color(0.36, 0.33, 0.28), Color(0.24, 0.21, 0.18), Color(0.45, 0.41, 0.34))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(3.0, 26.0, 1.0)
	m.roughness = 0.80
	m.metallic = 0.05
	_cache["road"] = m
	return m


static func get_road_square_mat() -> StandardMaterial3D:
	if _cache.has("road_sq"):
		return _cache["road_sq"]
	var tex := _make_stone_tile_texture(256, Color(0.42, 0.38, 0.32), Color(0.26, 0.23, 0.19), Color(0.54, 0.48, 0.38))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(4.0, 4.0, 1.0)
	m.roughness = 0.76
	m.metallic = 0.08
	_cache["road_sq"] = m
	return m


static func get_rock_mat() -> StandardMaterial3D:
	if _cache.has("rock"):
		return _cache["rock"]
	var tex := _make_noise_texture(128, Color(0.26, 0.25, 0.24), Color(0.17, 0.16, 0.16), 101)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(2.0, 2.0, 1.0)
	m.roughness = 0.90
	m.metallic = 0.05
	_cache["rock"] = m
	return m


static func get_armor_scale_mat(base_col: Color, metallic: float = 0.72, roughness: float = 0.32, emission: float = 0.0) -> StandardMaterial3D:
	var key := "armor_%s_%.2f_%.2f" % [base_col.to_html(false), metallic, emission]
	if _cache.has(key):
		return _cache[key]
	var tex := _make_scale_texture(128, base_col)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(3.0, 3.0, 1.0)
	m.metallic = metallic
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = base_col
		m.emission_energy_multiplier = emission
	_cache[key] = m
	return m


static func get_river_shader_mat() -> ShaderMaterial:
	if _cache.has("river_shader"):
		return _cache["river_shader"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_color : source_color = vec4(0.08, 0.32, 0.52, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.22, 0.66, 0.80, 0.92);
uniform vec4 foam_color : source_color = vec4(0.75, 0.94, 1.0, 0.95);

void fragment() {
	vec2 uv1 = UV * vec2(3.0, 22.0) + vec2(0.0, TIME * 0.25);
	vec2 uv2 = UV * vec2(5.0, 34.0) + vec2(TIME * 0.08, -TIME * 0.18);
	float w1 = sin(uv1.x * 6.283 + sin(uv1.y * 3.14)) * 0.5 + 0.5;
	float w2 = cos(uv2.y * 6.283 + cos(uv2.x * 4.2)) * 0.5 + 0.5;
	float ripple = w1 * 0.55 + w2 * 0.45;
	float edge = smoothstep(0.36, 0.50, abs(UV.x - 0.5));
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, ripple * 0.7 + edge * 0.3);
	float foam = smoothstep(0.84, 0.96, ripple) * 0.45 + edge * 0.55;
	col = mix(col, foam_color.rgb, clamp(foam, 0.0, 0.75));
	ALBEDO = col;
	ROUGHNESS = 0.16;
	METALLIC = 0.25;
	EMISSION = col * 0.18;
	ALPHA = 0.90;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_cache["river_shader"] = mat
	return mat


static func _make_grass_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var c_base := Color(0.13, 0.25, 0.15)
	var c_light := Color(0.18, 0.33, 0.18)
	var c_dark := Color(0.09, 0.19, 0.12)
	img.fill(c_base)
	for _i in 2600:
		var x := rng.randi_range(0, sz - 1)
		var y := rng.randi_range(0, sz - 1)
		var col := c_light if rng.randf() > 0.48 else c_dark
		col = col.lerp(c_base, rng.randf_range(0.15, 0.55))
		for dy in 3:
			var yy := (y + dy) % sz
			img.set_pixel(x, yy, col)
			img.set_pixel((x + 1) % sz, yy, col.darkened(0.08))
	return ImageTexture.create_from_image(img)


static func _make_stone_tile_texture(sz: int, base: Color, seam: Color, highlight: Color) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	img.fill(base)
	var cols := 4
	var rows := 4
	var cw := sz / cols
	var ch := sz / rows
	for r in rows:
		var offset_x := (cw / 2) if (r % 2 == 1) else 0
		for c in cols:
			var x0 := (c * cw + offset_x) % sz
			var y0 := r * ch
			var tile_tint := base.lerp(highlight, rng.randf_range(-0.12, 0.18))
			for dy in ch:
				for dx in cw:
					var px := (x0 + dx) % sz
					var py := (y0 + dy) % sz
					if dx < 2 or dy < 2:
						img.set_pixel(px, py, seam)
					elif dx == 2 or dy == 2:
						img.set_pixel(px, py, highlight.lerp(tile_tint, 0.5))
					else:
						var speck := rng.randf_range(-0.04, 0.04)
						img.set_pixel(px, py, Color(
							clampf(tile_tint.r + speck, 0.0, 1.0),
							clampf(tile_tint.g + speck, 0.0, 1.0),
							clampf(tile_tint.b + speck, 0.0, 1.0), 1.0
						))
	return ImageTexture.create_from_image(img)


static func _make_noise_texture(sz: int, c1: Color, c2: Color, seed_val: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in sz:
		for x in sz:
			var n := 0.5 + 0.3 * sin(float(x) * 0.14) * cos(float(y) * 0.12) + rng.randf_range(-0.18, 0.18)
			img.set_pixel(x, y, c1.lerp(c2, clampf(n, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


static func _make_scale_texture(sz: int, base: Color) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var dark := base.darkened(0.35)
	var light := base.lightened(0.25)
	img.fill(base)
	var step := 16
	for y in sz:
		for x in sz:
			var row := y / step
			var sx := (x + (step / 2 if row % 2 == 1 else 0)) % step
			var sy := y % step
			var dx := float(sx - step / 2) / float(step / 2)
			var dy := float(sy - step / 2) / float(step / 2)
			var d := dx * dx + dy * dy
			if d > 0.85:
				img.set_pixel(x, y, dark)
			elif d < 0.28:
				img.set_pixel(x, y, light)
			else:
				img.set_pixel(x, y, base)
	return ImageTexture.create_from_image(img)
