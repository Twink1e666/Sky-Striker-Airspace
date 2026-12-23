extends RefCounted

# Local game menu. No browser, credentials or network requests.
const HOSTS=preload("res://art/twins/hosts.png")
const WALL=preload("res://art/twins/wall.png")
const CHANNEL=preload("res://art/twins/channel.png")
const PINK_HOST=preload("res://art/twins/kisikil.png")
const BLUE_HOST=preload("res://art/twins/lilla.png")
const LOGO=Rect2(18,983,1206,271)
const PINK=Color("ff518f")
const SKY=Color("39c3f2")
const DEEP=Color("233e6d")
const INK=Color("211a3b")
const PAPER=Color.WHITE
const MENU=["home","shows","saved","recent","mail","welcome"]
const TABS=["home","shows","saved","recent","mail"]
const TITLES=["频道首页","支线节目","我的收藏","观看记录","频道信箱"]
const RAIL=["home","shows","mail","saved","recent"]
const ENTER=Rect2(785,529,223,66)
const REMEMBER=Rect2(515,535,231,55)
const CLOSE=Rect2(1297,0,143,37)
const PLAYER=Rect2(121,246,664,343)
const STAR=Rect2(124,546,55,43)
const MORE=Rect2(1220,608,182,45)
const SEARCH=Rect2(1360,37,80,64)
const QUERY=Rect2(378,50,943,41)
const PLAY=Rect2(866,448,282,63)
const FAV=Rect2(1161,448,65,63)
# Stable IDs are shared by history, favorites and the future stage launchers.
const PROGRAMS={
	"duel":["今天谁当频道主？","双子对决","猜拳都分不出胜负，只好在空中一决高下了！",CHANNEL,Rect2(140,370,630,325)],
	"versus":["羊角大作战","双人挑战","规则只有一条，谁先笑谁就输。",CHANNEL,Rect2(135,865,320,206)],
	"midnight":["午夜的直播事故","午夜档","回放里多出来的那张脸，你也看见了吗？",CHANNEL,Rect2(472,865,316,206)],
	"shark":["鲨鱼出没注意！","突发事件","鲨鱼跑出画面了！快帮璃拉抓住它。",CHANNEL,Rect2(808,865,316,206)],
	"chart":["榜首争夺战","人气榜","有人抢走了第一名，双子决定亲自上场。",preload("res://art/twins/chart.png"),Rect2(10,74,1180,687)],
	"cipher":["怪盗的预告信","深夜来信","一封没有署名的信，约定午夜十二点见。",preload("res://art/twins/cipher.png"),Rect2(0,0,1200,644)],
	"treats":["不给糖就捣蛋","万圣特辑","南瓜灯亮起之前，找回不翼而飞的糖果。",preload("res://art/twins/treats.png"),Rect2(0,22,1200,673)],
	"heart":["巧克力快递","节日特辑","这份特别订单，必须赶在巧克力融化前送达。",preload("res://art/twins/heart.png"),Rect2(0,30,1200,664)],
	"pink":["姬丝基勒的挑战书","个人直播","我来出题，你来破关。准备好了吗？",PINK_HOST,Rect2(0,18,1200,669)],
	"blue":["璃拉和她的搭档","个人直播","别被它的牙吓到，它只想和你玩。",BLUE_HOST,Rect2(0,16,1200,675)]
}
var ui
var page=""
var back=[]
var forward=[]
var saved=[]
var recent=[]
var skip=false
var profile="user://twin_channel.cfg"
var loaded=false
var launchers={}
var active_menu=false
var search_box:LineEdit
var highlight=0
var styles={}
var toast=""
var expiry=0.
var bubble_font=SystemFont.new()
var script_font
var gate

func _init(host):
	ui=host
	script_font=preload("res://twin_script.gd").new(host)
	gate=preload("res://twin_gate.gd").new(self)
	bubble_font.font_names=PackedStringArray(["Arial Rounded MT Bold","Arial Black","Arial"])
	bubble_font.font_weight=900

func register_stage(id:String,launch:Callable):
	assert(PROGRAMS.has(id))
	launchers[id]=launch

func available(id):
	return launchers.has(id) and launchers[id].is_valid()

