@tool
class_name CityLook
extends Node3D
## The city is told in episodes, and every one of them is drawn differently. This
## knows which part of the level belongs to which episode, changes the sky, the houses
## outside and the light when he walks from one into the next, and gives the moving
## pieces the same paint as the place they're in.
## The meshes under this node are made by a script from the blocks of the level.

const STYLES := {
	"paper": ["Terminus", "Span", "Stacks", "Washing", "Hotel", "Greenhouse", "Skyline", "Gutter", "Vanes", "Searchlights", "Organ", "Topple", "TankRoof", "Trolley", "Lift"],
	"print": ["Alley", "Avenue", "Market", "MothLane", "Plaza", "HighStreet", "Square"],
	"wood": ["Canal", "CraneYard", "Warehouse"],
	"stage": ["Dummies", "Clocks", "ToyShop"],
	"silver": ["GasWorks", "Points", "RocketHall"],
	"gold": ["Tower"],
}
## What gets the look of whatever episode is on: you can see it from everywhere.
const OUTSIDE := ["City", "Airship1", "Airship2"]
## And which of the other episodes you can see from here.
const NEXT_DOOR := {"paper": ["print"], "print": ["paper"], "wood": ["paper"], "stage": ["paper"], "silver": ["paper"], "gold": ["paper", "print", "wood", "stage", "silver"]}
const SKY := {"paper": preload("res://shaders/city_paper_sky.gdshader"), "print": preload("res://shaders/city_print_sky.gdshader"), "wood": preload("res://shaders/city_wood_sky.gdshader"), "stage": preload("res://shaders/city_print_sky.gdshader"), "silver": preload("res://shaders/city_print_sky.gdshader"), "gold": preload("res://shaders/city_gold_sky.gdshader")}
## Fog, its color, the moon's strength and color.
const AIR := {
	"paper": [0.0016, Color("5a2850"), 0.95, Color("c8c0ff")],
	"print": [0.0010, Color("3a1c48"), 0.80, Color("b4b0ec")],
	"wood": [0.0022, Color("24406c"), 0.80, Color("b8c4ec")],
	"stage": [0.0004, Color("3a1c30"), 0.60, Color("b4b0ec")],
	"silver": [0.0012, Color("14183c"), 0.60, Color("b4b0ec")],
	"gold": [0.0012, Color("1c1438"), 0.80, Color("b4b0ec")],
}

const KIT := {"paper": preload("res://shaders/city_paper_kit.gdshader"), "print": preload("res://shaders/city_print_kit.gdshader"), "wood": preload("res://shaders/city_wood_kit.gdshader"), "stage": preload("res://shaders/city_paper_kit.gdshader"), "silver": preload("res://shaders/city_gold_kit.gdshader"), "gold": preload("res://shaders/city_gold_kit.gdshader")}
const TOON := preload("res://shaders/flat_toon.gdshader")

## Name, middle and half size of every area, and how it stands: [String, Transform3D, AABB].
@export var areas := []
@export var hub := Vector2.ZERO
## Paper lanterns by area: places, sizes, colors.
@export var lanterns := {}
@export var lantern: Mesh
## Who and what stands around: x, y, z, which one, how tall.
@export var people: PackedFloat32Array = []
@export var things: PackedFloat32Array = []
## Clockwork: [place, how big, degrees a second, color row, episode's style]. A pendulum has 0 for the speed.
@export var gears := []
@export var gear: Dictionary = {}
@export var pendulum: Dictionary = {}
var style := ""
var here := ""
## Test runs and stills: no title cards.
var _wait := 0.0
var _sky := {}
static var _paints := {}

static func style_of(area: String) -> String:
	for s: String in STYLES:
		if area in STYLES[s]:
			return s
	return ""

## The one material of a style.
static func paint(s: String) -> ShaderMaterial:
	return load("res://models/city/look/%s.tres" % s)

func _ready() -> void:
	for a: String in lanterns:
		_hang(lanterns[a])
	_folk = _crowd(people, preload("res://models/city/folk.png"), Vector2(4, 2), 1.0)
	_crowd(things, preload("res://models/city/things.png"), Vector2(4, 3), 0.0)
	if Engine.is_editor_hint():
		return
	for s: String in SKY:
		var m := ShaderMaterial.new()
		m.shader = SKY[s]
		_sky[s] = m
	_life()
	_clockwork()
	_light_him.call_deferred()
	show_style("paper")
	for s: String in STYLES:
		for n: String in STYLES[s]:
			dress(get_parent().get_node(n), s)

