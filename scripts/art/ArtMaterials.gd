class_name ArtMaterials
extends RefCounted

const GROUND_SHADER := """
uniform sampler2D terrain_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 shade : source_color = vec3(0.15, 0.24, 0.19);
uniform vec3 moss : source_color = vec3(0.32, 0.40, 0.27);
uniform vec3 earth : source_color = vec3(0.42, 0.37, 0.27);

vec3 ground_color(vec2 p) {
	float patches = texture(terrain_noise, p / 31.0).r;
	float brush = texture(terrain_noise, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 13.0 + 0.33).r;
	float grain = texture(terrain_noise, p / 3.4 + 0.67).r;
	vec3 color = mix(shade, moss, smoothstep(0.25, 0.75, mix(patches, brush, 0.32)));
	color = mix(color, earth, smoothstep(0.49, 0.76, brush * 0.65 + (1.0 - patches) * 0.35) * 0.72);
	return color * (0.85 + grain * 0.29);
}
"""

static var _cache: Dictionary = {}


static func get_grass_mat() -> ShaderMaterial:
	if _cache.has("grass"):
		return _cache["grass"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
""" + GROUND_SHADER + """
varying vec2 ground;
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	ALBEDO = ground_color(ground);
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("terrain_noise", _get_terrain_noise())
	_cache["grass"] = m
	return m


static func get_road_mat() -> ShaderMaterial:
	if _cache.has("road"):
		return _cache["road"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
""" + GROUND_SHADER + """
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 lane;
varying vec2 ground;

void vertex() {
	lane = VERTEX.xz;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 stone = texture(paving, lane / vec2(8.4, 9.6)).rgb;
	float edge = abs(UV.x * 2.0 - 1.0);
	float wear = texture(terrain_noise, ground / 9.0).r;
	float worn_edge = smoothstep(0.80 + wear * 0.11, 1.0, edge);
	ALBEDO = mix(stone * (0.89 + wear * 0.16), ground_color(ground), worn_edge);
	ROUGHNESS = 0.92;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("terrain_noise", _get_terrain_noise())
	m.set_shader_parameter("paving", _make_stone_tile_texture(256, Color("666d65"), Color("474e45"), Color("8c9080")))
	_cache["road"] = m
	return m


static func get_road_square_mat() -> StandardMaterial3D:
	if _cache.has("road_sq"):
		return _cache["road_sq"]
	var tex := _make_stone_tile_texture(256, Color("6c7067"), Color("474e46"), Color("989788"))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / 7.0
	m.roughness = 0.85
	_cache["road_sq"] = m
	return m


static func get_rock_mat() -> ShaderMaterial:
	if _cache.has("rock"):
		return _cache["rock"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D terrain_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 slate : source_color = vec3(0.30, 0.36, 0.37);
uniform vec3 lichen : source_color = vec3(0.38, 0.45, 0.27);
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 p = rock * vec3(0.20, 0.15, 0.20);
	vec3 weights = pow(abs(face), vec3(4.0));
	weights /= dot(weights, vec3(1.0));
	float grain = dot(weights, vec3(texture(terrain_noise, p.zy).r,
		texture(terrain_noise, p.xz).r, texture(terrain_noise, p.xy).r));
	float layer = rock.y * 0.82 + rock.x * 0.17 - rock.z * 0.22 + grain * 0.94;
	float seam = 1.0 - smoothstep(0.02, 0.15, abs(fract(layer) - 0.5));
	vec3 color = mix(slate, COLOR.rgb, 0.36) * (0.74 + grain * 0.51 - seam * 0.14);
	float moss_mask = smoothstep(0.38, 0.88, face.y) * smoothstep(0.33, 0.71, grain);
	ALBEDO = mix(color, lichen, moss_mask * 0.78);
	ROUGHNESS = 0.94;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("terrain_noise", _get_terrain_noise())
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
render_mode cull_back, specular_disabled;

uniform vec3 deep_color : source_color = vec3(0.10, 0.27, 0.28);
uniform vec3 shallow_color : source_color = vec3(0.28, 0.45, 0.41);
uniform vec3 bank_color : source_color = vec3(0.34, 0.36, 0.27);
uniform vec3 foam_color : source_color = vec3(0.68, 0.79, 0.72);
varying vec2 stream;

void vertex() {
	stream = VERTEX.xz;
}

void fragment() {
	float along = stream.y - TIME * 0.70;
	float cross = stream.x;
	float edge = abs(UV.x - 0.5) * 2.0;
	float flow = sin(cross * 4.3 + sin(along * 0.52 + cross) * 1.5 + along * 1.8);
	float breaks = sin(along * 2.1 - cross * 2.6) + sin(along * 0.86 + cross * 4.2);
	float ripples = smoothstep(0.81, 1.0, flow) * smoothstep(-0.38, 1.62, breaks);
	float shoreline = 0.84 + sin(stream.y * 1.65) * 0.018 + sin(stream.y * 0.56 + cross) * 0.025;
	float foam = (1.0 - smoothstep(0.008, 0.045, abs(edge - shoreline))) * (0.52 + 0.32 * sin(along * 1.9 + cross));
	vec3 water = mix(deep_color, shallow_color, smoothstep(0.12, 0.84, edge) * 0.93 + flow * 0.055);
	vec3 surface = mix(water, foam_color, ripples * 0.22 + foam * 0.52);
	float bank = smoothstep(shoreline + 0.01, shoreline + 0.10, edge);
	float bank_grain = 0.93 + 0.07 * sin(stream.y * 8.0 + cross * 17.0);
	ALBEDO = mix(surface, bank_color * bank_grain, bank);
	ROUGHNESS = mix(0.43, 0.93, bank);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_cache["river_shader"] = mat
	return mat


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
			var tile_tint := base.lerp(highlight, rng.randf_range(-0.24, 0.23))
			var fissure := rng.randf_range(0.25, 0.78) * cw
			var fissure_end := rng.randf_range(0.15, 0.85) * ch
			var moss := rng.randf_range(0.0, 0.35)
			for dy in ch:
				var rough_side := 1.3 * sin(dy * 0.12 + c * 2.0) + 0.65 * sin(dy * 0.37 + r)
				for dx in cw:
					var px := (x0 + dx) % sz
					var py := (y0 + dy) % sz
					var rough_end := sin(dx * 0.15 + r * 2.6) + 0.55 * sin(dx * 0.39 + c)
					var side := minf(dx - rough_side, cw - 1.0 - dx + rough_side)
					var end := minf(dy - rough_end, ch - 1.0 - dy + rough_end)
					var edge := minf(side, end)
					var corner := maxf(0.0, 4.0 - side) * maxf(0.0, 4.0 - end) * 0.17
					edge -= corner
					var speck := rng.randf_range(-0.042, 0.042)
					var vein := absf(dx - fissure - sin(dy * 0.14 + c) * 4.5 - dy * 0.17)
					var crack := (1.0 - smoothstep(0.2, 1.8, vein)) * (1.0 - smoothstep(fissure_end, fissure_end + 8.0, dy))
					var tone := tile_tint.lerp(Color("59654c"), moss * (1.0 - smoothstep(0.5, 8.0, edge)))
					tone = tone.lightened(0.15 * (1.0 - smoothstep(1.4, 5.0, edge)))
					tone = tone.darkened(crack * 0.21)
					tone = seam.lerp(tone, smoothstep(0.25, 2.2, edge))
					img.set_pixel(px, py, tone + Color(speck, speck, speck, 0.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _get_terrain_noise() -> ImageTexture:
	if _cache.has("terrain_noise"):
		return _cache["terrain_noise"]
	var noise := FastNoiseLite.new()
	noise.seed = 101
	noise.frequency = 0.033
	var img := noise.get_seamless_image(256, 256)
	img.generate_mipmaps()
	var texture := ImageTexture.create_from_image(img)
	_cache["terrain_noise"] = texture
	return texture


static func _make_scale_texture(sz: int, base: Color) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var seam := base.darkened(0.32)
	var edge := base.lightened(0.14)
	var plate := base.darkened(0.07)
	var width := 32
	var height := 16
	for y in sz:
		for x in sz:
			var row := y >> 4
			var column := (x + (row % 2) * (width >> 1)) % width
			var local_x := float(column) / float(width - 1) * 2.0 - 1.0
			var local_y := float(y % height) / float(height - 1)
			var bevel := absf(local_x) * 0.12 + absf(local_y - 0.45) * 0.17
			var rim := maxf(absf(local_x) - 0.91, local_y + local_x * local_x * 0.22 - 0.96)
			var color := plate.lerp(edge, bevel)
			if rim > 0.0:
				color = edge if rim < 0.055 else seam
			elif absf(local_x) < 0.07 and absf(local_y - 0.20) < 0.071:
				color = edge
			img.set_pixel(x, y, color)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
