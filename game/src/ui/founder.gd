extends Control

var k
var game
var arms
var preview
var field_name
var motif_name
var past_text
var past = "Surveyor"
var founder
var house
var info
var challenge = false
var scenario_text
var persona
var miniature
var profile = {"age":28,"pronouns":"she/her","portrait":0,"traits":["Patient","Ambitious"],"goal":"Matchmaker"}

func compose(controller):
	game = controller
	k = game.hud
	arms = game.sim.default_arms()
	k.background(self,"valley")
	var shade = k.deco(self,0,0,1440,900)
	shade.draw.connect(func():
		shade.draw_polygon([Vector2(0,470),Vector2(1440,470),Vector2(1440,900),Vector2(0,900)],
			[Color("08070d00"),Color("08070d00"),Color("08070def"),Color("08070def")]))
	var header = k.text(self,"Fantasy Skylines",65,648,800,73,k.PALE,104,true)
	header.add_theme_color_override("font_shadow_color",Color("130f0a"))
	header.add_theme_constant_override("shadow_offset_y",3)
	k.icon(self,"star",70,758,24)
	k.text(self,"T H E    R I V E R    P R O V I N C E S",108,751,650,18,k.GOLD,40,true)
	k.button(self,"Play freight village",68,809,293,54,establish.bind(true),"button","Cart",20).tooltip_text = "Try a working farm, mill, bakery and warehouse with this founder."
	k.button(self,"Raise an heir",371,809,265,54,establish.bind(true,true),"plum","School",20).tooltip_text = "Play seven years into a freight village with a marriage to House "+game.rules.dynasty.houses.ivy.house+", two children and a six-year-old heir."
	var box = k.panel(self,897,38,494,824)
	k.text(box,"Found your house",20,22,454,34,k.PALE,55,true,true)
	k.rule(box,31,86,432)
	miniature = k.deco(box,30,111,125,125)
	draw_persona()
	k.text(box,"Founder",177,95,275,16,k.GOLD)
	founder = field(box,"Mira",127)
	k.text(box,"House name",177,170,275,16,k.GOLD)
	house = field(box,"Vale",201)
	k.rule(box,31,268,432)
	preview = k.arms(box,arms,30,304,129)
	k.text(box,"House heraldry",177,278,275,21,k.PALE,38,true)
	motif_name = selector(box,320,change_motif)
	field_name = selector(box,379,change_field)
	change_motif(0)
	change_field(0)
	k.rule(box,31,450,432)
	k.text(box,"Upbringing",31,463,430,23,k.PALE,37,true)
	k.button(box,"Surveyor",30,510,211,45,select.bind("Surveyor"),"button","World")
	k.button(box,"Merchant",251,510,212,45,select.bind("Merchant"),"button","cash")
	past_text = k.text(box,"",31,560,432,16,k.GOLD,34)
	select("Surveyor")
	k.rule(box,31,606,432)
	k.button(box,"",30,614,433,66,switch_scenario,"plum")
	k.icon(box,"World",44,633,26)
	scenario_text = k.prose(box,"",83,616,363,62,16,k.PALE)
	describe()
	k.button(box,"Establish clan",30,691,433,54,establish,"gold","Clan",22)
	k.button(box,"Continue saved game",30,755,433,43,resume)
	info = k.text(box,"",15,797,463,15,k.RED,22,false,true)

func draw_persona():
	if persona: persona.queue_free()
	for child in miniature.get_children(): child.queue_free()
	k.portrait(miniature,profile.portrait,0,0,125,true)
	var cfg = game.rules.dynasty
	var lineage = game.sim.dynasty
	persona = k.panel(self,48,38,494,580)
	k.text(persona,"Your founder",23,14,448,31,k.PALE,51,true,true)
	k.rule(persona,24,70,446)
	k.portrait(persona,profile.portrait,24,87,172,true)
	var values = ["Portrait  %d / %d"%[lineage.FACES.find(profile.portrait)+1,lineage.FACES.size()],"Age   "+str(profile.age),profile.pronouns]
	for i in values.size():
		var y = 93+i*56
		k.button(persona,"‹",213,y,44,45,shift.bind(i,-1),"button","",26)
		k.text(persona,values[i],259,y,163,19,k.GOLD,45,true,true)
		k.button(persona,"›",425,y,44,45,shift.bind(i,1),"button","",26)
	k.text(persona,"Temperament",26,265,233,23,k.PALE,40,true)
	k.text(persona,"Choose two traits",284,267,186,16,k.MUTED,36,false,true)
	for j in cfg.TRAITS.size():
		var key = cfg.TRAITS[j]
		var btn = k.button(persona,key,23+(j%3)*151,310+floori(j/3.0)*45,146,41,pick.bind(key),"gold" if key in profile.traits else "button","",17)
		btn.tooltip_text = cfg.traits[key]
	for i in profile.traits.size():
		k.icon(persona,"star",26,411+i*26,18)
		k.text(persona,cfg.traits[profile.traits[i]],52,404+i*26,420,16,k.GOLD,30)
	k.rule(persona,24,466,446)
	k.text(persona,"Ambition",26,479,145,22,k.PALE,42,true)
	k.button(persona,"‹",173,479,45,43,shift.bind(3,-1),"button","",25)
	k.text(persona,profile.goal,220,479,203,19,k.GOLD,43,true,true)
	k.button(persona,"›",425,479,44,43,shift.bind(3,1),"button","",25)
	k.text(persona,"%s   •   +%d coins"%[cfg.GOALS[profile.goal],cfg.terms.ambition_reward],24,527,446,16,k.MUTED,30,false,true)