## The town is dark and full of things: fire around him, so you never lose him.
func _light_him() -> void:
	var p := CityKit.hero(self)
	if p:
		var a := MatchAura.put(p, Vector3(0, 1.05, 0), Vector2(0.30, 0.75), Vector2(3.4, 4.4), 0.7, 0.85)
		# Redder than the golden ones: the fire on his head has to stay the brightest.
		a.colors(Color("8c1846"), Color("e0482a"), Color("f58a2e"))
		a.at_speed = 0.38

# --- The moving pieces ---------------------------------------------------------------

static var _boxes := {}

## Everything a script built out of plain boxes gets the paint of the episode.
static func dress(n: Node, s: String) -> void:
	if n is Water and s == "wood":
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/city_wood_water.gdshader")
		(n.get_child(0) as MeshInstance3D).material_override = m
	for c in n.get_children():
		if c is TrafficLane:
			_cars(c, s)
			continue
		if c is EnemyBase or c is Player or c is GoldMatch:
			continue
		if c is MeshInstance3D:
			_repaint(c, s)
		elif c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm and mm.mesh and mm.mesh.surface_get_material(0) is ShaderMaterial:
				_swap(mm.mesh.surface_get_material(0), s)
		dress(c, s)

## Matchboxes on wheels, with their lights on. They drive along +X.
static func _cars(lane: TrafficLane, s: String) -> void:
	var i := int(lane.position.x) + 40
	for b: Node3D in lane.get_children():
		i += 1
		for c in b.get_children():
			if c is MeshInstance3D:
				c.visible = false
		var row: int = [10, 2, 8, 0, 3, 4][i % 6]
		if not _boxes.has([s, row]):
			var K := CityMesh.Kind
			var m := CityMesh.new()
			var put := func(size: Vector3, at: Vector3, kind: int, r: int) -> void: m.box(Transform3D(Basis.IDENTITY, at), size, 3.0 + row, kind, r, -100.0)
			put.call(Vector3(6.2, 1.5, 3.2), Vector3(0, 1.35, 0), K.PLAIN, row)
			put.call(Vector3(6.3, 0.4, 3.3), Vector3(0, 0.98, 0), K.PLAIN, 11)
			put.call(Vector3(3.6, 1.2, 2.9), Vector3(-0.4, 2.65, 0), K.GLOW, 9)
			put.call(Vector3(3.8, 0.3, 3.1), Vector3(-0.4, 3.35, 0), K.PLAIN, row)
			for x: float in [-1.9, 1.9]:
				for z: float in [-1.5, 1.5]:
					m.drum(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.74, z)), Vector3(1.55, 0.5, 1.55), 1.0, K.PLAIN, 6, -100.0, 14)
					m.drum(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.74, z)), Vector3(0.7, 0.62, 0.7), 1.0, K.PLAIN, 11, -100.0, 10)
			_boxes[[s, row]] = m.commit()
		var mi := MeshInstance3D.new()
		mi.mesh = _boxes[[s, row]]
		mi.material_override = paint(s)
		b.add_child(mi)
		for z: float in [-1.05, 1.05]:
			CityKit.box(b, Vector3(0.2, 0.5, 0.6), Vector3(3.12, 1.5, z), CityKit.paint(Color("fff0b0"), 1.0))
			CityKit.box(b, Vector3(0.2, 0.4, 0.5), Vector3(-3.12, 1.5, z), CityKit.paint(Color("ff4a3a"), 1.0))
		b.add_child(_beams())

