extends RefCounted

const Glyphs = preload("glyphs.gd")
const GOLD = "edc789"
const PALE = "fff0d3"
const MUTED = "c9bdad"
const GREEN = "b9d88d"
const RED = "ffac8c"
const BRASS = Color("ac844d")
const EDGE = Color("f5d399")
var serif = SystemFont.new()
var body = SystemFont.new()
var surfaces = {}
var art = {}

func _init():
	serif.font_names = PackedStringArray(["Georgia","Palatino Linotype","Cambria","Liberation Serif"])
	body.font_names = PackedStringArray(["Segoe UI","Noto Sans","Arial"])
	make_surface("panel","24242a","101117")
	make_surface("button","363438","19191f")
	make_surface("hover","635343","332a29")
	make_surface("gold","ffe5a7","c39153")
	make_surface("plum","624159","321d32")

# Generate the woven grain once. Use a nine-point outline so differently sized
# panels share the same bevels and corner decoration.
func make_surface(id,top,bottom):
	var img = Image.create(256,256,false,Image.FORMAT_RGB8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1931
	for y in 256:
		var col = Color(top).lerp(Color(bottom),sqrt(y/255.0))
		for x in 256:
			var grain = rng.randf_range(-.013,.013)
			if id == "panel" and (abs(x-y)%32==0 or (x+y)%32==0): grain += .013
			img.set_pixel(x,y,Color(col.r+grain,col.g+grain,col.b+grain))
	img.generate_mipmaps()
	surfaces[id] = ImageTexture.create_from_image(img)

func place(parent,c,x,y,w,h):
	parent.add_child(c)
	c.position = Vector2(x,y)
	c.size = Vector2(w,h)
	return c

func deco(parent,x,y,w,h):
	var c = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return place(parent,c,x,y,w,h)

func art_texture(id):
	if not art.has(id):
		var path = "res://art/"+id+".png"
		# Also support Play.cmd on a fresh checkout before editor import.
		if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import"):
			art[id] = load(path)
		else:
			var img = Image.load_from_file(path)
			img.generate_mipmaps()
			art[id] = ImageTexture.create_from_image(img)
	return art[id]

func background(parent,id):
	var c = TextureRect.new()
	c.texture = art_texture(id)
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return place(parent,c,0,0,1440,900)

func outline(s,m,cut):
	var w = s.x-m
	var h = s.y-m
	return PackedVector2Array([Vector2(m+cut,m),Vector2(w-cut,m),Vector2(w,m+cut),Vector2(w,h-cut),
		Vector2(w-cut,h),Vector2(m+cut,h),Vector2(m,h-cut),Vector2(m,m+cut),Vector2(m+cut,m)])

func frame(c,kind,rich=false):
	var s = c.size
	var cut = 10 if rich else 5
	var pts = outline(s,2,cut)
	var uv = PackedVector2Array()
	for p in pts: uv.append(p/s)
	c.draw_polyline(pts,Color("07070ad0"),5,true)
	c.draw_polygon(pts,[Color.WHITE],uv,surfaces[kind])
	c.draw_polyline(pts,EDGE if kind in ["hover","gold"] else BRASS,1.3,true)
	c.draw_polyline(outline(s,5,cut-2),Color("745335") if kind=="gold" else Color("70553b"),.85,true)
	if rich:
		for d in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var o = (Vector2.ONE-d)*s*.5
			for turn in [false,true]:
				var stroke = PackedVector2Array()
				for p in [Vector2(5,20),Vector2(9,12),Vector2(17,9),Vector2(25,2),Vector2(29,5),Vector2(58,5)]:
					stroke.append(o+d*(Vector2(p.y,p.x) if turn else p))
				c.draw_polyline(stroke,BRASS,1,true)
			c.draw_circle(o+d*9,2,EDGE,true,-1,true)

func panel(parent,x,y,w,h,rich=true):
	var c = place(parent,Control.new(),x,y,w,h)
	c.draw.connect(frame.bind(c,"panel",rich))
	return c

func text(parent,txt,x,y,w,fs=18,color=PALE,h=32,heading=false,center=false):
	var c = Label.new()
	c.add_theme_font_override("font",serif if heading else body)
	c.add_theme_font_size_override("font_size",fs)
	c.add_theme_color_override("font_color",Color(color))
	c.clip_text = true
	c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center: c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.text = txt
	return place(parent,c,x,y,w,h)

func prose(parent,txt,x,y,w,h,fs=17,color=MUTED):
	var c = text(parent,txt,x,y,w,fs,color,h)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return c

func rule(parent,x,y,w):
	var c = deco(parent,x,y,w,2)
	c.draw.connect(func():
		c.draw_line(Vector2.ZERO,Vector2(w,0),Color("6b5238"))
		c.draw_line(Vector2.DOWN,Vector2(w,1),Color("0a0908")))

func bar(parent,x,y,w,amount,color=GOLD):
	var c = deco(parent,x,y,w,9)
	c.draw.connect(func():
		c.draw_rect(Rect2(0,0,w,9),Color("08080b"))
		c.draw_rect(Rect2(0,0,w,9),Color("81644c"),false)
		var width = (w-4)*clampf(amount,0,1)
		c.draw_rect(Rect2(2,2,width,5),Color(color))
		c.draw_rect(Rect2(2,5,width,2),Color("3c221646")))

func icon(parent,id,x,y,width,dark=false):
	var c = TextureRect.new()
	c.texture = Glyphs.get_icon(id,dark)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return place(parent,c,x,y,width,width)

func button(parent,txt,x,y,w,h,fn,kind="button",symbol="",fs=18):
	var c = Button.new()
	c.pressed.connect(fn)
	c.focus_mode = Control.FOCUS_NONE
	c.clip_text = true
	c.text = txt
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","pressed","hover","disabled","focus","hover_pressed"]:
		c.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		c.add_theme_color_override("font_"+state+"_color",Color.TRANSPARENT)
	c.add_theme_color_override("font_color",Color.TRANSPARENT)
	c.draw.connect(func():
		var design = kind
		if c.is_pressed(): design = "plum" if kind != "gold" else "gold"
		elif c.is_hovered() and kind != "gold": design = "hover"
		frame(c,design)
		if c.is_hovered(): c.draw_polyline(outline(c.size,3,5),EDGE,1.5,true))
	place(parent,c,x,y,w,h)
	var pad = 0
	if symbol:
		var side = mini(26,h-18)
		icon(c,symbol,12 if txt else (w-side)/2.0,(h-side)/2.0,side,kind=="gold")
		pad = side+10
	if txt:
		text(c,txt,pad+5,0,w-pad-10,fs,"261711" if kind=="gold" else PALE,h,true,true)
	c.mouse_entered.connect(c.queue_redraw)
	c.mouse_exited.connect(c.queue_redraw)
	return c

func portrait(parent,index,x,y,w,selected=false):
	var sheet = art_texture(["portraits","founders","envoys","kin","visitors","descendants"][floori(index/4.0)])
	index %= 4
	var half = sheet.get_size()/2.0
	var region = Rect2(half*Vector2(index%2,floori(index/2.0))+Vector2(4,4),half-Vector2(8,8))
	return portrait_region(parent,sheet,region,x,y,w,selected)

func citizen(parent,family,x,y,w,selected=false):
	var sheet = art_texture("citizens")
	var cell = sheet.get_size()/Vector2(4,3)
	var pos = cell*Vector2(family.face%4,floori(family.face/4.0))
	return portrait_region(parent,sheet,Rect2(pos+Vector2(4,4),cell-Vector2(8,8)),x,y,w,selected)

func portrait_region(parent,sheet,region,x,y,w,selected):
	var c = deco(parent,x,y,w,w)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(func():
		var shape = outline(c.size,2,6)
		var uv = PackedVector2Array()
		for p in shape: uv.append((region.position+region.size*p/w)/sheet.get_size())
		c.draw_polygon(shape,[Color.WHITE],uv,sheet)
		c.draw_polyline(shape,Color("140e0b"),4,true)
		c.draw_polyline(shape,EDGE if selected else BRASS,2 if selected else 1,true)
		for p in [Vector2(6,6),Vector2(w-6,6),Vector2(w-6,w-6),Vector2(6,w-6)]:
			c.draw_circle(p,1.6,EDGE,true,-1,true))
	return c

func likeness(parent,s,id,x,y,w,selected=false):
	var p = s.dynasty.people[id]
	var age = p.get("died",s.season)-p.birth
	var face
	if age<72:
		var sheet = art_texture("childhood")
		var cell = sheet.get_size()/Vector2(6,3)
		var col = preload("../dynasty/lineage.gd").DESCENDANTS.find(p.portrait)
		var pos = cell*Vector2(maxi(0,col),clampi(floori(age/24.0),0,2))
		face = portrait_region(parent,sheet,Rect2(pos+Vector2(5,5),cell-Vector2(10,10)),x,y,w,selected)
	else: face = portrait(parent,p.portrait,x,y,w,selected)
	if p.has("died"):
		face.modulate = Color("9997aa")
		var ribbon = deco(face,0,0,w,w)
		ribbon.draw.connect(func():
			ribbon.draw_line(Vector2(w*.59,w-3),Vector2(w-3,w*.59),Color("191622"),w*.10,true))
	return face

func arms(parent,data,x,y,w):
	var c = deco(parent,x,y,w,w)
	c.draw.connect(draw_arms.bind(c,data))
	return c

func draw_arms(c,data):
	var f = c.size.x/100.0
	c.draw_set_transform(Vector2.ZERO,0,Vector2(f,f))
	var shield = PackedVector2Array([Vector2(50,5),Vector2(83,15),Vector2(81,55),Vector2(75,70),Vector2(64,81),Vector2(50,91),Vector2(36,81),Vector2(25,70),Vector2(19,55),Vector2(17,15),Vector2(50,5)])
	var col = Color(data.field)
	c.draw_colored_polygon(shield,col)
	c.draw_colored_polygon([Vector2(50,5),Vector2(83,15),Vector2(81,55),Vector2(75,70),Vector2(64,81),Vector2(50,91)],Color("13091f44"))
	c.draw_polyline(shield,Color("130f13"),6,true)
	c.draw_polyline(shield,BRASS,3.8,true)
	c.draw_polyline(shield,EDGE,1.2,true)
	c.draw_texture_rect(Glyphs.get_icon(data.motif),Rect2(23,18,54,54),false)
	for sign_x in [-1,1]:
		for i in 8:
			var a = .35+i*.235
			var p = Vector2(50+sign_x*40*sin(a),44+46*cos(a))
			var v = Vector2(sign_x*cos(a),-sin(a))
			var n = Vector2(sign_x*sin(a),cos(a))
			c.draw_colored_polygon([p-v*8,p+n*4,p+v*9+n*5,p+v*4-n],BRASS)
			c.draw_line(p-v*8,p+v*8+n*4,EDGE,1.2,true)
	c.draw_set_transform(Vector2.ZERO)
