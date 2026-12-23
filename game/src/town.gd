extends RefCounted

const Streets = preload("streets.gd")
const Districts = preload("districts.gd")
const WIDTH = 13
const HEIGHT = 9
const RIVER = 6
const DIRECTIONS = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

static func inside(p: Vector2i,t=null) -> bool:
	if t!=null and t.has("settlement"):
		return Rect2i(-4,-3,21,15).has_point(p)
	return p.x >= 0 and p.x < WIDTH and p.y >= 0 and p.y < HEIGHT

static func create(hill: bool, coins: int) -> Dictionary:
	var cells = {}
	for x in range(1,12):
		cells[Vector2i(x,4)] = "Bridge" if x == RIVER else "Road"
	for x in [3,9]:
		for z in [2,3,5,6]:
			cells[Vector2i(x,z)] = "Road"
	for p in [Vector2i(8,3),Vector2i(10,3),Vector2i(8,5),Vector2i(10,5)]:
		cells[p] = "House"
	cells[Vector2i(9,1)] = "Well"
	cells[Vector2i(9,7)] = "Well"
	cells[Vector2i(11,5)] = "Market"
	cells[Vector2i(2,3)] = "Farm"
	cells[Vector2i(4,3)] = "Granary"
	cells[Vector2i(2,5)] = "Timber"
	if hill:
		cells.erase(Vector2i(10,5))
		cells.erase(Vector2i(8,5))
		cells[Vector2i(4,5)] = "Granary"
		cells[Vector2i(10,4)] = "Road"
	return {"cells":cells,"coins":coins,"governor":"","charters":{},"stock":0,
		"streets":Streets.starter(hill),"levels":{}}

static func watered(t,p,b):
	for tile in t.cells:
		if t.cells[tile]!="Well": continue
		var radius = 3+(t.levels.get(tile,1)-1)*b.gain.Well
		if tile.distance_squared_to(p)<=radius*radius: return true
	return false

static func output(t,p,b):
	var kind = t.cells[p]
	var base = {"Farm":b.food,"House":b.households,"Bridge":b.crossing,
		"Well":3,"Timber":2,"Market":0,"Granary":b.food}
	return base[kind]+(t.levels.get(p,1)-1)*b.gain[kind]

static func report(t,b,imports=0):
	var network = Streets.analyze(t)
	var working = {}
	var dry = {}
	var need = 0
	var inactive = 0
	var bridges = 0
	var yards = 0
	var market = false
	var totals = {"House":0,"Farm":0,"Bridge":0,"Timber":0,"Granary":0,"Market":0,"Well":0}
	for p in t.cells:
		var kind = t.cells[p]
		if kind=="Road": continue
		var amount = output(t,p,b)
		if kind=="House":
			need += amount
			if not watered(t,p,b): dry[p] = true
		if kind!="Well" and (not network.connected.has(p) or dry.has(p)):
			if kind=="House": inactive += 1
			continue
		working[p] = true
		totals[kind] += amount
		if kind=="Bridge": bridges += 1
		if kind=="Timber": yards += 1
		if kind=="Market": market = true
	var districts = Districts.calculate(t,working,b)
	var harvest = totals.Farm+districts[0].bonus if totals.Farm else 0
	var supply = harvest+t.stock
	var capacity = maxi(0,totals.Bridge+districts[1].bonus-yards*b.freight) if bridges else 0
	var local = mini(supply,capacity) if market else 0
	var served = mini(totals.House,local+(imports if market else 0))
	var used = maxi(0,served-imports)
	var income = int(float(served)*b.tax/b.households)+totals.Timber-t.charters.size()*b.toll
	if served>0:
		income += totals.Market
		if served==need: income += districts[2].bonus
	return {"need":need,"fed":served,"capacity":capacity,"supply":supply,"harvest":harvest,
		"stock":mini(totals.Granary,supply-used),"inactive":inactive,"bridges":bridges,
		"income":income,"network":network,"working":working,"dry":dry,"districts":districts}