static func _beams() -> MeshInstance3D:
	if not _boxes.has("beam"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k: float in [-0.9, 0.9]:
			for v: Vector3 in [Vector3(3.2, 1.5, -0.3), Vector3(13, 0.15, -2.4), Vector3(13, 0.15, 2.4), Vector3(3.2, 1.5, -0.3), Vector3(13, 0.15, 2.4), Vector3(3.2, 1.5, 0.3)]:
				st.set_color(Color(1, 1, 1, 0.26 if v.x < 5.0 else 0.10))
				st.add_vertex(v + Vector3(0, 0, k))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1.0, 0.8, 0.4)
		st.set_material(m)
		_boxes["beam"] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _boxes["beam"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _swap(m: ShaderMaterial, s: String) -> bool:
	if m.shader == TOON:
		m.shader = KIT[s]
	return m.shader == KIT[s]

static func _repaint(mi: MeshInstance3D, s: String) -> void:
	var m := mi.material_override as ShaderMaterial
	if m == null:
		return
	if _swap(m, s):
		if mi.mesh is BoxMesh:
			mi.set_instance_shader_parameter("whole", (mi.mesh as BoxMesh).size)
		elif mi.mesh is CylinderMesh:
			mi.set_instance_shader_parameter("whole", Vector3((mi.mesh as CylinderMesh).bottom_radius, (mi.mesh as CylinderMesh).height, 0))
		return
	if m.shader != Block.GRID or not mi.visible:
		return
	var c := Color(m.get_shader_parameter("base_color"))
	if (mi.get_parent() is Turner or mi.get_parent() is Block) and mi.mesh is BoxMesh:
		# The color is a clue here, so it stays what it is.
		var own_paint := CityKit.paint(c, 0.0 if mi.get_parent() is Turner else 0.7)
		_swap(own_paint, s)
		mi.material_override = own_paint
		mi.set_instance_shader_parameter("whole", (mi.mesh as BoxMesh).size)
		return
	var row := CityMesh.row(c)
	var size := Vector3.ZERO
	var drum := mi.mesh is CylinderMesh
	if drum:
		var tube := mi.mesh as CylinderMesh
		size = Vector3(tube.bottom_radius * 2.0, tube.height, tube.bottom_radius * 2.0)
	elif mi.mesh is BoxMesh:
		size = (mi.mesh as BoxMesh).size
	else:
		return
	var kind := _kind(mi.get_parent(), size, drum)
	var own := fposmod(mi.global_position.x * 0.37 + mi.global_position.z * 0.71, 97.0)
	var made := CityMesh.new()
	if drum:
		made.drum(Transform3D.IDENTITY, size, own, kind, row, -100.0)
	else:
		made.box(Transform3D.IDENTITY, size, own, kind, row, -100.0)
	mi.mesh = made.commit()
	mi.material_override = paint(s)

static func _kind(who: Node, size: Vector3, drum: bool) -> int:
	if drum:
		return CityMesh.Kind.BRICKS
	if who is Mover and size.y > 3.0 and minf(size.x, size.z) < 1.0:
		return CityMesh.Kind.DOOR
	if who is HangingLoad:
		return CityMesh.Kind.PLAIN
	if who is Chimney or (who.get_parent() is Chimney):
		return CityMesh.Kind.BRICKS
	if who is CrackedWall or who is CraneYard or who.get_parent() is CraneYard:
		return CityMesh.Kind.CRATE
	return CityMesh.Kind.PLAIN

var _folk: ShaderMaterial

func _crowd(list: PackedFloat32Array, sheet: Texture2D, grid: Vector2, alive: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/city_folk.gdshader")
	m.set_shader_parameter("folk", sheet)
	m.set_shader_parameter("sheet", grid)
	m.set_shader_parameter("alive", alive)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = list.size() / 5
	var box := AABB()
	for i in mm.instance_count:
		var at := Vector3(list[i * 5], list[i * 5 + 1], list[i * 5 + 2])
		var tall := list[i * 5 + 4]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(tall * 360.0 / 512.0, tall, tall)), at))
		mm.set_instance_custom_data(i, Color(list[i * 5 + 3], fposmod(i * 0.371, 1.0), fposmod(i * 0.613, 1.0), 0))
		box = box.expand(at) if i > 0 else AABB(at, Vector3.ZERO)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = box.grow(6.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return m

func _hang(l: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = lantern
	mm.instance_count = (l[0] as PackedVector3Array).size()
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(l[1][i]), l[0][i]))
		mm.set_instance_color(i, l[2][i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# --- What goes on out there ----------------------------------------------------------

## Where flocks of birds go round, by area.
const FLOCKS := {"Span": Vector3(0, 26, -45), "Stacks": Vector3(-10, 44, -90), "Skyline": Vector3(6, 40, -90), "Organ": Vector3(0, 38, -40), "Lift": Vector3(0, 34, -40), "Square": Vector3(0, 40, 0)}
var _ships: Array[Node3D] = []
var _clock := 0.0

func _life() -> void:
	var wing := SurfaceTool.new()
	wing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(0, 0, 0.5), 0.0], [Vector3(s * 1.3, 0, -0.35), 1.0], [Vector3(0, 0, -0.45), 0.2]]:
			wing.set_uv(Vector2(q[1], 0))
			wing.add_vertex(q[0])
	var bird := wing.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/city_birds.gdshader")
	for a: String in FLOCKS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = bird
		mm.instance_count = 11
		var turn := randf() * 6.0
		for i in 11:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(turn + i * 0.11 + randf() * 0.05, randf(), randf(), randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-90, -20, -90), Vector3(180, 50, 180))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = (get_parent().get_node(a) as Node3D).global_transform * (FLOCKS[a] as Vector3)
	for n: String in ["Airship1", "Airship2"]:
		_ships.append(get_node(n))