func load_profile():
	if loaded: return
	loaded=true
	var cfg=ConfigFile.new()
	if cfg.load(profile)!=OK: return
	skip=cfg.get_value("channel","skip",false)==true
	for key in ["saved","recent"]:
		var items=cfg.get_value("channel",key,[])
		if items is Array:
			for id in items:
				if PROGRAMS.has(id) and id not in get(key): get(key).append(id)

func persist():
	var cfg=ConfigFile.new()
	cfg.set_value("channel","skip",skip)
	cfg.set_value("channel","saved",saved)
	cfg.set_value("channel","recent",recent)
	if cfg.save(profile)!=OK: notify("当前记录仅在本次游戏中有效")

func notify(s):
	toast=s
	expiry=ui.real_t+1.45

func open():
	load_profile()
	back.clear()
	forward.clear()
	highlight=0
	ui.screen="twins"
	show_page("home" if skip else "welcome")

func close():
	gate.leave()
	hide_search()
	active_menu=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	ui.screen="ready"

func show_page(id):
	gate.leave()
	active_menu=false
	hide_search()
	page=id
	expiry=0.
	if id=="secret": gate.enter()
	if PROGRAMS.has(id):
		recent.erase(id)
		recent.push_front(id)
		persist()
	if id=="search":
		make_search()
		search_box.show()
		search_box.grab_focus()
		search_box.select_all()

func go(id):
	active_menu=false
	if id==page: return
	back.append(page)
	if back.size()>32: back.pop_front()
	forward.clear()
	show_page(id)

func previous():
	if back.is_empty():
		close()
		return
	forward.append(page)
	show_page(back.pop_back())

func toggle_star(id):
	if saved.has(id):
		saved.erase(id)
		notify("已取消收藏")
	else:
		saved.push_front(id)
		notify("已加入我的收藏")
	persist()

func hide_search():
	if search_box:
		search_box.release_focus()
		search_box.hide()

func make_search():
	if search_box: return
	search_box=LineEdit.new()
	search_box.name="TwinSearch"
	search_box.position=QUERY.position
	search_box.size=QUERY.size
	search_box.placeholder_text="◇   ∴   △   ∞   ◇"
	search_box.max_length=28
	search_box.clear_button_enabled=true
	search_box.add_theme_font_override("font",ui.font)
	search_box.add_theme_font_size_override("font_size",20)
	search_box.add_theme_color_override("font_color",INK)
	search_box.add_theme_color_override("font_placeholder_color",Color("75748e"))
	search_box.add_theme_color_override("caret_color",PINK)
	search_box.add_theme_color_override("clear_button_color",INK)
	var style=skin(PAPER,16).duplicate()
	style.content_margin_left=16
	style.content_margin_right=14
	search_box.add_theme_stylebox_override("normal",style)
	search_box.add_theme_stylebox_override("focus",style)
	ui.add_child(search_box)
	search_box.text_submitted.connect(search_first)

func search_first(_text):
	var ids=listing()
	if not ids.is_empty(): go(ids.front())

func listing():
	match page:
		"saved": return saved
		"recent": return recent
		"search":
			var query=search_box.text.strip_edges().to_lower()
			if query.is_empty(): return PROGRAMS.keys()
			return PROGRAMS.keys().filter(func(id):return query in (PROGRAMS[id][0]+PROGRAMS[id][1]+id).to_lower())
	return PROGRAMS.keys()

func nav_rect(i): return Rect2(329+i*199,37,182,64)
func rail_rect(i): return Rect2(5,110+i*78,68,71)
func menu_rect(i): return Rect2(76,104+i*59,232,59)
func tile(i): return Rect2(119+258*(i%5),285+215*floori(i/5.),244,188)
func thumbnail_rect(i): return Rect2(119+258*i,656,244,145)
func recommended():
	var ids=PROGRAMS.keys()
	if page=="home":
		ids.erase(ids[highlight])
		return ids.slice(0,5)
	ids.erase(page)
	return ids.slice(0,5)

