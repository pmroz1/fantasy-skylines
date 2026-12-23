extends Node3D

const Town = preload("town.gd")
const Valley = preload("land/valley.gd")
const Settlement = preload("land/settlement.gd")
const Roads = preload("land/roads.gd")
const Life = preload("land/town_life.gd")
const START_YAW = .218
const START_SIZE = 18.6
const START_FOCUS = Vector3(0,0,-1.23)
const HEIGHTS = {"Bridge":.17,"House":.79,"Market":.89,"Granary":.9,"Farm":.36,"Well":.57,"Timber":.47}

var camera = Camera3D.new()
var sun = DirectionalLight3D.new()
var land = Valley.new()
var scenery
var buildings
var cursor = MeshInstance3D.new()
var boundary = MeshInstance3D.new()
var yaw = START_YAW
var zoom = START_SIZE
var focus = START_FOCUS
var environment_key = -1
var last_cells = {}
var last_levels = {}
var last_streets = []
var preview_layer
var marks
var last_arms = {}
var wide = false
var haulers
var commuters
var last_roster

func _ready():
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	sun.rotation_degrees = Vector3(-42,-53,0)
	sun.shadow_enabled = true
	sun.shadow_bias = .04
	sun.directional_shadow_max_distance = 55
	add_child(sun)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("596976")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbe5ff")
	env.ambient_light_energy = .367
	env.fog_enabled = true
	env.fog_light_color = Color("ebe1ca")
	env.fog_depth_begin = 21.0
	env.fog_depth_end = 42.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = .29
	camera.environment = env
	for item in [cursor,boundary]:
		add_child(item)
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		item.material_override = m
	cursor.material_override.no_depth_test = true
	cursor.mesh = ring(.483,.485,.031,0)
	cursor.hide()
	boundary.mesh = ring(6.5,4.5,.024,0)
	boundary.material_override.albedo_color = Color("fff0b45e")
	orbit(0,0)

func ring(w,d,thick,y):
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle in 4:
		var rot = Basis(Vector3.UP,angle*PI/2)
		for p in [Vector3(-w,y,d),Vector3(w,y,d),Vector3(w,y,d-thick),Vector3(-w,y,d),Vector3(w,y,d-thick),Vector3(-w,y,d-thick)]:
			surface.add_vertex(rot*p)
		var prev = w
		w = d
		d = prev
	return surface.commit()

func reset():
	focus = START_FOCUS
	yaw = START_YAW
	orbit(0,START_SIZE-zoom)

func orbit(turn,step):
	yaw += turn
	zoom = clampf(zoom + step,7,28 if wide else 23)
	camera.size = zoom
	var target = focus + Vector3(cos(yaw),0,-sin(yaw))*.058*zoom
	camera.position = target+Vector3(sin(yaw)*19,11,cos(yaw)*19)
	camera.look_at(target)
	cursor.hide()

func ground(pos):
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))

func pan(delta):
	focus += ground(Vector2.ZERO)-ground(delta)
	var limit = Vector3(10,0,7) if wide else Vector3(6,0,4)
	focus = focus.clamp(-limit,limit)
	orbit(0,0)

func pick(pos,objects=false):
	var hit = ground(pos)
	if objects:
		# Inspect above-ground silhouettes before falling through to a road.
		var origin = camera.project_ray_origin(pos)
		var ray = camera.project_ray_normal(pos)
		var closest = origin.distance_squared_to(hit)
		var found = null
		for p in last_cells:
			var kind = last_cells[p]
			if kind == "Road": continue
			var height = HEIGHTS.get(kind,.91)+(last_levels.get(p,1)-1)*.164
			var box = AABB(Vector3(p.x-6.355,0,p.y-4.355),Vector3(.71,height,.71))
			var contact = box.intersects_ray(origin,ray)
			if contact != null and origin.distance_squared_to(contact)<closest:
				closest = origin.distance_squared_to(contact)
				found = p
		if found!=null: return found
	return Vector2i(roundi(hit.x)+6,roundi(hit.z)+4)

func highlight(p,valid):
	cursor.visible = Rect2i(-4,-3,21,15).has_point(p) if wide else Town.inside(p)
	cursor.position = Vector3(p.x-6,.066,p.y-4)
	cursor.material_override.albedo_color = Color("ffe28a" if valid else "ff816e")

func layer(previous):
	if previous:
		remove_child(previous)
		previous.queue_free()
	var node = Node3D.new()
	add_child(node)
	return node

func map_point(pos):
	var p = ground(pos)
	return Vector2(p.x+6,p.z+4)

func show_path(path,tint):
	cursor.hide()
	preview_layer = layer(preview_layer)
	var road = Roads.new()
	road.stroke(path,.355,.053)
	road.finish(preview_layer,tint)

func clear_path():
	if preview_layer: preview_layer.hide()

func mark_sites(points,tint):
	marks = layer(marks)
	add_marks(points,tint)

func add_marks(points,tint):
	for p in points:
		var marker = MeshInstance3D.new()
		marker.mesh = ring(.457,.457,.044,.05)
		marker.material_override = cursor.material_override.duplicate()
		marker.material_override.albedo_color = Color(tint)
		marker.position = Vector3(p.x-6,0,p.y-4)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.add_child(marker)

func display(t,town,season,arms,report={}):
	if wide!=t.has("settlement"):
		wide = t.has("settlement")
		boundary.mesh = ring(10.5,7.5,.024,0) if wide else ring(6.5,4.5,.024,0)
		reset()
	var key = town*4+season+(8 if wide else 0)
	var changed = key!=environment_key
	if changed:
		environment_key = key
		sun.light_energy = [.74,.81,.76,.76][season]
		sun.light_color = Color(["ffe5bc","fff2d5","ffcea2","f6f7ff"][season])
		land.setup(town in [1,4],season,wide,town)
		scenery = layer(scenery)
		land.scenery(scenery)
	var levels = t.levels.duplicate()
	var roster = []
	if wide:
		for p in t.homes:
			var h = t.homes[p]
			levels[p] = preload("settlement/catalog.gd").GROUPS.find(h.group)+1
			roster.append([p,h.family.stage,h.family.garden,h.family.id])
		roster.append(report.get("crews",{}))
	if changed or last_roster!=roster or (haulers!=null)!=t.has("freight") or last_cells!=t.cells or last_arms!=arms or last_levels!=levels or last_streets!=t.streets:
		last_roster = roster
		last_cells = t.cells.duplicate()
		last_levels = levels
		last_streets = t.streets.duplicate(true)
		last_arms = arms.duplicate()
		buildings = layer(buildings)
		var net = report.network if report else Town.Streets.analyze(t)
		Settlement.new().draw_town(buildings,t,land,arms,season,net)
		commuters = null
		if wide and report:
			commuters = preload("land/commuters.gd").new()
			buildings.add_child(commuters)
			commuters.populate(t,report)
		else:
			var life = Life.new()
			buildings.add_child(life)
			life.populate(t,net)
		haulers = null
		if t.has("freight"):
			haulers = preload("land/haulers.gd").new()
			buildings.add_child(haulers)