var _wheels := []

func _clockwork() -> void:
	var made := {}
	var deep := 0
	for g: Array in gears:
		var swings: bool = g[2] == 0.0
		var key := [swings, g[3]]
		if not made.has(key):
			var m := CityMesh.new()
			var shape: Dictionary = pendulum if swings else gear
			m.cutout(Transform3D(Basis.IDENTITY, Vector3(0, -9.0 if swings else -1.6, 0)), shape, 0.22, 3.0, g[3], -300.0)
			made[key] = m.commit()
		var mi := MeshInstance3D.new()
		mi.mesh = made[key]
		mi.material_override = paint(g[4])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# Never two of them in exactly the same plane.
		deep = (deep + 1) % 7
		mi.global_transform = (g[0] as Transform3D).scaled_local(Vector3.ONE * float(g[1])).translated_local(Vector3(0, 0, 0.03 * deep))
		_wheels.append([mi, mi.transform, deg_to_rad(g[2])])

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	var p := CityKit.hero(self)
	if p and _folk:
		_folk.set_shader_parameter("hero", p.global_position)
	for w: Array in _wheels:
		var mi: MeshInstance3D = w[0]
		mi.transform = (w[1] as Transform3D).rotated_local(Vector3.BACK, _clock * float(w[2]) if w[2] != 0.0 else sin(_clock * 1.6) * 0.34)
	for i in _ships.size():
		var a := _clock * (0.022 if i == 0 else -0.028) + 0.6 + i * 2.4
		var r := 190.0 if i == 0 else 250.0
		_ships[i].position = Vector3(hub.x + cos(a) * r, 104.0 + 14.0 * i + sin(_clock * 0.3 + i) * 2.0, hub.y + sin(a) * r * 0.9)
		# Nose first.
		_ships[i].rotation = Vector3(0, -a - PI * 0.5 + (0.0 if i == 0 else PI), sin(_clock * 0.4 + i) * 0.03)

func show_style(s: String) -> void:
	if s == style or s == "":
		return
	style = s
	# Indoors, what's outside the door stays the street.
	var out := "print" if s in ["stage", "silver"] else s
	for n: String in OUTSIDE:
		if has_node(n):
			(get_node(n) as MeshInstance3D).material_override = paint(out)
	for t: String in STYLES:
		for n: String in STYLES[t]:
			if has_node(n):
				(get_node(n) as MeshInstance3D).material_override = paint(out if t in NEXT_DOOR[s] else t)
	var level := get_parent()
	var env: Environment = level.get_node("Environment").environment
	env.sky.sky_material = _sky[s]
	env.fog_density = AIR[s][0]
	env.fog_light_color = AIR[s][1]
	var sun: DirectionalLight3D = level.get_node("Sun")
	sun.light_energy = AIR[s][2]
	sun.light_color = AIR[s][3]

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.15
	var p := CityKit.hero(self)
	# Not halfway down a zip line: that goes over half the town.
	if p and p.line == null:
		look_around(p.global_position)

## Which area is this? He stays in the old one for as long as he can.
func look_around(at: Vector3) -> void:
	var found := ""
	for a: Array in areas:
		if (a[2] as AABB).has_point((a[1] as Transform3D).affine_inverse() * at):
			if a[0] == here:
				return
			if found == "":
				found = a[0]
	if found == "":
		return
	here = found
	if style != "" and style_of(found) != style:
		_melt()
	show_style(style_of(found))

## The picture from just before stays on for a moment and fades, so the colors
## don't jump from one frame to the next.
func _melt() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shot := get_viewport().get_texture().get_image()
	if shot == null or shot.is_empty():
		return
	var over := CanvasLayer.new()
	over.layer = -1
	var old := TextureRect.new()
	old.texture = ImageTexture.create_from_image(shot)
	old.set_anchors_preset(Control.PRESET_FULL_RECT)
	old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(old)
	add_child(over)
	var tw := over.create_tween()
	# At full speed it has to be quick, or you'd see two towns at once.
	var p := CityKit.hero(self)
	tw.tween_property(old, "modulate:a", 0.0, 0.14 if p and p.velocity.length() > 12.0 else 0.45)
	tw.tween_callback(over.queue_free)

## Every window in town, street by street.
func wake() -> void:
	for s: String in STYLES:
		var m := paint(s)
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("awake", v), 0.5, 1.0, 5.0)

func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		for s: String in STYLES:
			paint(s).set_shader_parameter("awake", 0.5)