func target(p):
	if page=="secret": return gate.target(p)
	if CLOSE.has_point(p): return "close"
	if Rect2(85,0,42,37).has_point(p): return "previous"
	if Rect2(128,0,41,37).has_point(p) and forward: return "forward"
	if Rect2(1155,0,51,37).has_point(p): return "reload"
	if Rect2(0,37,77,64).has_point(p): return "menu"
	if active_menu:
		for i in MENU.size():
			if menu_rect(i).has_point(p): return MENU[i]
		return "dismiss"
	if SEARCH.has_point(p): return "previous" if page=="search" else "search"
	if Rect2(78,37,232,64).has_point(p): return "home"
	for i in TABS.size():
		if page!="search" and nav_rect(i).has_point(p): return TABS[i]
		if rail_rect(i).has_point(p): return RAIL[i]
	if Rect2(0,507,76,86).has_point(p): return "secret"
	if Rect2(0,739,76,71).has_point(p): return "close"
	if page=="welcome":
		if ENTER.has_point(p): return "home"
		if REMEMBER.has_point(p): return "skip"
	elif page=="home" or PROGRAMS.has(page):
		if MORE.has_point(p): return "shows"
		for i in 5:
			if thumbnail_rect(i).has_point(p): return recommended()[i]
		if page=="home":
			if STAR.has_point(p): return "star"
			if Rect2(235,546,50,43).has_point(p): return "next"
			if PLAYER.has_point(p): return PROGRAMS.keys()[highlight]
			if p.distance_to(Vector2(191,174))<59: return "blue"
			if p.distance_to(Vector2(337,174))<59: return "pink"
		else:
			if FAV.has_point(p): return "star"
			if PLAY.has_point(p) and available(page): return "play"
			if Rect2(121,177,142,49).has_point(p): return "previous"
	elif page=="mail":
		if Rect2(564,530,398,66).has_point(p): return "shows"
	else:
		var ids=listing()
		for i in ids.size():
			if tile(i).has_point(p): return ids[i]
		if not ids and Rect2(614,476,280,59).has_point(p): return "shows"
	return ""

func activate(action):
	match action:
		"": return
		"close": close()
		"submit": gate.submit()
		"previous": previous()
		"forward":
			if forward:
				back.append(page)
				show_page(forward.pop_back())
		"reload":
			highlight=0
			if page=="search": search_box.clear()
			show_page(page)
		"menu","dismiss":
			active_menu=not active_menu
			if search_box: search_box.visible=page=="search" and not active_menu
		"skip":
			skip=not skip
			persist()
		"star":
			toggle_star(PROGRAMS.keys()[highlight] if page=="home" else page)
		"next":
			highlight=(highlight+1)%PROGRAMS.size()
		"play":
			if available(page):
				var launch=launchers[page]
				close()
				launch.call()
		_: go(action)

func input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: activate(target(event.position))
		elif event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_XBUTTON1]: previous()
		elif event.button_index==MOUSE_BUTTON_XBUTTON2: activate("forward")
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key=event.keycode
	if key==KEY_ESCAPE:
		if active_menu: activate("dismiss")
		elif page in ["welcome","home"]: close()
		else: previous()
		return
	if page=="secret":
		if not gate.field.has_focus() and key in [KEY_ENTER,KEY_KP_ENTER]: gate.submit()
		return
	if page=="search" and search_box.has_focus(): return
	if key==KEY_BACKSPACE: previous()
	elif key==KEY_F5: activate("reload")
	elif key in [KEY_ENTER,KEY_KP_ENTER]:
		if active_menu: activate("dismiss")
		elif page=="welcome": go("home")
		elif page=="home": go(PROGRAMS.keys()[highlight])
		elif PROGRAMS.has(page): activate("play")
		elif page=="mail": go("shows")
		elif not listing().is_empty(): go(listing().front())
	elif key in [KEY_LEFT,KEY_RIGHT] and page=="home":
		highlight=posmod(highlight+(1 if key==KEY_RIGHT else -1),PROGRAMS.size())
	elif key in [KEY_M,KEY_N]: ui.home_key(key)

# Drawing in the same 1440 x 810 coordinates as the rest of the lobby.
func skin(c,r):
	var key=[c,r]
	if not styles.has(key):
		var s=StyleBoxFlat.new()
		s.bg_color=c
		s.set_corner_radius_all(r)
		s.corner_detail=12
		styles[key]=s
	return styles[key]

func rect(x,y,w,h,c,r=0):
	if r: ui.draw_style_box(skin(c,r),Rect2(x,y,w,h))
	else: ui.box(x,y,w,h,c)

func txt(x,y,s,size=18,c=INK):
	if ui.screen=="twins": script_font.write(x,y,s,size,c)
	else: ui.label(x,y,s,size,c)

