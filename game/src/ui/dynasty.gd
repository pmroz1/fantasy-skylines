extends RefCounted

const TABS = ["Court","Relationships","Family tree","Marriage"]
const SYMBOLS = ["House","people","Clan","feather"]
const Relations = preload("relations.gd")
const FamilyTree = preload("family_tree.gd")
const Marriage = preload("marriage.gd")
const Journal = preload("house_life.gd")

var tab = "Court"
var focus = -1
var candidate = -1
var offer = {}
var child_name = ""
var event_page = 0
var event_index = 0
var academy = preload("academy.gd").new()

func open(g,next,id=-1):
	var d = g.sim.s.dynasty
	tab = next
	match tab:
		"Education","Branches": academy.enter(g,id)
		"Relationships":
			if id<0: id = g.person
			focus = d.slots[1] if id==d.head else id
		"Life":
			event_page = 0
			event_index = 0
		"Family tree":
			focus = d.head if id<0 else id
		"Marriage":
			var partner = d.people[d.head].spouse
			if partner>=0: id = partner
			elif d.counter: id = d.counter.id
			elif not g.sim.dynasty.accords.available(g.sim.s,id):
				for index in g.sim.dynasty.envoys(d):
					if g.sim.dynasty.accords.available(g.sim.s,index):
						id = index
						break
			if candidate!=id or offer.is_empty(): offer = g.sim.dynasty.accords.draft()
			candidate = id
	g.refresh()

func draw(g):
	var k = g.hud
	var d = g.sim.s.dynasty
	for i in TABS.size():
		var key = TABS[i]
		var label = "Counteroffer" if key=="Marriage" and d.counter else key
		k.button(g.ui,label,177+219*i,150,214,50,open.bind(g,key),"gold" if tab==key else "button",SYMBOLS[i],18)
	var journal = "House life"
	if g.sim.s.life.claim: journal = "Inheritance dispute"
	elif g.sim.s.life.regency>=0: journal = "Regency"
	k.button(g.ui,journal,1058,150,368,50,open.bind(g,"Life"),"gold" if tab=="Life" else "plum","people",19)
	match tab:
		"Education","Branches": academy.draw(g)
		"Life": Journal.draw(g)
		"Relationships": Relations.draw(g)
		"Family tree": FamilyTree.draw(g)
		"Marriage": Marriage.draw(g)

static func trait_row(g,box,p,x,y,w):
	var k = g.hud
	var width = (w+6.0)/p.traits.size()
	for i in p.traits.size():
		var key = p.traits[i]
		var c = k.panel(box,x+i*width,y,width-6,40,false)
		var pad = 28 if width>=138 else 2
		if pad>2: k.icon(c,"star",10,10,19)
		k.text(c,key,pad,1,width-pad-8,16 if width>=138 else 14,k.GREEN if i==2 else k.GOLD,37,true,true)
		c.tooltip_text = ("Learned from a tutor. " if i==2 else "")+g.rules.dynasty.traits[key]

static func list_row(g,box,id,y,width,selected,detail,fn):
	var k = g.hud
	var s = g.sim.s
	var p = s.dynasty.people[id]
	var item = k.button(box,"",16,y,width,76,fn,"plum" if selected else "button")
	k.likeness(item,s,id,8,7,62,selected)
	k.text(item,g.sim.dynasty.full(p),80,7,width-93,19,k.PALE,32,true)
	k.text(item,detail,80,40,width-90,15,k.GOLD,24)
	return item
