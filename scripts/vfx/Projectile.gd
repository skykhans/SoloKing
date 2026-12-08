class_name Projectile
extends Node3D

static var _orb_mesh: SphereMesh = null
static var _bolt_mesh: BoxMesh = null
static var _spear_mesh: CylinderMesh = null
static var _spear_ring_mesh: TorusMesh = null
static var _disc_mesh: CylinderMesh = null
static var _mat_cache: Dictionary = {}


static func _get_proj_mat(col: Color, roughness: float, metallic: float, emission: float, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f|%.2f" % [col.to_html(true), roughness, metallic, emission, alpha]
	var cached: Variant = _mat_cache.get(key)
	if cached is StandardMaterial3D:
		return cached as StandardMaterial3D
	var mat := HeroMeshFactory.make_mat(col, roughness, metallic, emission, alpha)
	_mat_cache[key] = mat
	return mat

var arena: Node3D = null
var owner_unit: UnitBase = null
var team: int = GameState.TEAM_BLUE

var kind: String = "targeted" # "targeted", "linear", "machao_spear", "delayed_aoe", "machao_recall"
var target_unit: UnitBase = null
var dir: Vector3 = Vector3(0, 0, -1)
var speed: float = 18.0
var max_dist: float = 12.0
var traveled: float = 0.0
var hit_radius: float = 0.9
var damage: float = 100.0
var dmg_type: String = "physical"
var is_crit: bool = false
var tag: String = ""
var pierce: bool = false
var slow_pct: float = 0.0
var slow_dur: float = 0.0
var stun_dur: float = 0.0
var burn_dps: float = 0.0
var burn_dur: float = 0.0
var interceptable_hero: bool = false
var plant_spear_on_end: bool = false
var delay_timer: float = 0.0
var lifetime: float = 12.0
var splash_radius: float = 0.0
var splash_ratio: float = 0.75
var splash_color: Color = Color(1.0, 0.56, 0.18)

var hit_units: Dictionary = {}
var shared_hit_counts: Dictionary = {}
var multi_hit_falloff: float = 1.0
var _visual: MeshInstance3D = null
var _callback_hit: Callable = Callable()


func setup_targeted(p_arena: Node3D, p_owner: UnitBase, p_target: UnitBase, p_dmg: float, p_type: String, p_speed: float, col: Color, p_size: float = 0.25, p_crit: bool = false, p_tag: String = "") -> void:
	arena = p_arena
	owner_unit = p_owner
	team = p_owner.team if p_owner else GameState.TEAM_BLUE
	kind = "targeted"
	target_unit = p_target
	damage = p_dmg
	dmg_type = p_type
	speed = p_speed
	is_crit = p_crit
	tag = p_tag
	global_position = p_owner.global_position + Vector3(0.0, 1.3, 0.0) if p_owner else Vector3.ZERO
	_build_orb_visual(col, p_size)


func setup_linear(p_arena: Node3D, p_owner: UnitBase, p_start: Vector3, p_dir: Vector3, p_dist: float, p_speed: float, p_radius: float, p_dmg: float, p_type: String, col: Color, p_pierce: bool = false, p_tag: String = "") -> void:
	arena = p_arena
	owner_unit = p_owner
	team = p_owner.team if p_owner else GameState.TEAM_BLUE
	kind = "linear"
	var flat_dir := Vector3(p_dir.x, 0.0, p_dir.z)
	if flat_dir.length_squared() < 0.0001:
		dir = Vector3(0, 0, -1)
	else:
		dir = flat_dir.normalized()
	max_dist = p_dist
	speed = p_speed
	hit_radius = p_radius
	damage = p_dmg
	dmg_type = p_type
	pierce = p_pierce
	tag = p_tag
	global_position = Vector3(p_start.x, 1.0, p_start.z)
	_build_bolt_visual(col, Vector3(p_radius * 0.55, 0.16, 0.95))


func setup_spear_plant(p_arena: Node3D, p_owner: UnitBase, pos: Vector3) -> void:
	arena = p_arena
	owner_unit = p_owner
	team = p_owner.team if p_owner else GameState.TEAM_BLUE
	kind = "machao_spear"
	lifetime = 10.0
	global_position = Vector3(pos.x, 0.0, pos.z)

	if _spear_mesh == null:
		_spear_mesh = CylinderMesh.new()
		_spear_mesh.top_radius = 0.05
		_spear_mesh.bottom_radius = 0.12
		_spear_mesh.height = 2.4
	if _spear_ring_mesh == null:
		_spear_ring_mesh = TorusMesh.new()
		_spear_ring_mesh.inner_radius = 0.72
		_spear_ring_mesh.outer_radius = 0.84

	var mi := MeshInstance3D.new()
	mi.mesh = _spear_mesh
	mi.material_override = _get_proj_mat(Color(0.45, 0.95, 1.0), 0.15, 0.5, 1.8)
	mi.position = Vector3(0.0, 1.1, 0.0)
	mi.rotation_degrees = Vector3(12, 0, 0)
	add_child(mi)
	_visual = mi

	var ring := MeshInstance3D.new()
	ring.mesh = _spear_ring_mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.material_override = _get_proj_mat(Color(0.45, 0.95, 1.0, 0.7), 0.2, 0.0, 1.4, 0.7)
	ring.position.y = 0.08
	add_child(ring)


func setup_delayed_aoe(p_arena: Node3D, p_owner: UnitBase, pos: Vector3, delay: float, radius: float, p_dmg: float, p_type: String, col: Color, p_tag: String = "") -> void:
	arena = p_arena
	owner_unit = p_owner
	team = p_owner.team if p_owner else GameState.TEAM_BLUE
	kind = "delayed_aoe"
	delay_timer = delay
	hit_radius = radius
	damage = p_dmg
	dmg_type = p_type
	tag = p_tag
	global_position = Vector3(pos.x, 0.0, pos.z)

	if _disc_mesh == null:
		_disc_mesh = CylinderMesh.new()
		_disc_mesh.top_radius = 1.0
		_disc_mesh.bottom_radius = 1.0
		_disc_mesh.height = 0.08
	var disc := MeshInstance3D.new()
	disc.mesh = _disc_mesh
	disc.scale = Vector3(radius, 1.0, radius)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.material_override = _get_proj_mat(col, 0.2, 0.0, 1.4, 0.36)
	disc.position.y = 0.08
	add_child(disc)
	_visual = disc


func _build_orb_visual(col: Color, radius: float) -> void:
	if _orb_mesh == null:
		_orb_mesh = SphereMesh.new()
		_orb_mesh.radius = 1.0
		_orb_mesh.height = 2.0
		_orb_mesh.radial_segments = 12
		_orb_mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = _orb_mesh
	mi.scale = Vector3.ONE * radius
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _get_proj_mat(col, 0.15, 0.2, 2.0)
	add_child(mi)
	_visual = mi


func _build_bolt_visual(col: Color, box_size: Vector3) -> void:
	if _bolt_mesh == null:
		_bolt_mesh = BoxMesh.new()
		_bolt_mesh.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _bolt_mesh
	mi.scale = box_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _get_proj_mat(col, 0.15, 0.3, 1.9)
	mi.rotation.y = atan2(-dir.x, -dir.z)
	add_child(mi)
	_visual = mi


func _process(dt: float) -> void:
	if arena == null or arena.get("match_ended") == true:
		if arena == null:
			queue_free()
		return

	match kind:
		"targeted":
			_process_targeted(dt)
		"linear":
			_process_linear(dt)
		"machao_spear":
			_process_spear_plant(dt)
		"machao_recall":
			_process_recall(dt)
		"delayed_aoe":
			_process_delayed_aoe(dt)


func _process_targeted(dt: float) -> void:
	if target_unit == null or not is_instance_valid(target_unit) or not target_unit.alive:
		queue_free()
		return

	var target_pos := target_unit.global_position + Vector3(0.0, 1.2, 0.0)
	var diff := target_pos - global_position
	var dist := diff.length()
	var step := speed * dt

	# 诸葛亮元气弹可被敌方其他英雄阻挡
	if interceptable_hero and owner_unit != null:
		var heroes: Array = arena.get_units_in_radius(global_position, 1.15, team, true, true)
		for h in heroes:
			if h != target_unit and h.is_hero():
				target_unit = h
				break

	if dist <= step + target_unit.unit_radius * 0.5:
		_apply_hit(target_unit)
		queue_free()
		return

	var d := diff / dist
	global_position += d * step


func _process_linear(dt: float) -> void:
	var step := speed * dt
	global_position += dir * step
	traveled += step

	var enemies: Array = arena.get_units_in_radius(global_position, hit_radius, team, true, false)
	for e_raw in enemies:
		var e := e_raw as UnitBase
		if e == null or hit_units.has(e):
			continue
		hit_units[e] = true
		_apply_hit(e)
		var killed_on_hit: bool = not e.alive
		if not pierce and not (tag == "machao_q" and killed_on_hit):
			if plant_spear_on_end and owner_unit != null and is_instance_valid(owner_unit) and owner_unit.alive and arena.has_method("spawn_machao_spear"):
				arena.spawn_machao_spear(owner_unit, global_position + dir * 1.4)
			queue_free()
			return

	if traveled >= max_dist:
		if plant_spear_on_end and owner_unit != null and is_instance_valid(owner_unit) and owner_unit.alive and arena.has_method("spawn_machao_spear"):
			arena.spawn_machao_spear(owner_unit, global_position)
		queue_free()


func _process_spear_plant(dt: float) -> void:
	lifetime -= dt
	if _visual:
		_visual.rotation.y += dt * 2.5
	if owner_unit == null or not is_instance_valid(owner_unit) or not owner_unit.alive or lifetime <= 0.0:
		queue_free()
		return
	var d := Vector2(owner_unit.global_position.x - global_position.x, owner_unit.global_position.z - global_position.z).length()
	if d <= 2.35:
		if owner_unit.has_method("on_machao_pickup_spear"):
			owner_unit.call("on_machao_pickup_spear")
		SkillVFX.spawn_ring(arena, global_position, 2.2, Color(0.45, 0.95, 1.0), 0.25)
		queue_free()


func trigger_recall() -> void:
	kind = "machao_recall"
	hit_units.clear()
	speed = 28.0
	hit_radius = 1.4


func _process_recall(dt: float) -> void:
	if owner_unit == null or not is_instance_valid(owner_unit) or not owner_unit.alive:
		queue_free()
		return
	var diff := Vector3(owner_unit.global_position.x - global_position.x, 0.0, owner_unit.global_position.z - global_position.z)
	var dist := diff.length()
	var step := speed * dt
	var arrived := dist <= step + 1.2
	if not arrived and dist > 0.001:
		global_position += (diff / dist) * step
	var enemies: Array = arena.get_units_in_radius(global_position, hit_radius, team, true, false)
	for e in enemies:
		if not hit_units.has(e):
			hit_units[e] = true
			_apply_hit(e)
	if arrived:
		if owner_unit.has_method("on_machao_pickup_spear"):
			owner_unit.call("on_machao_pickup_spear")
		queue_free()


func _process_delayed_aoe(dt: float) -> void:
	delay_timer -= dt
	if delay_timer > 0.0:
		return
	SkillVFX.spawn_pillar(arena, global_position, hit_radius * 0.45, 4.5, Color(0.45, 0.95, 1.0), 0.35)
	SkillVFX.spawn_ring(arena, global_position, hit_radius, Color(0.55, 0.96, 1.0), 0.3)
	var enemies: Array = arena.get_units_in_radius(global_position, hit_radius, team, true, false)
	for e in enemies:
		_apply_hit(e)
	if plant_spear_on_end and owner_unit != null and is_instance_valid(owner_unit) and owner_unit.alive and arena.has_method("spawn_machao_spear"):
		arena.spawn_machao_spear(owner_unit, global_position)
	queue_free()


func _apply_hit(target: UnitBase) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	var actual_dmg := damage
	if multi_hit_falloff < 0.999:
		var prev_hits := int(shared_hit_counts.get(target, 0))
		shared_hit_counts[target] = prev_hits + 1
		if prev_hits > 0:
			actual_dmg *= multi_hit_falloff
	if tag == "zhuge_ult":
		var missing_hp: float = maxf(0.0, target.max_hp - target.hp)
		actual_dmg += missing_hp * 0.26
		if not target.is_hero():
			actual_dmg *= 0.6

	var was_alive := target.alive
	var safe_owner: Node3D = owner_unit if (owner_unit != null and is_instance_valid(owner_unit)) else null
	target.take_damage(safe_owner, actual_dmg, dmg_type, is_crit, tag)
	if slow_dur > 0.0 and target.alive:
		target.apply_slow(slow_pct, slow_dur)
	if burn_dur > 0.0 and target.alive and not target.is_structure():
		target.burn_timer = maxf(target.burn_timer, burn_dur)
		target.burn_dps = maxf(target.burn_dps, burn_dps)
		target.burn_source = safe_owner
	if stun_dur > 0.0 and target.alive:
		target.apply_stun(stun_dur)

	if splash_radius > 0.0 and arena != null:
		SkillVFX.spawn_aoe_flash(arena, target.global_position, splash_radius, splash_color, 0.28)
		SkillVFX.spawn_ring(arena, target.global_position, splash_radius, splash_color, 0.26)
		var others: Array = arena.get_units_in_radius(target.global_position, splash_radius, team, true, false)
		for o in others:
			if o != target and is_instance_valid(o) and o.alive:
				o.take_damage(safe_owner, actual_dmg * splash_ratio, dmg_type, is_crit, tag + "_splash")

	if safe_owner != null and safe_owner.has_method("on_projectile_landed"):
		safe_owner.call("on_projectile_landed", target, tag, was_alive and not target.alive)
	if _callback_hit.is_valid():
		_callback_hit.call(target)
