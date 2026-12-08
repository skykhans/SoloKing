class_name GuanyuVisual
extends Node3D

const MODEL := preload("res://assets/art/guanyu.scn")
const LEG_PHASES: Array[float] = [0.0, 0.78, 2.75, 3.60]
const FROST := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float roughness : hint_range(0.0, 1.0);
uniform float metallic : hint_range(0.0, 1.0);

void fragment() {
	vec3 pigment = texture(atlas, UV).rgb;
	float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = tint.rgb * (0.32 + value * 1.30);
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
"""

static var _palette_materials: Dictionary[String, Material] = {}
static var _frost_shader: Shader

var _model: Node3D
var _rider: Node3D
var _neck: Node3D
var _tail: Node3D
var _cape: Node3D
var _beard: Node3D
var _weapon: Node3D
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _stride_phase := 0.0
var _gait := 0.0
var _rider_height := 0.0


func setup(is_red: bool) -> void:
	name = "GuanyuVisual"
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	_rider = _model.find_child("Rider", true, false) as Node3D
	_neck = _model.find_child("NeckPivot", true, false) as Node3D
	_tail = _model.find_child("TailPivot", true, false) as Node3D
	_cape = _rider.find_child("CapePivot", true, false) as Node3D
	_beard = _rider.find_child("BeardPivot", true, false) as Node3D
	_weapon = _rider.get_node("WeaponPivot") as Node3D
	_rider_height = _rider.position.y
	for index in 4:
		var hip := _model.find_child("Leg%d" % index, true, false) as Node3D
		_hips.append(hip)
		_knees.append(hip.get_node("Knee%d" % index) as Node3D)
	# 细小飘动件关闭实时阴影投射，大幅减少高面数角色阴影通道绘制次数
	for aux_piv in [_tail, _cape, _beard, _weapon]:
		if aux_piv != null:
			for sub in aux_piv.find_children("*", "MeshInstance3D", true, false):
				(sub as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_red:
		_apply_palette(false, Color.WHITE, Color.WHITE)


func apply_epic_palette(primary: Color, accent: Color) -> void:
	_apply_palette(true, primary, accent)


func pose_for_preview() -> void:
	_weapon.rotation_degrees.x = 45.0


func _apply_palette(epic: bool, primary: Color, accent: Color) -> void:
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for index in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			var material_name := original.resource_name
			if material_name != "Brocade" and (not epic or material_name not in ["Blade", "Lamellar", "Jade", "Steel edge"]):
				continue
			var key := "%s/%s" % ["epic" if epic else "red", material_name]
			var replacement: Material = _palette_materials.get(key)
			if replacement == null:
				if epic and original.albedo_texture != null:
					if _frost_shader == null:
						_frost_shader = Shader.new()
						_frost_shader.code = FROST
					var frost := ShaderMaterial.new()
					frost.shader = _frost_shader
					frost.set_shader_parameter("atlas", original.albedo_texture)
					frost.set_shader_parameter("tint", primary if material_name == "Brocade" else accent)
					frost.set_shader_parameter("roughness", original.roughness)
					frost.set_shader_parameter("metallic", original.metallic)
					replacement = frost
				else:
					var recolor := original.duplicate() as StandardMaterial3D
					if epic:
						recolor.albedo_color = accent
					else:
						recolor.uv1_offset = Vector3(0.5, 0.5, 0.0)
					replacement = recolor
				_palette_materials[key] = replacement
			mesh.set_surface_override_material(index, replacement)


func pose(dt: float, speed: float, attack_remaining: float, idle_time: float) -> void:
	_gait = move_toward(_gait, clampf(speed, 0.0, 1.45), dt * 5.5)
	_stride_phase = fposmod(_stride_phase + dt * (6.0 + 7.0 * _gait), TAU)
	var rise := sin(_stride_phase) * _gait
	var breath := sin(idle_time * 2.2) * 0.017
	var swing := sin(clampf(1.0 - attack_remaining / 0.24, 0.0, 1.0) * PI)
	position.y = maxf(0.0, (0.038 + rise * 0.038) * _gait + breath)
	rotation.x = rise * 0.031
	_rider.position.y = _rider_height + rise * 0.024
	_rider.rotation.x = -_gait * 0.105 - swing * 0.12 - rise * 0.031
	_rider.rotation.y = -swing * 0.20
	_neck.rotation.x = 0.032 * cos(_stride_phase - 0.6) * _gait + breath
	_tail.rotation.y = sin(_stride_phase * 0.75) * _gait * 0.12 + sin(idle_time * 1.9) * 0.11
	_cape.rotation.x = -_gait * 0.18 + rise * 0.051
	_cape.rotation.y = sin(idle_time * 4.6) * (0.021 + _gait * 0.037)
	_beard.rotation.x = -_gait * 0.067 + breath * 1.8
	_weapon.rotation.x = -swing * 0.33 - _gait * 0.06
	_weapon.rotation.y = swing * 1.23 - _gait * 0.16
	for index in 4:
		# Paired fore and hind legs are staggered through the reach and recovery.
		var phase := _stride_phase + LEG_PHASES[index]
		_hips[index].rotation.x = sin(phase) * _gait * (0.59 if index < 2 else 0.50)
		_knees[index].rotation.x = maxf(0.0, cos(phase - 0.42)) * _gait * (0.71 if index < 2 else -0.59)