func pick(key):
	if key in profile.traits:
		profile.traits.erase(key)
	else:
		if profile.traits.size()==2: profile.traits.pop_front()
		profile.traits.append(key)
	info.text = "" if profile.traits.size()==2 else "Choose two traits to continue."
	draw_persona()

func shift(index,delta):
	var lin = game.sim.dynasty
	var choices = [lin.FACES,range(18,51),lin.PRONOUNS,game.rules.dynasty.GOALS.keys()][index]
	var key = ["portrait","age","pronouns","goal"][index]
	profile[key] = choices[wrapi(choices.find(profile[key])+delta,0,choices.size())]
	draw_persona()

func field(box,value,y):
	var c = LineEdit.new()
	c.text = value
	c.max_length = 16
	c.add_theme_font_override("font",k.serif)
	c.add_theme_font_size_override("font_size",21)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("101015")
	style.set_border_width_all(1)
	style.border_color = Color("725a42")
	style.content_margin_left = 10
	c.add_theme_stylebox_override("normal",style)
	return k.place(box,c,177,y,285,41)

func selector(box,y,fn):
	k.button(box,"‹",177,y,46,46,fn.bind(-1),"button","",26)
	k.button(box,"›",416,y,46,46,fn.bind(1),"button","",26)
	return k.text(box,"",226,y,186,20,k.GOLD,46,true,true)

func change_motif(delta):
	var keys = game.rules.motifs.keys()
	arms.motif = keys[wrapi(keys.find(arms.motif)+delta,0,keys.size())]
	motif_name.text = game.rules.motifs[arms.motif]
	preview.queue_redraw()

func change_field(delta):
	var keys = game.rules.fields.values()
	var idx = wrapi(keys.find(arms.field)+delta,0,keys.size())
	arms.field = keys[idx]
	field_name.text = game.rules.fields.keys()[idx]
	preview.queue_redraw()

func select(value):
	past = value
	past_text.text = "Surveyor chosen    •    +15 trust with your sister" if past=="Surveyor" else "Merchant chosen    •    +25 coins in Reedbank"

func describe():
	scenario_text.text = ("Bridge challenge   •   Start with a town" if challenge else "New settlement   •   Start on empty land")+"\nClick to change scenario"

func switch_scenario():
	challenge = not challenge
	describe()

func establish(demo=false,household=false):
	if profile.traits.size()!=2:
		info.text = "Choose two traits to continue."
		return
	if founder.text.strip_edges().is_empty() or house.text.strip_edges().is_empty():
		info.text = "Enter both names to continue."
		return
	if demo: challenge = false
	game.sim.start(founder.text.strip_edges(),house.text.strip_edges(),past,arms,challenge,profile)
	game.tool = "Inspect" if challenge else "House"
	game.districts_visible = challenge
	if household:
		var error = preload("../dynasty/household_start.gd").prepare(game.sim)
		if error:
			game.sim.s = {}
			game.sim.logistics = game.sim.Freight.new(game.sim.economy)
			info.text = error
			return
		game.tool = "Inspect"
		game.page = "Clan"
		game.family.open(game,"Education",game.sim.s.dynasty.heir)
		return
	if demo:
		game.sim.freight_village()
		game.tool = "Inspect"
		game.estate = "Freight"
		game.auto_seasons = true
		game.selection = Vector2i(4,3)
	game.change_page("Build")

func resume():
	info.text = game.sim.restore()
	if info.text == "":
		game.person = game.sim.s.dynasty.head
		game.districts_visible = not game.frontier()
		game.change_page("Build")