func center(x,y,s,size=18,c=INK,w=360):
	script_font.write(x,y,s,size,c,true,w)

func bold(x,y,s,size,c):
	if ui.screen=="twins":
		script_font.write(x,y,s,size,c)
		return
	ui.draw_string(bubble_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func shape(points,c,width=4.):
	var a=PackedVector2Array()
	for i in range(0,points.size(),2): a.append(Vector2(points[i],points[i+1]))
	ui.draw_polyline(a,c,width,true)

func star(x,y,r,c,n=5,depth=.5):
	var pts=PackedVector2Array()
	for i in n*2:
		pts.append(Vector2(x,y)+Vector2.UP.rotated(PI*i/n)*r*(depth if i%2 else 1.))
	ui.draw_colored_polygon(pts,c)

func photo(tex,source,area,tint=PAPER):
	ui.draw_texture_rect_region(tex,area,source,tint)

func cover(id,dest):
	var item=PROGRAMS[id]
	var src=item[4]
	var size=dest.size*minf(src.size.x/dest.size.x,src.size.y/dest.size.y)
	photo(item[3],Rect2(src.get_center()-size*.5,size),dest)

func sticker(at,source,ratio):
	if source==LOGO:
		script_font.wordmark(at,ratio)
		return
	var dest=Rect2(at,source.size*ratio)
	photo(HOSTS,source,Rect2(at+Vector2(1,7),dest.size),Color("23163955"))
	photo(HOSTS,source,dest)

func host(at,pink,ratio):
	# A stepped cut between the pointing fingers keeps the transparent sprites independent.
	var blocks=[Rect2(20,0,692,325),Rect2(20,325,655,219),Rect2(20,544,600,433)] if pink else [Rect2(714,0,520,325),Rect2(676,325,558,219),Rect2(624,544,610,433)]
	var base=Vector2(20,0) if pink else Vector2(624,0)
	for src in blocks:
		sticker(at+(src.position-base)*ratio,src,ratio)

func avatar(p,r,pink):
	var tex=PINK_HOST if pink else BLUE_HOST
	var pt=Vector2(598,302) if pink else Vector2(501,310)
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 72:
		var axis=Vector2.RIGHT.rotated(TAU*i/72.)
		points.append(p+axis*r)
		uv.append((pt+axis*310.)/1200.)
	ui.disc(p+Vector2(0,4),r+5,Color("31224b50"))
	ui.disc(p,r+5,PAPER)
	ui.draw_polygon(points,PackedColorArray([PAPER]),uv,tex)
	ui.ring(p,r,PINK if pink else SKY,2)

func promo(hot):
	var t=ui.real_t
	var edge=Color("ffe775") if hot else PAPER
	var card=ui.NEWS
	ui.draw_rect(card.grow(4),Color("241b4b"))
	ui.draw_rect(card.grow(2),edge)
	for i in 2:
		var verts=PackedVector2Array([Vector2(88,398),Vector2(333,398),Vector2(277,602),Vector2(88,602)] if not i else [Vector2(333,398),Vector2(512,398),Vector2(512,602),Vector2(277,602)])
		var uv=PackedVector2Array()
		for v in verts:
			var center_pt=Vector2(195,464) if not i else Vector2(413,459)
			var face=Vector2(589,301) if not i else Vector2(500,310)
			uv.append((face+(v-center_pt)*(3.24 if hot else 3.42))/1200.)
		ui.draw_polygon(verts,PackedColorArray([PAPER]),uv,BLUE_HOST if i else PINK_HOST)
	ui.ln(332,398,277,602,PAPER,5.)
	rect(88,589,424,46,Color("231747"))
	rect(88,589,424,3,PINK)
	rect(300,589,212,3,SKY)
	sticker(Vector2(131,506+sin(t*2)*2),LOGO,.28)
	rect(95,405,49,26,Color("251543"),6)
	bold(105,424,"F3",18,PAPER)
	for j in 4:
		var p=[Vector2(113,523),Vector2(314,433),Vector2(482,536),Vector2(459,564)][j]
		star(p.x,p.y,11+3*sin(t*4+j*4),edge,4,.32)
	txt(106,621,"直播双子",21,PAPER)
	txt(208,620,"支线频道",17,Color("ffabd7"))
	txt(384,620,"点击进入",17,edge)
	ui.arrow(482+(4 if hot else 0),612,1,edge)

func icon(id,x,y,c):
	ui.draw_set_transform(Vector2(x,y),0.)
	match id:
		"home":
			shape([-21,-3,0,-23,21,-3,14,-3,14,18,-14,18,-14,-3,-21,-3],c)
		"shows":
			star(0,0,28,c,10,.55)
			star(0,0,18,PAPER,10,.55)
		"mail":
			ui.draw_rect(Rect2(-21,-15,42,30),c,false,3.5,true)
			shape([-21,-15,0,4,21,-15],c,3.5)
			ui.ln(-20,14,-6,-2,c,3)
			ui.ln(20,14,6,-2,c,3)
		"saved":
			for i in 2: ui.draw_rect(Rect2(-20+i*23,-18,17,36),c,false,3.5,true)
		"recent":
			ui.ring(Vector2.ZERO,18,c,4,-2.88,2.39)
			shape([-20,-16,-18,-3,-6,-6],c)
			shape([0,-10,0,1,8,5],c,3)
		"close":
			shape([2,-17,-16,-17,-16,17,2,17],c)
			shape([-6,0,19,0,9,-10],c)
			ui.ln(19,0,9,10,c,4)
	ui.reset_view()

func toolbar(p):
	var welcome=page=="welcome"
	var blue=Color("61c9e8") if welcome else DEEP
	var hot=target(p)
	# Browser strip, navigation history and the local channel address.
	rect(0,0,1440,37,Color("dedfea"))
	for i in 3: ui.disc(Vector2(18+i*22,18),8,[Color("ff788e"),Color("b499e8"),Color("86e1ea")][i])
	for i in 2:
		rect(86+i*42,3,40,30,PAPER,3)
		ui.arrow(105+i*42,18,2*i-1,INK if i==0 or forward else Color("bdc2ce"))
	if hot in ["previous","forward"] and p.y<37: rect(86+(42 if hot=="forward" else 0),3,40,30,Color(SKY,.22))
	rect(180,4,195,33,PAPER,6)
	star(199,20,10,PINK)
	bold(217,25,"TwinTV",16,INK)
	rect(385,4,819,29,PAPER,5)
	ui.ring(Vector2(410,16),5,DEEP,2,PI,TAU)
	rect(403,16,14,10,DEEP,2)
	txt(432,25,"twin  /  "+page,15,DEEP)
	ui.ring(Vector2(1180,18),9,INK,2.5,-1.,4.35)
	ui.poly([1180,12,1187,14,1187,6],INK)
	txt(1315,25,"返回大厅",15,PINK if hot=="close" else DEEP)
	ui.ln(1400,12,1414,25,DEEP,2.5)
	ui.ln(1400,25,1414,12,DEEP,2.5)
	rect(0,37,1440,64,blue)
	if welcome: ui.poly([574,37,790,37,705,101,489,101],Color("ffffff20"))
	for i in 3: rect(20,55+i*12,38,5,PAPER,2)
	ui.disc(Vector2(109,69),18,INK)
	ui.poly([98,62,108,69,98,76],PAPER)
	ui.poly([120,62,110,69,120,76],PAPER)
	bold(138,79,"TVA",24,PAPER)
	star(229,68,13,Color("ffedaa"))
	bold(247,79,"TV",28,PAPER)
	if page!="search":
		for i in TABS.size():
			var r=nav_rect(i)
			var active=TABS[i]==page or (i==0 and welcome) or (i==1 and PROGRAMS.has(page))
			var x=r.get_center().x
			center(x,78,TITLES[i],21,Color("fff1ad") if hot==TABS[i] else PAPER,180)
			if active: rect(x-56,93,112,5,PAPER,3)
		ui.ring(Vector2(1392,65),14,PAPER,4)
		ui.ln(1402,76,1415,90,PAPER,5.)
	else: center(1401,77,"取消",18,PAPER,70)
	rect(76,101,1364,5,Color("241b4530"))
	rect(0,101,76,709,PAPER)
	rect(76,101,3,709,Color("201e5233"))
	for i in RAIL.size():
		var r=rail_rect(i)
		var id=RAIL[i]
		if hot==id: rect(6,r.position.y,64,69,Color("ffeeff"),9)
		if id==page: rect(0,r.position.y+9,4,53,PINK)
		icon(id,38,r.get_center().y,PINK if hot==id else Color("131327"))
	if hot=="secret": rect(3,508,70,83,Color("f5eefc"),5)
	for i in 16:
		rect(9+i*3.8,518,1.+i%3,11,INK)
		if i%3: rect(9+i*3.8,533,2,6,INK)
	ui.draw_rect(Rect2(9,552,58,26),SKY,false,2)
	center(38,571,"TWIN",14,DEEP,64)
	icon("close",39,772,PINK if hot=="close" else DEEP)
	if active_menu:
		rect(76,101,1364,709,Color("23243450"))
		rect(77,101,231,361,PAPER,6)
		for i in MENU.size():
			var y=menu_rect(i).position.y
			if hot==MENU[i]: rect(78,y,229,59,Color("ffe9f6"))
			txt(105,y+37,"访问设置" if MENU[i]=="welcome" else TITLES[i],19,DEEP)
			ui.arrow(277,y+29,1,PINK)

func backdrop(welcome):
	ui.draw_texture_rect(WALL,Rect2(76,101,1364,515),false)
	photo(WALL,Rect2(0,193,1420,215),Rect2(76,616,1364,194))
	if welcome:
		rect(76,101,1364,709,Color("fff0f57b"))
		for i in 5:
			var x=127+i*260
			rect(x,650,227,133,Color("403662b3"),8)
			ui.ring(Vector2(x+113,709),18,Color("90ddff"),9,PI,TAU)
			rect(x+84,708,59,42,Color("90ddff"),5)
		rect(76,617,1364,3,Color("ac75cd"))

func welcome_page(p):
	# The two halves of the host sheet flank a real guest pass.
	var bob=sin(ui.real_t*2.3)
	rect(176,286,1100,318,Color("4638648f"),10)
	rect(456,272,609,361,Color("17193446"),20)
	rect(448,260,609,361,Color("fefcff"),20)
	txt(518,313,"访客昵称",21)
	rect(511,329,489,66,Color("726689"),10)
	avatar(Vector2(553,362),20,false)
	txt(593,371,"空域访客",23,PAPER)
	txt(518,428,"访问频道",21)
	rect(511,441,489,66,Color("726689"),10)
	star(552,474,17,Color("ffe6a9"))
	txt(590,483,"直播双子   /   支线放送",23,PAPER)
	rect(518,545,33,33,Color("19a4db") if skip else PAPER,4)
	if skip: shape([524,560,531,568,546,552],PAPER,4)
	else: ui.draw_rect(Rect2(518,545,33,33),Color("2486c4"),false,3,true)
	txt(562,569,"下次直接进入",19,Color("098ccb") if REMEMBER.has_point(p) else INK)
	rect(785,534,223,66,Color("175489"),33)
	rect(785,529,223,66,Color("f45199") if ENTER.has_point(p) else Color("049adb"),33)
	center(882,571,"进入频道",25,PAPER)
	ui.arrow(971,562,1)
	sticker(Vector2(449,119+bob*2),LOGO,.51)
	host(Vector2(93,199+bob*3),true,.585)
	host(Vector2(993,306-bob*3),false,.524)
	# Comic speech tag.
	ui.draw_set_transform(Vector2(466,713),.065,Vector2(1,.54))
	ui.disc(Vector2.ZERO,113,INK)
	ui.disc(Vector2.ZERO,109,PAPER)
	ui.reset_view()
	ui.poly([392,674,364,625,432,667],INK)
	ui.poly([395,677,372,633,430,670],PAPER)
	center(465,724,"来玩吧！",27,PINK,204)

func banner():
	avatar(Vector2(191,174),54,false)
	avatar(Vector2(337,174),54,true)
	sticker(Vector2(447,116+1.8*sin(ui.real_t*2.2)),LOGO,.426)
	for i in 4:
		var at=[Vector2(270,151),Vector2(416,197),Vector2(1004,155),Vector2(973,212)][i]
		star(at.x,at.y,13+sin(ui.real_t*3+i)*3,PAPER,4,.33)

func bubble():
	var x=828
	rect(x-8,253,335,230,Color("37214d49"),34)
	rect(x-7,249,336,229,Color("f478b2"),34)
	rect(x,243,336,229,Color("68c6dd"),34)
	ui.poly([961,463,1008,501,1016,463],Color("68c6dd"))
	rect(x+9,252,318,211,PAPER,26)
	ui.poly([966,456,1002,486,1008,456],PAPER)
	var lines=["今天谁先上场呀？","等一下，我的鲨鱼呢…","双子最强！！","新节目的预告来啦！","快点收藏这一期吧！"]
	for i in 5:
		var col=Color("f45996") if i%2==0 else Color("1798c9")
		var y=288+37*i
		star(866,y-7,14,col,4,.57)
		ui.disc(Vector2(866,y-7),4.8,PAPER)
		txt(892,y,lines[i],19,col)
	# The pair of reaction stickers is a single irregular region of the supplied card.
	var edge=PackedVector2Array([Vector2(785,754),Vector2(798,730),Vector2(789,699),Vector2(802,681),
		Vector2(792,660),Vector2(801,647),Vector2(832,650),Vector2(848,664),Vector2(879,661),
		Vector2(896,645),Vector2(915,641),Vector2(922,657),Vector2(922,675),Vector2(939,694),
		Vector2(956,666),Vector2(979,649),Vector2(1000,645),Vector2(1034,647),Vector2(1041,636),
		Vector2(1053,640),Vector2(1056,651),Vector2(1069,663),Vector2(1062,674),Vector2(1070,700),
		Vector2(1065,728),Vector2(1053,744),Vector2(1040,761),Vector2(1023,777),Vector2(1006,776),
		Vector2(996,770),Vector2(972,765),Vector2(945,770),Vector2(923,771),Vector2(874,770),
		Vector2(855,781),Vector2(819,779),Vector2(793,770)])
	var coords=PackedVector2Array()
	var uv=PackedVector2Array()
	for v in edge:
		coords.append((v-Vector2(785,636))*.82+Vector2(878,480+sin(ui.real_t*2.6)*2))
		uv.append(v/1200.)
	ui.draw_polygon(coords,PackedColorArray([PAPER]),uv,CHANNEL)
	star(858,552,14,PAPER,4)
	star(1131,521,11,PAPER,4)

func player(p):
	var id=PROGRAMS.keys()[highlight]
	var on=available(id)
	var hot=PLAYER.has_point(p)
	ui.draw_rect(PLAYER.grow(6),PINK)
	ui.draw_rect(PLAYER.grow(3),Color("fff5b5") if hot else INK)
	cover(id,PLAYER)
	rect(121,246,664,46,Color("151027df"))
	rect(140,255,76,27,PINK,5)
	center(178,275,"可出击" if on else "预 告",16,PAPER,75)
	txt(232,277,PROGRAMS[id][0],21,PAPER)
	for i in 3: ui.disc(Vector2(763,261+8*i),2.5,PAPER)
	ui.disc(Vector2(453,414),40,Color("110b2b99"))
	ui.ring(Vector2(453,414),38,Color("ffeb99") if hot else PAPER,3.5)
	ui.poly([444,395,444,433,472,414],Color("ffeb99") if hot else PAPER)
	rect(121,540,664,49,Color("201735ed"))
	rect(124,540,657,5,Color("c4b0d2"))
	rect(124,540,457,5,Color("41ffe3"))
	ui.disc(Vector2(581,542),6,PINK)
	star(152,567,16,PAPER)
	star(152,567,11,Color("ffda53") if id in saved or STAR.has_point(p) else INK)
	ui.poly([190,556,190,578,207,567],PAPER)
	ui.poly([249,557,249,577,264,567],PAPER)
	rect(266,557,3,20,PAPER)
	txt(616,575,"节目详情",17,PAPER)
	ui.arrow(753,568,1)
	bubble()

func tiles(p):
	var ids=recommended()
	rect(76,610,1364,200,Color("fff6ff8f"))
	rect(76,608,1364,4,Color("eb37b6"))
	star(135,633,14,Color("e14191"))
	txt(159,641,"推荐节目",21)
	txt(275,640,"NEXT",15,Color("864584"))
	txt(1274,640,"全部节目",17,PINK if MORE.has_point(p) else INK)
	ui.arrow(1389,632,1,INK)
	for i in ids.size(): program_tile(ids[i],thumbnail_rect(i),p,true)

func program_tile(id,r,p,small):
	var item=PROGRAMS[id]
	var hot=r.has_point(p)
	var x=r.position.x
	var y=r.position.y-(4 if hot else 0)
	var h=110 if small else 132
	var w=r.size.x
	var c=SKY if (int(x)%4==1) else PINK
	rect(x-3,y-3,w+6,h+6,PAPER if hot else c)
	cover(id,Rect2(x,y,w,h))
	if hot:
		rect(x,y,w,h,Color("2119394a"))
		ui.disc(Vector2(x+w*.5,y+h*.5),26,Color("221532e1"))
		ui.poly([x+115,y+h*.5-12,x+115,y+h*.5+12,x+134,y+h*.5],PAPER)
	if id in saved: star(x+21,y+21,14,Color("ffdf48"))
	if not small:
		rect(x-3,y+h+3,w+6,59,PAPER,3)
		txt(x+8,y+h+53,item[1],15,Color("74608b"))
		txt(x+w-67,y+h+53,"可出击" if available(id) else "未开播",15,Color("1a8ab9") if available(id) else Color("cc417a"))
	center(x+w*.5,y+h+27,item[0],18,Color("bb1972") if hot else INK,w)

func catalogue(p):
	var ids=listing()
	rect(76,101,1364,709,Color("fff7fe59"))
	rect(103,239,1312,533,Color("fff7ffe4"),21)
	sticker(Vector2(116,121),LOGO,.346)
	txt(580,197,("搜索结果" if page=="search" else TITLES[TABS.find(page)])+"    /    %02d"%ids.size(),29,DEEP)
	for i in ids.size(): program_tile(ids[i],tile(i),p,false)
	if not ids:
		center(754,421,{"saved":"点击节目下方的星星，就能收藏预告啦！","recent":"还没看过节目，去频道逛逛吧！","search":"没找到节目，换个关键词试试吧。"}[page],23,INK,840)
		rect(614,476,280,59,SKY,29)
		center(754,513,"查看全部节目",20,PAPER)

func letter():
	rect(399,223,725,411,Color("53397066"),28)
	rect(392,214,725,411,PAPER,28)
	sticker(Vector2(518,145),LOGO,.4)
	center(756,333,"来自双子的邀请函",30,DEEP,580)
	center(756,398,"欢迎来到直播双子频道！",22,PINK,622)
	center(756,447,"特别节目会在这里开播，和主线进度分开。",20,INK,622)
	center(756,486,"先点亮星星，收藏你感兴趣的节目吧。",20,INK,622)
	rect(564,530,398,66,DEEP,33)
	center(763,572,"去看节目单",22,PAPER)
	host(Vector2(103,299),true,.47)
	host(Vector2(1072,319),false,.48)

func detail(p):
	var item=PROGRAMS[page]
	var on=available(page)
	rect(119,224,1160,349,Color("522e5755"),15)
	rect(112,215,1160,349,PAPER,15)
	rect(121,179,142,46,DEEP,9)
	ui.arrow(149,203,-1,PAPER)
	center(206,209,"返回",19,PAPER)
	var r=Rect2(133,236,622,307)
	ui.draw_rect(r.grow(3),PINK)
	cover(page,r)
	rect(807,260,130,34,Color("ffe3f0"),17)
	center(872,284,item[1],17,Color("bf1765"),129)
	txt(807,343,item[0],28,INK)
	txt(807,395,item[2],18,DEEP)
	rect(866,448,282,63,SKY if on else Color("e5e4f2"),31)
	center(1007,488,"进入关卡" if on else "未开播  ·  敬请期待",20,PAPER if on else Color("605978"))
	ui.disc(FAV.get_center(),31,DEEP)
	star(1193,479,21,Color("ffdf48") if page in saved or FAV.has_point(p) else PAPER)

func draw():
	var p=ui.get_local_mouse_position()
	var hot=target(p)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot and hot!="dismiss" else Input.CURSOR_ARROW)
	if page=="secret":
		gate.draw(p)
		return
	backdrop(page=="welcome")
	if page=="welcome": welcome_page(p)
	elif page=="home":
		banner()
		player(p)
		tiles(p)
	elif PROGRAMS.has(page):
		detail(p)
		tiles(p)
	elif page=="mail": letter()
	else: catalogue(p)
	toolbar(p)
	if expiry>ui.real_t:
		rect(589,123,333,53,DEEP,25)
		center(755,157,toast,19,PAPER)
