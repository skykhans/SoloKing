class_name SkillIndicator
extends Node3D

var _range_ring: MeshInstance3D
var _arrow_body: MeshInstance3D
var _arrow_head: MeshInstance3D
var _circle_area: MeshInstance3D
var _cone_left: MeshInstance3D
var _cone_right: MeshInstance3D

var _range_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D


func _ready() -> void:
	visible = false
	_range_mat = _make_mat(Color(0.35, 0.82, 1.0, 0.45), 1.0)
	_fill_mat = _make_mat(Color(0.35, 0.85, 1.0, 0.36), 1.4)

	_range_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.96
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	_range_ring.mesh = t
	_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_range_ring.material_override = _range_mat
	_range_ring.position.y = 0.08
	add_child(_range_ring)

	_arrow_body = MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(1.0, 0.04, 1.0)
	_arrow_body.mesh = ab
	_arrow_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow_body.material_override = _fill_mat
	add_child(_arrow_body)

	_arrow_head = MeshInstance3D.new()
	var ah := BoxMesh.new()
	ah.size = Vector3(1.5, 0.05, 0.8)
	_arrow_head.mesh = ah
	_arrow_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow_head.material_override = _fill_mat
	add_child(_arrow_head)

	_circle_area = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.06
	cm.radial_segments = 28
	_circle_area.mesh = cm
	_circle_area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_circle_area.material_override = _fill_mat
	add_child(_circle_area)

	_cone_left = MeshInstance3D.new()
	var c1 := BoxMesh.new()
	c1.size = Vector3(0.25, 0.05, 1.0)
	_cone_left.mesh = c1
	_cone_left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone_left.material_override = _fill_mat
	add_child(_cone_left)

	_cone_right = MeshInstance3D.new()
	_cone_right.mesh = c1
	_cone_right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone_right.material_override = _fill_mat
	add_child(_cone_right)


func _make_mat(col: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = Color(col.r, col.g, col.b)
	m.emission_energy_multiplier = emission
	return m


func show_indicator(origin: Vector3, target_world: Vector3, indicator_type: String, skill_range: float, radius: float, col: Color) -> void:
	visible = true
	global_position = Vector3(origin.x, 0.0, origin.z)
	_range_mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	_range_mat.emission = col
	_fill_mat.albedo_color = Color(col.r, col.g, col.b, 0.34)
	_fill_mat.emission = col

	_range_ring.visible = skill_range > 0.5
	_range_ring.scale = Vector3(skill_range, 1.0, skill_range)

	var flat_diff := Vector3(target_world.x - origin.x, 0.0, target_world.z - origin.z)
	var dist := flat_diff.length()
	var dir := flat_diff.normalized() if dist > 0.05 else Vector3(0.0, 0.0, -1.0)
	var yaw := atan2(-dir.x, -dir.z)

	_arrow_body.visible = false
	_arrow_head.visible = false
	_circle_area.visible = false
	_cone_left.visible = false
	_cone_right.visible = false

	match indicator_type:
		"arrow":
			_arrow_body.visible = true
			_arrow_head.visible = true
			var w := maxf(1.2, radius * 1.4)
			_arrow_body.scale = Vector3(w, 1.0, skill_range)
			_arrow_body.position = dir * (skill_range * 0.5) + Vector3(0.0, 0.09, 0.0)
			_arrow_body.rotation.y = yaw
			_arrow_head.scale = Vector3(w * 0.9, 1.0, 1.0)
			_arrow_head.position = dir * skill_range + Vector3(0.0, 0.10, 0.0)
			_arrow_head.rotation.y = yaw
		"circle":
			_circle_area.visible = true
			var clamped_dist := minf(dist, skill_range)
			var center := dir * clamped_dist if skill_range > radius + 0.5 else Vector3.ZERO
			_circle_area.position = center + Vector3(0.0, 0.09, 0.0)
			_circle_area.scale = Vector3(radius, 1.0, radius)
		"cone":
			_cone_left.visible = true
			_cone_right.visible = true
			_arrow_body.visible = true
			_arrow_body.scale = Vector3(0.35, 1.0, skill_range)
			_arrow_body.position = dir * (skill_range * 0.5) + Vector3(0.0, 0.09, 0.0)
			_arrow_body.rotation.y = yaw
			var dl := dir.rotated(Vector3.UP, 0.25)
			var dr := dir.rotated(Vector3.UP, -0.25)
			_cone_left.scale = Vector3(1.0, 1.0, skill_range)
			_cone_left.position = dl * (skill_range * 0.5) + Vector3(0.0, 0.09, 0.0)
			_cone_left.rotation.y = atan2(-dl.x, -dl.z)
			_cone_right.scale = Vector3(1.0, 1.0, skill_range)
			_cone_right.position = dr * (skill_range * 0.5) + Vector3(0.0, 0.09, 0.0)
			_cone_right.rotation.y = atan2(-dr.x, -dr.z)
		"lock":
			_circle_area.visible = true
			var clamped := minf(dist, skill_range)
			_circle_area.position = dir * clamped + Vector3(0.0, 0.09, 0.0)
			_circle_area.scale = Vector3(radius, 1.0, radius)
		_:
			_circle_area.visible = true
			_circle_area.position = Vector3(0.0, 0.09, 0.0)
			_circle_area.scale = Vector3(maxf(2.2, radius), 1.0, maxf(2.2, radius))


func hide_indicator() -> void:
	visible = false
