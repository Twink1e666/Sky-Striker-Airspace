extends "res://azalea_art.gd"

const PANEL=Color("0a192ef2")
const DIM=Color("a2bfd7")
var artwork={}
var art_tip=""
const FORMS_ART=[
	preload("res://art/raye.png"), preload("res://art/hayate.png"),
	preload("res://art/kagari.png"), preload("res://art/shizuku.png"), preload("res://art/kaina.png")]
const FACES=[Rect2(646,0,300,300),Rect2(626,102,302,302),Rect2(334,203,316,316),Rect2(489,106,289,289),Rect2(496,156,237,237)]
const SPELL_ART=[
	preload("res://art/engage.png"), preload("res://art/linkage.png"),
	preload("res://art/afterburners.png"), preload("res://art/jamming.png"),
	preload("res://art/vector.png"), preload("res://art/anchor.png"),
	preload("res://art/scissors.png"), preload("res://art/drones.png"),
	preload("res://art/boost.png"), preload("res://art/shark.png")]

const FACILITIES=preload("res://art/facilities.png")

func _ready():
	super()
	heading.font_names=PackedStringArray(["Bahnschrift","Arial"])
	heading.font_weight=750
	get_window().files_dropped.connect(drop_art)
	for id in Kit.CARDS.size():
		if id<10: artwork[id]=SPELL_ART[id]
		else:
			var tile=AtlasTexture.new()
			tile.atlas=FACILITIES
			tile.region=Rect2((id-10)*724+4,4,716,716)
			artwork[id]=tile
		var path=art_path(id)
		if FileAccess.file_exists(path):
			var img=Image.load_from_file(path)
			if img!=null and not img.is_empty(): artwork[id]=ImageTexture.create_from_image(img)

func art_path(id):
	return "user://spell_%02d.png"%id

func drop_position():
	return get_local_mouse_position()

func drop_art(files):
	if screen!="build" or files.is_empty(): return
	var id=-1
	for i in Kit.CARDS.size():
		if build_rect(i).has_point(drop_position()): id=i
	if id<0 or files.size()!=1:
		art_tip="请把一张图片拖到对应魔法上"
		return
	if files[0].get_extension().to_lower() not in ["jpg","jpeg","png","webp"]:
		art_tip="请选择 PNG、JPG 或 WebP 图片"
		return
	var img=Image.load_from_file(files[0])
	if img==null or img.is_empty():
		art_tip="无法读取这张图片"
		return
	var scale_down=minf(1,768.0/maxi(img.get_width(),img.get_height()))
	if scale_down<1:
		img.resize(maxi(1,roundi(scale_down*img.get_width())),maxi(1,roundi(scale_down*img.get_height())),Image.INTERPOLATE_LANCZOS)
	artwork[id]=ImageTexture.create_from_image(img)
	art_tip=Kit.CARDS[id]+" 的插图已保存" if img.save_png(art_path(id))==OK else "插图仅在本次运行中生效"

func paint_art(id,at,size_px):
	var tex=artwork[id]
	var extent=tex.get_size()
	var bounds=extent*size_px/maxf(extent.x,extent.y)
	draw_texture_rect(tex,Rect2(at-bounds/2,bounds),false)

func label(x,y,s,size=18,c=WHITE,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),str(s),align,w,size,c)

func mid(x,y,s,size=18,c=WHITE,w=320):
	label(x-w*0.5,y,s,size,c,w,HORIZONTAL_ALIGNMENT_CENTER)

func panel(x,y,w,h,c=PANEL,accent=Color.TRANSPARENT):
	poly([x+10,y,x+w,y,x+w,y+h-10,x+w-10,y+h,x,y+h,x,y+10],c)
	if accent.a>0:
		ln(x+10,y+1,x+w,y+1,accent,2)
		ln(x,y+10,x+10,y,accent,2)

func bar(x,y,w,h,k,c):
	box(x,y,w,h,Color("2c4157"))
	box(x,y,w*clampf(k,0,1),h,c)
	box(x,y,w*clampf(k,0,1),2,Color(WHITE,0.42))
	for j in range(1,10):
		box(x+j*w/10.0,y,2,h,Color("0b1b309c"))

const AVATAR=Rect2(32,14,101,94)


func roze_available(): return false

func lobby_art():
	backdrop(FORMS_ART[0],42,WHITE)

# The right-hand pilot in the supplied joint attack illustration is Roze.
const ROZE_PORTRAIT=preload("res://art/story/together.png")
const ROZE_FACE=Rect2(723,415,222,222)

func face_data(f):
	if roze and f==2: return [ZEKE_ART,Rect2(488,12,280,280)]
	if roze: return [ROZE_PORTRAIT,ROZE_FACE]
	return [FORMS_ART[f],FACES[f]]

func portrait(f,at,r,standard=false,custom=[]):
	var data=custom if custom else ([FORMS_ART[f],FACES[f]] if standard else face_data(f))
	var face=data[1]
	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	for j in 48:
		var unit=Vector2.RIGHT.rotated(j*TAU/48.0)
		points.append(at+unit*r)
		uvs.append((face.get_center()+unit*face.size*0.5)/data[0].get_size())
	draw_polygon(points,PackedColorArray([WHITE]),uvs,data[0])
	ring(at,r,Color("ff73b9") if custom else (Color(Kit.TINT[f]) if standard else frame_tint(f)),2)

const LIME=Color("d3ff14")
const MENU_ROWS=[Rect2(88,133,284,65),Rect2(88,214,284,40),Rect2(88,270,284,40),Rect2(88,326,284,40)]
const PROFILE=Rect2(34,16,455,87)
const SORTIE=Rect2(996,623,378,131)
const NEWS=Rect2(88,398,424,237)
const MISSION=Rect2(88,657,424,98)
const SIDE=Rect2(1311,19,85,75)
const DIFFICULTY_BUTTON=Rect2(927,20,371,74)
const HARD_TINT=Color("ff956b")
const EASY_TINT=Color("56f4cd")
const OPTIONS=[KEY_M,KEY_N,KEY_V]
var heading=SystemFont.new()
var selected=0
var drawer=false
var slide=0.0
var twins=preload("res://twin_channel.gd").new(self)
var preview_form=0

func _input(event):
	if screen=="twins":
		twins.input(event)
		return
	if screen!="ready" or preview:
		super(event)
		return
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var click=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	var p=event.position if event is InputEventMouse else get_local_mouse_position()
	if preview_form:
		if key in [KEY_N,KEY_M]:
			super(event)
			return
		if click or key:
			preview_form=0
			cutin_left=0
			audio.stop_intro()
		return
	if drawer:
		var back=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT
		if key in [KEY_TAB,KEY_ESCAPE] or (click and (p.x<914 or p.y<85)) or back:
			drawer=false
			return
		if click:
			for i in OPTIONS.size():
				if Rect2(951,123+i*67,442,55).has_point(p): key=OPTIONS[i]
		if key not in OPTIONS: return
		home_key(key)
		return
	if key in [KEY_TAB,KEY_ESCAPE] or (click and SIDE.has_point(p)):
		drawer=true
		audio.cue("select")
		return
	if key==KEY_F3 or (click and NEWS.has_point(event.position)):
		twins.open()
		return
	if key==KEY_F2:
		launch_azalea()
		return
	if checkpoint>=LESSONS.size() and key==KEY_H:
		launch_hamp()
		return
	if key in [KEY_UP,KEY_DOWN]:
		selected=posmod(selected+(-1 if key==KEY_UP else 1),4)
		return
	if event is InputEventMouseMotion or click:
		for i in 4:
			if MENU_ROWS[i].has_point(p):
				selected=i
				if click: choose_home(i)
				return
	if click:
		if SORTIE.has_point(p): choose_home(0)
		elif MISSION.has_point(p): screen="records"
		elif PROFILE.has_point(p): screen="build"
		return
	if key in MODES: preview_deploy(MODES.find(key)+1)
	elif key in [KEY_ENTER,KEY_KP_ENTER]: choose_home(selected)
	else:
		if key in [KEY_B,KEY_T]: selected=0
		super(event)

func choose_home(i):
	selected=0
	if i==3:
		train(0)
		return
	audio.cue("select")
	home_key([KEY_ENTER,KEY_B,KEY_T][i])

func home_key(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	super._input(e)

func preview_deploy(f):
	preview_form=f
	cutin_left=INTRO_LENGTH
	audio.play_intro(f)

func home_step(delta):
	if screen!="ready": return
	slide=move_toward(slide,1.0 if drawer else 0.0,delta*6)
	if preview_form:
		cutin_left=maxf(0,cutin_left-delta)
		if cutin_left==0: preview_form=0

func badge(f,at,r,c,alternate=false):
	var data=[ROZE_PORTRAIT,ROZE_FACE] if alternate else face_data(f)
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 6:
		var dir=Vector2.RIGHT.rotated(i*TAU/6)
		pts.append(at+dir*r)
		uv.append((data[1].get_center()+dir*data[1].size*.51)/data[0].get_size())
	draw_polygon(pts,PackedColorArray([WHITE]),uv,data[0])
	pts.append(pts[0])
	draw_polyline(pts,Color("07101f"),5,true)
	draw_polyline(pts,c,2,true)

func headline(x,y,msg,size,c=WHITE):
	draw_string(heading,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func arrow(x,y,d,c=WHITE):
	ln(x-d*7,y-9,x+d*3,y,c,3)
	ln(x+d*3,y,x-d*7,y+9,c,3)

func lobby_route(): return ["01","迎击入侵"]
func lobby_score(): return ""
func ace_world(): pass
func ace_hud(): pass

func draw_difficulty(p):
	var hot=DIFFICULTY_BUTTON.has_point(p) and not drawer
	var c=EASY_TINT if easy_mode else HARD_TINT
	panel(933,24,361,66,Color("142b49") if hot else Color("060f20"),c)
	poly([933,34,943,24,1023,24,1000,90,933,90],Color(c,.13))
	for j in 3:
		var x=947.+j*15.
		var y=54.-j*7.
		poly([x,y,x+10,y,x+4,71,x-6,71],c if not easy_mode or j==0 else Color(c,.23))
	label(1030,53,"选择难度",17,WHITE)
	headline(1030,74,"DIFFICULTY",12,ICE)
	headline(1144,70,"EASY" if easy_mode else "HARD",32,c)
	for j in 2:
		var x=1260+j*11
		arrow(x,58,1,c if hot else Color(c,.5+.42*j))
	if hot: ln(939,89,1284,89,c,2.)

func title_screen():
	if preview_form:
		deploy_intro()
		return
	lobby_art()
	var p=get_local_mouse_position()
	var cleared=checkpoint>=LESSONS.size()
	var current_route=lobby_route()
	for i in 106:
		var at=Vector2(fposmod(i*627.13+real_t*(4+i%5),1440),fposmod(i*174.1-real_t*(13+i%17),810))
		var k=.55+.37*sin(real_t*2+i)
		ln(at.x,at.y,at.x+1,at.y-3-i%4,Color("9388ff",k),1.9)
		if i%8==0: plasma(4,at,45,33,Color(ICE,k))
	for j in 4:
		var x=63+j*34
		ln(0,x,x,0,Color("bac9ef77"))
		ln(1440,810-x,1440-x,810,Color("bac9ef77"))
	# Deck profile and shared story / boss difficulty.
	panel(72,25,416,72,Color("00040ae8"),Color("93a9b5"))
	poly([85,26,343,26,331,59,85,59],Color("ccd3ea44"))
	var hot=AVATAR.has_point(p)
	var pink=Color("ff78bb")
	badge(0,Vector2(78,61),44,LIME if hot else (pink if roze_selected else ICE),roze_selected)
	if roze_available():
		disc(Vector2(111,82),13,PANEL)
		ring(Vector2(111,82),12,pink if roze_selected else ICE,1.6)
		for d in [-1,1]:
			ln(104,82-d*3,118,82-d*3,WHITE,1.5)
			ln(111+d*7,82-d*3,111+d*3,82-d*6,WHITE,1.5)
	var hint=("换为紧急脱离" if roze_selected else "换为露世支援") if roze_available() else "主线击败泽克解锁"
	label(143,51,hint if hot else ("支援  /  露世" if roze_selected else "支援  /  紧急脱离"),18,LIME if hot else (pink if roze_selected else WHITE))
	label(143,84,"卡组整备   /   B",16,LIME if PROFILE.has_point(p) else ICE)
	headline(364,69,"%02d / 12"%checkpoint,23,LIME)
	bar(363,78,95,4,checkpoint/12.,LIME)
	panel(919,16,477,82,Color("020510c6"))
	draw_difficulty(p)
	var icon=LIME if SIDE.has_point(p) else WHITE
	for i in 3: box(1337,36+i*11,33,4,icon)
	mid(1354,87,"菜单",15,icon,80)
	var hints=["主线游戏","训练场","BOSS 挑战","操作教程"]
	for i in 4:
		var r=MENU_ROWS[i]
		var active=selected==i
		var y=r.get_center().y
		if active:
			for j in range(7,0,-1): draw_rect(r.grow(j*2),Color(LIME,.026))
			draw_rect(r,LIME)
			for line in range(0,int(r.size.y),3): box(r.position.x,r.position.y+line,r.size.x,1,Color("38530022"))
			arrow(354,y,1,Color.BLACK)
		else: box(89,r.position.y+6,3,r.size.y-12,LIME)
		var c=Color.BLACK if active else WHITE
		headline(103,y+(19 if i==0 else 11),["DUEL","LAB","BOSS","GUIDE"][i],55 if i==0 else 32,c)
		label(246,y+7,hints[i],17,c)
		if active:
			var tip=["ENTER   章节" if cleared else "ENTER   训练","F1   自由训练","F2   选择对手","T   从头学习"][i]
			label(393,y+7,tip,17,ICE)
	twins.promo(NEWS.has_point(p) and not drawer)
	var tint=LIME if MISSION.has_point(p) else Color("baaeff")
	panel(88,657,424,98,Color("2d2260fa"),tint)
	headline(108,693,"RECORDS",25,tint)
	label(109,731,"成就与统计",19,WHITE)
	label(232,731,lobby_score(),18,tint)
	for i in 3:
		var q=Vector2(382+36*i,704)
		var c=[ICE,GOLD,MINT][i]
		draw_set_transform(q,PI*.25)
		draw_rect(Rect2(-16,-16,32,32),Color("161733"))
		draw_rect(Rect2(-16,-16,32,32),c,false,2,true)
		box(-6,-6,12,12,c)
	reset_view()
	# Chamfered launch tile with a layered chevron motif.
	for j in range(7,0,-1):
		panel(996-j*2,623-j*2,378+j*4,131+j*4,Color(LIME,.038+.017*sin(real_t*3)))
	panel(996,623,378,131,LIME)
	panel(1000,627,370,123,Color("031317"))
	for j in 5:
		var x=1286+j*18
		poly([x,631,x+9,631,x-35,689,x+9,747,x,747,x-44,689],Color("0b504f"))
	label(1022,662,"主线  /  "+current_route[0] if cleared else "飞行训练    /    %02d"%(checkpoint+1),20,LIME)
	label(1020,711,current_route[1] if cleared else LESSONS[checkpoint][0],32)
	headline(1024,737,"ENTER   /   LAUNCH",15,ICE)
	arrow(1334,688,1,LIME)
	if slide>0: settings_drawer()

func settings_drawer():
	var x=1440-526*smoothstep(0,1,slide)
	box(0,0,1440,810,Color("020716",.7*slide))
	draw_set_transform(Vector2(x,0))
	box(0,0,526,810,Color("081725fa"))
	for j in 270: box(0,j*3,526,1,Color("00000038"))
	label(37,65,"玩法 / 设置",25)
	label(384,62,"ESC  返回",17,ICE)
	for i in OPTIONS.size():
		var y=123+i*67
		var hot=Rect2(x+37,y,442,55).has_point(get_local_mouse_position())
		box(37,y,442,55,Color("2d5665") if hot else Color("183345"))
		box(37,y,4,55,LIME)
		label(58,y+35,["M     全部声音","N     背景音乐","V     首次换装特写"][i],19)
		if i<3: label(403,y+35,"开" if [not audio.muted,not audio.music_off,show_intros][i] else "关",18,LIME)
		arrow(458,y+27,1,ICE)
	label(37,377,"战斗操作",22)
	for i in 6:
		label(41,424+i*46,["鼠标瞄准    /    本体每斩发射红色刀波","近战左左右    瞬发重斩    /    左右左    回旋斩","E    前 0.5 秒全挡，雫空衰减更慢","空格    闪避 1.5 秒，飒天 0.9 秒","Q    1 – 4 换装，0 露世，5 泽克" if roze_selected else "Q    打开轮盘后按 1 – 4 换装，0 解甲","1 2 3    手牌      4    机载技      G    回收"][i],17,ICE)
	reset_view()

func _process(delta):
	super(delta)
	home_step(delta)
	var sortie=lesson<0 and screen in ["fight","pause"]
	audio.menu_step(screen,minf(delta,.05))
	audio.score_step(phase if sortie else 0,screen=="pause",minf(delta,0.05))
	position=Vector2(sin(real_t*151),cos(real_t*127))*shake*0.48 if screen=="fight" and menu=="" and cutin_left<=0 else Vector2.ZERO

func _draw():
	var now=real_t if screen in ["ready","build"] else (t+1.24-finale if screen=="win" else t)
	material.set_shader_parameter("clock",now)
	reset_view()
	if screen=="twins":
		twins.draw()
		return
	if screen!="ready" or preview: landscape(now)
	if screen=="ready":
		if preview:
			cast_pose(Vector2(456,393))
			panel(360,507,192,44,PANEL,GOLD)
			mid(455,537,"烈火再燃",23,GOLD)
		else: title_screen()
		return
	if screen=="collection":
		catalogue()
		return
	if screen=="reward":
		training_result()
		return
	if lesson>=0: range_world()
	elif arena==Arena.AZALEA: az_world()
	elif arena==Arena.ACE: ace_world()
	elif arena==Arena.ZEKE: zeke_world()
	elif arena in [Arena.LEGACY,Arena.HAMP]:
		heavy_unit(now)
		if screen in ["fight","pause"]:
			core_telegraph()
			if arena==Arena.HAMP and cd("vertical"): draw_columns()
	if cd("windup")>0 or cd("beam")>0:
		for lane in beam_lanes:
			draw_beam(lane)
	ornaments()
	payload.paint(self)
	fighter(now)
	ordnance()
	if focus:
		ring(pos,8,INK,3)
		ring(pos,8,WHITE,1.5)
	disc(pos,5.5,INK)
	disc(pos,3,WHITE)
	reticle()
	draw_set_transform(-position)
	if lesson>=0: range_hud()
	else: hud()
	if screen=="fight" and not menu and not cutin_left:
		if arena!=Arena.ZEKE or (not capture and special not in ["line","hook"]): combo_hud()
	if screen=="fight" and arena==Arena.ZEKE and capture: escape_prompt()
	elif screen=="fight" and arena==Arena.ZEKE and z_intro>0: arrival_scene()
	elif screen=="fight" and cutin_left>0: deploy_intro()
	elif screen=="fight" and menu!="": select_ui()
	match screen:
		"win","lose":
			if screen=="win" and finale<=0 and epilogue>0: rescue_scene()
			elif finale<=0: intro()
		"build": builder()
		"pause": guide()

const DEPLOY_RIG=preload("res://art/deploy/rig.png")
const CUTS={
	2:[preload("res://art/deploy/kagari1.webp"),preload("res://art/deploy/kagari2.webp"),preload("res://art/deploy/kagari3.webp")],
	3:[preload("res://art/deploy/shizuku1.webp"),preload("res://art/deploy/shizuku2.webp"),preload("res://art/deploy/shizuku3.webp")]
}

func backdrop(texture,mode_id,tint):
	material.set_shader_parameter("illustration",texture)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1440,0),Vector2(1440,810),Vector2(0,810)]),
		PackedColorArray([tint]),PackedVector2Array([Vector2(mode_id,0),Vector2(mode_id+1,0),Vector2(mode_id+1,1),Vector2(mode_id,1)]))

func deploy_intro():
	var f=preview_form if screen=="ready" else kit.form
	var c=frame_tint(f)
	var elapsed_intro=INTRO_LENGTH-cutin_left
	var a=elapsed_intro/INTRO_LENGTH
	var alpha=smoothstep(0,.07,a)*(1-smoothstep(.86,1,a))
	var frame=clampi(floori((elapsed_intro-.07)*27),0,35)
	material.set_shader_parameter("armor",f)
	material.set_shader_parameter("deploy_rig",DEPLOY_RIG)
	material.set_shader_parameter("deploy_frame",frame)
	material.set_shader_parameter("deploy_time",a)
	var tex=CUTS[f][floori(frame/12.0)] if CUTS.has(f) else FORMS_ART[f]
	backdrop(tex,40,Color(c,alpha))
	# Depth layers travel independently of the photographed armor.
	for i in 68:
		var d=Vector2.RIGHT.rotated(2.4*i+a*(.36 if f==3 else -.13))
		var progress=fposmod(i*.652+a*1.27,1.)
		var center=Vector2(716,354)+d*(183+580*progress)*Vector2(1.36,1)
		var opacity=alpha*sin(PI*progress)*(1.-smoothstep(510.,612.,center.y))
		draw_set_transform(center,d.angle()+(.7 if f==3 else 0.))
		if f==3:
			poly([-14,0,1,-3,11,0,2,3],Color(c,opacity))
		else: ln(-13,0,6+i%5*3,0,Color(c,opacity),1+i%3)
		if i%4==0: plasma(4,Vector2.ZERO,74,53,Color(c,opacity))
	reset_view()
	var open=smoothstep(.015,.16,a)*(1-smoothstep(.87,1,a))
	if open<.01: return
	draw_set_transform(Vector2(0,68*(1-open)))
	for j in 52:
		var w=415+j*3
		box(720-w,584+j*2,w*2,2,Color("07102a",open*(.45+.48*j/52.)))
		ln(720-w,584+j*2,720+w,584+j*2,Color(c,.08*open))
	var width=635*open
	ln(720-width,688,720+width,688,Color(c,open),4)
	plasma(4,Vector2(132+1176*smoothstep(.06,.61,a),687),472,63,Color(c,open))
	mid(720,616,"L I N K   /   0%d"%f,17,Color(c,open),580)
	mid(720,670,frame_name(f),40,Color(WHITE,open),560)
	mid(720,731,Kit.TRAIT[f]+"       4    "+Kit.CARDS[kit.mounts[f]],19,Color(ICE,open),870)
	mid(720,781,"单击跳过" if screen=="ready" else "单击跳过      V   关闭特写",14,Color(DIM,open),520)
	reset_view()

const ADVISORS=[preload("res://art/story/ciela.png"),preload("res://art/story/akas.png"),preload("res://art/story/himmel.png")]
const ADVISOR_FRAMES=[Rect2(351,0,524,370),Rect2(327,8,548,387),Rect2(393,0,474,335)]
const ZEKE_ART=preload("res://art/story/zeke.png")
const ROZE_ART=preload("res://art/story/duel.png")
const RESCUE_ART=preload("res://art/story/rescue.png")

const COMMS_COLORS=[Color("64deff"),Color("ed9aff"),MINT]

func council():
	var opacity=1.-smoothstep(460,530,pos.x)
	if opacity<=0: return
	var enter=smoothstep(0,.4,elapsed)*opacity
	var sx=814
	var y=184
	panel(sx-15,y-13,582,374,Color("08142c",enter*.91),Color(MINT,enter))
	headline(sx+6,y+23,"01   /   SKY STRIKER",20,Color(MINT,enter))
	label(sx+314,y+23,"三贤者   ·   空域训练中心",18,Color(WHITE,enter))
	for j in 3:
		var id=[1,0,2][j]
		var k=smoothstep(.09*j,.43+.09*j,elapsed)*opacity
		var x=sx+j*179+34*(1.-k)
		var tone=Color(COMMS_COLORS[id],k)
		var src=Vector2([310,284,332][id],0)
		story_panel(ADVISORS[id],x,200,224,246,28,src,3.05,k)
		ln(x+28,224,x,470,tone,2)
		ln(x,470,x+172,470,tone,2)
		mid(x+86,508,SAGES[id].get_slice("   ",1),21,tone,166)

func transmission():
	var line=TRANSMISSIONS[lesson]
	var id=line[0]
	var color=COMMS_COLORS[id]
	if lesson==0 and successes==0: council()
	var x=34-64*(1-smoothstep(0,.29,elapsed))
	var y=153
	# Keep the flight path clear when the pilot moves under the radio panel.
	if pos.y<300 and pos.x<760:
		if lesson==0 and successes==0: y=448
		else:
			x=696
			if lesson==11: y=191
	panel(x,y,709,95,Color("071326ee"),color)
	draw_texture_rect_region(ADVISORS[id],Rect2(x+6,y+5,121,85),ADVISOR_FRAMES[id])
	box(x+127,y+5,3,85,color)
	label(x+149,y+34,SAGES[id],20,color)
	label(x+149,y+72,line[1],17,WHITE)
	headline(x+548,y+32,"COMMS   0"+str(id+1),15,color)
	for j in 10:
		var v=3+13*abs(sin(t*6+j*1.3))
		box(x+643+j*5,y+26-v/2,3,v,color)

# Slanted panels use the original card illustrations at a uniform scale.
func story_panel(tex,x,w,y,h,skew,source,scale_px,alpha):
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	for p in [Vector2(skew,0),Vector2(w,0),Vector2(w-skew,h),Vector2(0,h)]:
		points.append(Vector2(x,y)+p)
		uv.append((source+p*scale_px)/tex.get_size())
	draw_polygon(points,PackedColorArray([Color(WHITE,alpha)]),uv,tex)

func arrival_scene():
	var u=ARRIVAL-z_intro
	var a=smoothstep(0,.22,u)*smoothstep(0,.4,z_intro)
	var pink=Color("ff4783",a)
	var ivory=Color(WHITE,a)
	box(0,0,1440,810,Color("06091a",a))
	var dx=195*(1.-smoothstep(0,.45,u))
	story_panel(ROZE_ART,-174-dx,888,80,639,168,Vector2(11+14*u,0),1.27,a)
	story_panel(ZEKE_ART,562+dx,1030,80,639,168,Vector2(18,6+18*u),1.12,a)
	ln(722,80,554,719,pink,3)
	for i in 15:
		var sx=fposmod(277*i+u*1100,1850)-320
		var sy=96+i*42
		ln(sx,sy,sx+180,sy,Color(WHITE,a*.21),1)
	ln(0,80,1440,80,pink,3)
	ln(0,719,1440,719,pink,3)
	headline(48,55,"WARNING    /    01      +      HOSTILE LINK",26,pink)
	label(1210,53,"单击  /  Enter 跳过",18,ivory)
	poly([0,512,670,512,624,686,0,686],Color("090819",.91*a))
	box(0,512,11,174,pink)
	headline(43,565,"Z E K E    /    01",34,pink)
	label(41,653,"闪刀姬 － 泽克",65,ivory)
	label(48,775,"零衣",23,pink)
	label(142,775,"是露世！她被锁在泽克里面了。",23,ivory)
	plasma(4,Vector2(713,144),860,95,Color(pink,a*.75))

func rescue_scene():
	var u=RESCUE_TIME-epilogue
	var a=smoothstep(0,.25,u)*smoothstep(0,.25,epilogue)
	box(0,0,1440,810,Color("060d1d"))
	story_panel(RESCUE_ART,513-8*u,962,0,810,168,Vector2.ZERO,1.22,a)
	ln(679-8*u,0,511-8*u,810,Color(MINT,a),3)
	label(76,407,"零衣救下了一名昏迷的人类少女。",26,Color(WHITE,a))
	box(76,683,354,3,NAVY)
	box(76,683,354*u/RESCUE_TIME,3,MINT)
	label(76,732,"单击  /  Enter  进入结算",17,DIM)

const INTERCEPTOR=preload("res://art/interceptor.png")
const VIOLET=Color("cf91ff")

func zeke_sprite(at,axis,style,tint,roll=0.,size=.245):
	var angle=axis.angle() if axis.x<0 else axis.angle()+PI
	var flip=1 if axis.x<0 else -1
	draw_set_transform(at,angle+roll*flip,Vector2(-flip*size,-size))
	# The emitter pair and the blade use different pivots to keep the waist stationary.
	var pivot=Vector2(534,341) if style==0 else Vector2(1368,344)
	var region=Rect2(0,0,855,887) if style==0 else Rect2(855,0,919,887)
	draw_texture_rect_region(INTERCEPTOR,Rect2(region.position-pivot,region.size),region,tint)
	reset_view()

func siege_telegraph():
	if special=="scissor":
		var k=1.-stage_time/.96
		for angle in [-.68,.68]:
			var v=Vector2.RIGHT.rotated(angle)
			var n=v.orthogonal()
			draw_line(scissor_point-v*340,scissor_point+v*340,Color(RED,.15+.18*k),52)
			for side in [-1,1]:
				var p=scissor_point+n*26*side
				draw_dashed_line(p-v*340,p+v*340,GOLD,2.,14.)
				var cursor=scissor_point+v*340*side*(1.-k)
				draw_line(cursor-n*27,cursor+n*27,WHITE,3.)
		ring(scissor_point,90-65*k,RED,3.)
		mid(scissor_point.x,scissor_point.y-68,"交叉斩",17,GOLD)
	if special in ["hook","line","claw","slice"]:
		var hook=special in ["hook","claw"]
		var radius=CLAW_RADIUS if hook else 38.
		var color=GOLD if hook else RED
		var normal=z_axis.orthogonal()*radius
		draw_line(boss,trace_end,Color(color,.19),radius*2)
		for side in [-1,1]:
			draw_dashed_line(boss+side*normal,trace_end+side*normal,color,2,15)
		var k=1.-stage_time/(.79 if hook else .54)
		if special=="claw": k=1.-stage_time/.21
		var point=boss.lerp(trace_end,clampf(k,0,1))
		draw_line(point-normal,point+normal,color,4)
		if hook:
			draw_set_transform(point,z_axis.angle())
			for side in [-1,1]:
				ln(-24,43*side,21,32*side,color,6)
				ln(21,32*side,30,13*side,WHITE,3)
			reset_view()
			if special=="claw": draw_line(boss,point,GOLD,8)
		else:
			draw_line(boss,trace_end,Color(WHITE,.7),2)
			if special=="slice": plasma(14,boss,193,187,RED)
	elif special=="withdraw":
		draw_dashed_line(boss,z_target,GOLD,2,16)
		ring(z_target,59,GOLD,3)
		for side in [-1,1]:
			var ray=z_target.direction_to(pos).rotated(side*.39)
			draw_line(z_target,z_target+ray*194,Color(MINT,.53),6)
	elif special=="orbit":
		for j in 4:
			var angle=stage_time*4+j*PI*.5
			ring(boss,102,VIOLET,3,angle,angle+.92)
			plasma(4,boss+Vector2.from_angle(angle)*102,51,47,VIOLET)
	if cd("execution"):
		var u=1.-cd("execution")/.31
		for side in [-1,1]:
			draw_set_transform(boss+z_axis*104,z_axis.angle()+side*(.7-u*.36))
			plasma(12,Vector2(51,0),256+u*287,98,Color(RED,1-u))
		reset_view()
	if capture:
		draw_line(boss,pos,GOLD,8)
		draw_line(boss,pos,WHITE,2)
		for j in 4:
			var angle=capture*3+j*PI*.5
			ring(pos,51+capture*21,GOLD,5,angle,angle+1.1)
			ring(pos,85,RED,3,angle,angle+capture/HOLD_TIME*1.52)

func escape_prompt():
	var x=clampf(pos.x,206,1234)
	var y=pos.y+(112 if pos.y<430 else -132)
	panel(x-188,y-40,376,82,PANEL,GOLD)
	mid(x,y-10,"处决倒计时   %.1f s   /   %d 伤害"%[capture,enemy_damage(HIGH)],18,RED,350)
	mid(x,y+18,"连按空格挣脱    %d / %d"%[taps,ESCAPE_TAPS],22,GOLD,350)
	bar(x-164,y+26,328,6,capture/HOLD_TIME,GOLD)

func zeke_world():
	if screen=="win":
		if finale>0:
			var u=1-finale/1.24
			zeke_sprite(boss+Vector2(0,125*u*u),z_axis,mode,Color(1,.56,.63,1-smoothstep(.25,.66,u)),u*.6)
			for i in 15:
				var v=clampf((u-i*.034)*2.6,0,1)
				if v>0 and v<1:
					var p=boss+Vector2.RIGHT.rotated(i*2.4)*v*(102+i*16)
					plasma(5,p,219*v,211*v,Color(VIOLET,1-v))
					plasma(4,p,295,176,Color(GOLD,1-v))
			plasma(4,boss,1111,590,Color(WHITE,sin(PI*u)))
		return
	var hue=RED if mode else Color("ff5688")
	for a in z_after:
		zeke_sprite(a.p,a.axis,a.style,Color(VIOLET,a.life*2.5))
	var broken=cd("broken")>0
	var roll=sin(t*4)*.04
	if z_slash>0: roll=-.86*(1.-z_slash/z_cut_time)
	if special=="scissor": roll=-1.14*(1.-stage_time/.96)
	if cd("scissor_snap"): roll=1.1*cd("scissor_snap")/.28
	if cd("salvo"): roll+=.17*(1 if z_barrel else -1)*cd("salvo")/.11
	if cd("z_cut"): roll=.68*cd("z_cut")/.25
	if special=="line": roll=-.88*(1-stage_time/.54)
	if special=="slice": roll=1.06*stage_time/.21
	if special=="hook": roll=-.63*(1-stage_time/.79)
	if special=="claw": roll=.47
	if cd("execution"): roll=1.16*cd("execution")/.31
	if capture: roll=-.95*(1.-capture/HOLD_TIME)
	if special=="withdraw": roll=.52
	if special=="orbit": roll=sin(stage_time*6.)*.31
	if broken: roll=.27
	var morph=cd("transforming")/.32
	var flash=sin(morph*PI)
	var scale_factor=.245*(1.-.22*flash)
	var at=boss-z_axis*(32.*cd("salvo")/.11+19.*cd("windup"))
	if special=="scissor":
		for side in [-1,1]:
			draw_set_transform(at,z_axis.angle()+side*(.3+stage_time*.93))
			plasma(12,Vector2(111,0),253,82,VIOLET)
		reset_view()
	if not broken: siege_telegraph()
	if z_intro>0:
		at+=Vector2(0,-610*pow(clampf(z_intro-.15,0,1),2))
		plasma(5,at,365,365,Color(VIOLET,z_intro*.42))
	if not broken:
		draw_set_transform(at,z_axis.angle())
		plasma(2,Vector2(-93,0),184,82,Color(VIOLET,.86))
		reset_view()
	var pose=1 if capture or cd("execution") or special in ["line","slice","scissor"] else mode
	zeke_sprite(at,z_axis,pose,Color("c8949e") if broken else WHITE,roll,scale_factor)
	if not broken and (cd("windup") or cd("beam")):
		var charge=clampf(1.-cd("windup")/(1.02-.09*phase),0.,1.)
		zeke_bits(at,z_axis,charge,1.-cd("beam")/.32 if cd("beam") else 0.)
	plasma(4,at,88+flash*488,70+flash*401,WHITE if cd("flash") else hue)
	if cd("salvo"): plasma(4,muzzle(z_axis,z_barrel),139,79,Color(hue,cd("salvo")*9))
	if broken:
		ring(at,89,GOLD,3,t,t+PI*1.5)
		mid(at.x,at.y-102,"失衡   %.1f"%cd("broken"),16,GOLD)
		return
	if z_slash>0 or cd("z_cut"):
		var release=cd("z_cut")>0
		draw_set_transform(boss,z_axis.angle())
		var sector=PackedVector2Array([Vector2.ZERO])
		for j in 41:
			sector.append(Vector2.RIGHT.rotated(lerpf(-CUT_HALF,CUT_HALF,j/40.))*CUT_RANGE)
		draw_colored_polygon(sector,Color(RED,.21))
		for side in [-1,1]:
			draw_line(Vector2.ZERO,Vector2.RIGHT.rotated(side*CUT_HALF)*CUT_RANGE,RED,2.5)
		ring(Vector2.ZERO,CUT_RANGE,RED,3,-CUT_HALF,CUT_HALF)
		if release:
			plasma(14,Vector2(110,0),391,489,Color(RED,cd("z_cut")*4))
			plasma(12,Vector2(115,0),345,162,WHITE)
		else: ring(Vector2.ZERO,CUT_RANGE*(1.-z_slash/z_cut_time),GOLD,3,-CUT_HALF,CUT_HALF)
		reset_view()
	if cd("windup"): plasma(4,boss+z_axis*47,135,90,VIOLET)
	for ray in z_lasers:
		if cd("windup"):
			draw_line(boss,zeke_line(ray),Color(VIOLET,.27),36)
			draw_dashed_line(boss,zeke_line(ray),VIOLET,3.,14)
		elif cd("beam"):
			draw_set_transform(boss,ray.angle())
			plasma(3,Vector2(910,0),1820,63,VIOLET)
			ln(0,0,1820,0,WHITE,5)
			reset_view()

func reticle():
	if cursor_at==null or screen!="fight" or menu or cutin_left: return
	var c=Color("ff5267") if kit.form==0 else frame_tint(kit.form)
	var locked=cd("swing")>0
	var axis=swing_axis if locked else aim()
	var front=pos+axis*97
	for side in [-1,1]:
		var wing=front-axis*9+axis.orthogonal()*side*6
		draw_line(front,wing,INK,5,true)
		draw_line(front,wing,c,2.5,true)
	var at=cursor_at-position
	for i in 4:
		var start=PI*.5*i+.21
		ring(at,15,INK,4,start,start+1.12)
		ring(at,15,WHITE if not can_finish() else GOLD,2,start,start+1.12)
	disc(at,3,c)

func front_hud():
	if arena!=Arena.SWARM: return
	var shift_down=pos.x>985 and pos.y<233
	if shift_down: draw_set_transform(Vector2(0,505))
	panel(1044,81,370,74,PANEL,RED)
	if wave_pause>0 and wave_index==SECTOR-1:
		reset_view()
		panel(487,336,466,96,PANEL,MINT)
		mid(720,378,"外环肃清    /    机甲整备",24,MINT,448)
		mid(720,409,"下一战    两翼夹击   ·   生命补给 +150",17,WHITE,448)
		if shift_down: draw_set_transform(Vector2(0,505))
	label(1060,111,("外环拦截" if wave_index<SECTOR else "两翼夹击")+"   /   第 %d 波  ·  共 %d 波"%[1+wave_index%SECTOR,SECTOR],20)
	label(1060,140,"剩余 %02d    /    "%wave_alive+("后续梯队 × %d   %.1f s"%[reserve,deployment] if reserve else "Ctrl 慢移 · 擦弹补给"),16,ICE)
	if shift_down: reset_view()
	panel(284,738,872,48,PANEL,RED)
	label(306,770,"防卫战   /   0%d    —    02"%(1+floori(float(wave_index)/SECTOR)),18)
	var span=584./WAVES.size()
	for i in WAVES.size():
		var v=1. if i<wave_index else (1.-float(wave_alive)/WAVES[i] if i==wave_index else 0.)
		box(555+span*i,758,(span-6),9,NAVY)
		box(555+span*i,758,(span-6)*v,9,MINT)

func combo_hud():
	var tags=[]
	if can_finish(): tags.append(["右键  瞬发重斩",GOLD,cd("chain")/.93])
	elif cd("combo_label"): tags.append([combo_name,WHITE,cd("combo_label")/.65])
	if cd("riposte"): tags.append(["反击  +65%" if cd("perfect_guard") else "反击  +40%",GOLD,cd("riposte")/COUNTER_TIME])
	if cd("slip"): tags.append(["追击  +20%",MINT,cd("slip")/PERFECT_SLIP])
	var x=clampf(pos.x,73,1367)
	var side=-1 if pos.y>560 else 1
	for i in tags.size():
		var y=pos.y+side*(116+i*27)
		box(x-65,y-11,130,24,Color("040b19e6"))
		box(x-65,y+11,130*tags[i][2],2,tags[i][1])
		mid(x,y+6,tags[i][0],15,tags[i][1],130)

func core_telegraph():
	# Brackets mark the same vertical band used for melee and projectile hits.
	if cd("rush_warn") or cd("rush"):
		var y=rush_y
		box(0,y-64,1160,128,Color("a618ad45"))
		for side in [-1,1]: ln(0,y+64*side,1160,y+64*side,Color("ff6ff9"),3)
		if cd("rush_warn"):
			panel(526,y-20,348,40,PANEL,Color("ff78ff"))
			mid(700,y+6,"突袭   /   纵向闪避     %.1f"%cd("rush_warn"),20)
	if plating>0:
		bar(boss.x-97,boss.y-115,148,7,plating/1300.0,FLOW)
	var exposed=cd("broken")>0
	var c=GOLD if exposed else (ICE if cd("armor")>0 else WHITE)
	var h=HULL_HALF_HEIGHT if exposed else CORE_HALF_HEIGHT
	for sign_y in [-1,1]:
		var mark=boss+Vector2(-96,sign_y*h)
		var pts=PackedVector2Array([mark+Vector2(0,-sign_y*15),mark,mark+Vector2(28,0)])
		draw_polyline(pts,INK,6,true)
		draw_polyline(pts,c,3,true)
	if cd("counter")>0 and not exposed:
		var offset=(pos-boss).normalized()
		draw_dashed_line(boss+offset*53,pos,GOLD,2.0,11.0)
		ring(boss,55+cd("counter")*56,GOLD,5)
		mid(boss.x,boss.y+7,"重炮",17,INK)
	if cd("pulse")>0:
		var k=1.0-cd("pulse")/PULSE_WINDUP
		var safe=boss.distance_to(pos)>PULSE_RADIUS
		var alert=MINT if safe else Color("ff7762")
		disc(boss,PULSE_RADIUS,Color("ff3c4226"))
		ring(boss,PULSE_RADIUS,Color("621f3c"),6)
		ring(boss,PULSE_RADIUS,Color("ff6256"),3)
		ring(boss,lerpf(96,PULSE_RADIUS,k),Color("ffe397bf"),4)
		for i in range(32):
			var outward=Vector2.RIGHT.rotated(TAU*i/32)
			draw_line(boss+outward*(PULSE_RADIUS-12),boss+outward*PULSE_RADIUS,WHITE,2)
		panel(552,36,374,52,PANEL,alert)
		mid(739,69,("已撤离  /  " if safe else "核心过载  ←  后撤或打断  ")+"%.1f s"%cd("pulse"),19,alert)
	elif cd("glance")>0 and not exposed:
		panel(boss.x-83,boss.y-146,166,31,PANEL,GOLD)
		mid(boss.x,boss.y-124,"装甲  /  对准核心",16,GOLD)

func draw_columns():
	for col in columns:
		if not col.locked or col.left<=-COLUMN_ACTIVE: continue
		var x=col.x
		var w=COLUMN_HALF
		if not col.fired:
			var u=1.-col.left/col.lead
			box(x-w,0,2*w,810,Color(RED,.06+.12*u))
			for side in [-1,1]:
				var edge=x+side*w
				ln(edge,0,edge,810,Color(RED,.64+.36*u),1.8)
				var track=x+side*w*(1.-u)
				draw_dashed_line(Vector2(track,0),Vector2(track,810),Color(GOLD,.7),1.4,10.)
			for i in 9:
				var y=fposmod(92*i+u*180.,828.)
				ln(x-9,y-6,x,y,RED,2.)
				ln(x+9,y-6,x,y,RED,2.)
		else:
			var k=clampf(1.+col.left/COLUMN_ACTIVE,0.,1.)
			box(x-w,0,2*w,810,Color(RED,.57))
			for side in [-1,1]:
				ln(x+side*w,0,x+side*w,810,GOLD,2.)
			draw_set_transform(Vector2(x,405),PI*.5)
			plasma(3,Vector2.ZERO,1060,110+40*k,Color("ff4640"))
			reset_view()
			ln(x,0,x,810,Color(WHITE,.75+.25*k),8.+21.*k)
			plasma(4,Vector2(x,68),115,90,GOLD)

func draw_beam(lane):
	if lane>0:
		var c=Color("ff4646")
		if cd("beam")>0:
			plasma(3,Vector2(720,lane),1440,117,c)
		else:
			box(0,lane-52,1440,104,Color(c,0.16))
			for s in [-52,52]:
				ln(0,lane+s,1440,lane+s,Color(c,0.95),2)
			for i in 18:
				var x=fposmod(i*84-real_t*126,1512)
				poly([x,lane,x+14,lane-12,x+20,lane-12,x+6,lane,x+20,lane+12,x+14,lane+12],c)
			if arena==Arena.LEGACY and lane==aim_y:
				panel(559,aim_y-21,322,42,PANEL,RED)
				mid(720,aim_y+7,warning,20,Color("ff9e86"))

# Card miniatures for spells, silhouettes for passives. The outer arc is time left.
const STATUS_TIMES={
	"free_dash":[5.,-1],"relay":[4.,"relay"],"shell":[5.,-3],"blaze":[5.,2],
	"power":[9.,"power"],"eagle":[2.2,8],"cascade":[3.5,1],"link":[4.,"link"],
	"ember":[4.,-2],"grip":[4.,5],"base":[10.,10],"work":[12.,11],"field":[15.,12]
}

func status_icons():
	var icons=[]
	for key in STATUS_TIMES:
		if cd(key):
			var spec=STATUS_TIMES[key]
			icons.append([spec[1],minf(1.,cd(key)/spec[0]),link if key=="link" else 0])
	if shield: icons.append([7,1.,0])
	if extra_charge: icons.append(["charge",1.,0])
	if kit.form==3 and reservoir: icons.append([-3,1.,reservoir])
	if anchors: icons.append([5,1.,anchors])
	if next_swap: icons.append([1,1.,0])
	if kit.reserve: icons.append([kit.reserve[0],1.,0])
	if kit.grave.size()>=12: icons.append(["B",1.,0])
	for i in icons.size():
		var at=Vector2(565+i%12*36,45+floori(i/12.)*36)
		var icon=icons[i][0]
		var c=GOLD if typeof(icon)==TYPE_STRING else (mark_color(-icon) if icon<0 else MINT)
		disc(at,15.5,PANEL)
		if typeof(icon)==TYPE_INT:
			if icon<0: insignia(at,-icon,c,1.85)
			else: paint_art(icon,at,19)
		else:
			var x=at.x
			var y=at.y
			match icon:
				"relay":
					ln(x-7,y-3,x+6,y-3,c,2.)
					ln(x+2,y-7,x+6,y-3,c,2.)
					ln(x+7,y+3,x-6,y+3,c,2.)
					ln(x-2,y+7,x-6,y+3,c,2.)
				"power":
					for d in [-2,4]:
						ln(x-6,y+d+2,x,y+d-3,c,2)
						ln(x+6,y+d+2,x,y+d-3,c,2)
				"link":
					for d in [-1,1]: ring(at+Vector2(d*3,-d*3),5,c,1.6)
				"charge":
					poly([x,y-10,x+2,y-2,x+9,y,x+2,y+2,x,y+10,x-2,y+2,x-9,y,x-2,y-2],c)
				"B": mid(x,y+6,"B",16,c,20)
		ring(at,14,c,1.8,-PI/2,-PI/2+TAU*icons[i][1])
		if icons[i][2]:
			disc(at+Vector2(11,9),7,INK)
			mid(at.x+11,at.y+13,icons[i][2],11,WHITE,14)

func hud():
	var tint=frame_tint(kit.form)
	var lower=screen=="fight" and pos.x<614 and pos.y<267
	if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] and boss.x<626 and boss.y<300 and (pos.x>614 or pos.y<267): lower=true
	if lower: draw_set_transform(Vector2(0,486))
	panel(24,23,510,84,PANEL,tint)
	portrait(kit.form,Vector2(71,65),35)
	label(119,48,frame_name(kit.form),20,tint)
	label(215,47,mode_title() if kit.form else "红色刀波",15,WHITE)
	var barrier_time=cd("barrier_cd")
	var barrier_ready=not barrier_time and energy>=BARRIER_COST
	if roze:
		label(365,47,"LINK ×%d"%roze.links,14,GOLD)
		var status="5  泽克"
		if kit.form==2:
			status=["易伤 +50","增幅 ×1","三连闪","免伤就绪" if roze.ward else "免伤 %ds"%ceili(roze.ward_time)][roze.sealed.size()]
		if roze.barrier>0: status="盾 %d"%ceili(roze.barrier)
		if roze.fusion: status="蓄能 %.1f"%roze.fusion
		elif roze.linked: status="坍缩中"
		elif roze.disabled: status="停机 %.1f"%roze.disabled
		label(451,47,status,13,MINT)
	elif support:
		label(356,47,"LINK ×%d"%support.links,14,GOLD)
		label(434,47,"0  露世" if not support.cooldown else "露世 %ds"%ceili(support.cooldown),14,Color("ff92c4") if not support.cooldown else DIM)
	else:
		label(371,47,"护盾 %ds"%ceili(barrier_time) if barrier_time else ("护盾就绪" if barrier_ready else "护盾待充"),13,MINT if barrier_ready else DIM)
		label(446,47,"脱离已用" if revived else "脱离就绪",13,DIM if revived else GOLD)
	label(120,72,"HP",14)
	label(120,94,"EN",14)
	bar(154,59,290,13,hp/MAX_HP,MINT)
	bar(154,83,290,9,energy/MAX_EN,Color("46baff"))
	if kit.form==3 and melee: box(250,81,2,13,GOLD)
	if not roze and not barrier_time and (not support or support.called): box(154+290*BARRIER_COST/MAX_EN,81,2,13,MINT)
	mid(483,72,ceili(hp),16)
	mid(483,94,int(energy),15,ICE)
	disc(Vector2(63,155),36,PANEL)
	ring(Vector2(63,155),34,GOLD,3,-PI/2,-PI/2+TAU*clampf(1-kit.swap_cd/kit.swap_duration,0.002,1))
	mid(63,164,"Q" if kit.swap_cd<=0 else "%.1f"%kit.swap_cd,24,GOLD)
	for i in 4:
		var fixed=i==3
		var card=kit.mounts[kit.form] if fixed else kit.hand[i]
		var x=111+i*105+int(fixed)*9
		var cooldown=kit.mount_cd[kit.form] if fixed else kit.slots[i]
		var accent=tint if fixed else (GOLD if kit.grave.size()>=3 else MINT)
		panel(x,115,99,76,PANEL,accent)
		label(x+61,141,["1","2","3","4"][i],19,accent)
		if roze and i in roze.sealed:
			mid(x+49,175,"封锁",16,RED)
			continue
		if fixed and special_mount():
			cooldown=roze.mounts[kit.form]
			portrait(kit.form,Vector2(x+28,142),21)
			var hint="5 泽克" if not kit.form else ("0 露世" if not roze.cooldown else "0 · %ds"%ceili(roze.cooldown))
			mid(x+72,159,hint,12,GOLD)
			var title=Rig.MOUNTS[kit.form] if not cooldown else "%.1f s"%cooldown
			mid(x+49,184,"已完全解放" if roze.sealed.size()==3 else title,15,WHITE)
			continue
		if card>=0:
			paint_art(card,Vector2(x+28,142),44)
			var cost=Kit.MOUNT_COST if fixed else Kit.HAND_COST
			if cd("tether") and anchor_slot==i: cost=0
			var price="%d EN"%cost if fixed or not kit.ephemeral[i] else "除外 %d"%cost
			mid(x+74,160,price,11,DIM if energy>=cost else RED,48)
		if cd("tether") and anchor_slot==i: mid(x+49,184,"再按突进",15,GOLD)
		elif cooldown>0:
			mid(x+49,184,"%.1f s"%cooldown,17,DIM)
		else:
			mid(x+49,184,Kit.CARDS[card] if card>=0 else ("机载" if fixed else "空槽"),15 if card>=0 else 14,WHITE if card>=0 else DIM)
	if screen=="fight": status_icons()
	reset_view()
	panel(1177,24,237,45)
	label(1196,54,"%02d : %02d"%[int(t/60),int(t)%60],20)
	label(1305,53,"TAB  暂停",15,DIM)
	if screen=="fight":
		if cd("loss"):
			var fade=minf(1,cd("loss")*4.)
			var p=Vector2(clampf(pos.x+57,55,1380),clampf(pos.y-50-(.56-cd("loss"))*66,157,666))
			mid(p.x+1,p.y+1,"−%d"%roundi(last_loss),22,Color(INK,fade),100)
			mid(p.x,p.y,"−%d"%roundi(last_loss),22,Color(GOLD if cd("block_glow") else RED,fade),100)
		if cd("note")>0 and not cd("pulse"):
			mid(770,129,notice,16,INK,430)
			mid(769,128,notice,16,WHITE,430)
		var price=dash_price()
		if price:
			mid(1076,53,"闪避 %.1fs  ·  %d EN"%[ceilf(cd("dash_cd")*10.)/10.,price],15,GOLD if energy>=price else DIM,180)
		elif roze and kit.form==2:
			var left=(3 if roze.sealed.size()>=2 else 2)-(roze.extra+1 if cd("dash_cd") else 0)
			mid(1076,53,"闪避 ×%d"%left,17,MINT,160)
		else: mid(1076,53,"闪避就绪",17,MINT,160)
		var tag=pos+Vector2(0,(110 if pos.y<600 else -115) if roze and kit.form in [0,2] else (86 if pos.y<620 else -92))
		if cd("surge") and kit.form==3:
			mid(tag.x,tag.y-18,"怒潮 +%d%%"%ceili(cd("surge")*75),15,ICE)
			box(tag.x-39,tag.y+9,78.*cd("surge")*.5,2,MINT)
		if ignition and kit.form==2: tag.y+=28. if pos.y<620 else -28.
		panel(tag.x-42,tag.y-12,84,21,Color("0a192cce"))
		var weapon=("B 模式" if melee else "A 模式") if kit.form else "剑术"
		if guarding: weapon="全挡" if guard_factor()>=1 else "减伤%d%%"%roundi(guard_factor()*100)
		mid(tag.x,tag.y+4,"硬直" if cd("stun") else (weapon if guarding else weapon+("  ◆" if not cd("dash_cd") else "  ◇")),13,tint)
	front_hud()
	if arena==Arena.SWARM: return
	if arena==Arena.ACE:
		ace_hud()
		return
	var az=arena==Arena.AZALEA
	var max_health=ZEKE_HP if arena==Arena.ZEKE else BOSS_HP
	if az: max_health=AZ_HP if phase==1 else TEMPERANCE_HP
	var resist=screen=="fight" and cd("resist_notice")>0 and kit.form==resisted_form and resists_weapon()
	if resist:
		var opacity=minf(1.,cd("resist_notice")*4.)
		panel(541,691,358,33,Color(PANEL,opacity*.94))
		mid(720,714,"它在抵抗我的「%s」攻击！"%frame_name(kit.form),17,Color(GOLD,opacity),348)
	var accent=(AZ_VIOLET if phase==1 else AZ_PINK) if az else RED
	panel(144,730,1152,62,PANEL,accent)
	if az:
		var face=Rect2(536,115,310,310) if phase==1 else Rect2(345,0,350,350)
		draw_texture_rect_region(AZ_CARDS[phase-1],Rect2(163,734,32,32),face)
		label(205,757,"阿泽莉亚" if phase==1 else "阿泽莉亚·节制",19)
		if az_state=="wind": label(559,756,AZ_MOVES[az_move],15,accent)
	else: label(167,757,"闪术兵器    /    汉普" if arena==Arena.HAMP else "闪刀姬    /    泽克",19)
	label(417 if az else 448,756,"PHASE  0%d"%phase,16,GOLD)
	var state="失衡  %.1f s"%cd("broken") if cd("broken") else ("装甲格挡" if cd("armor") else "失衡值")
	if az:
		if az_state=="equip": state="节制装着"
		elif az_guarding(): state="正面架盾"
		elif az_state=="recover" and not cd("broken"): state="近战破绽"
	label(667,756,state,15,GOLD)
	bar(776,745,350,9,cd("broken")/break_duration() if cd("broken") else stagger/BREAK_LIMIT,GOLD)
	mid(1221,758,"%.1f %%"%(100*boss_hp/max_health),19)
	bar(166,768,1108,12,old_health/max_health,GOLD)
	var edge=166+1108*boss_hp/max_health
	box(166,768,edge-166,12,accent)
	for j in range(1,10): box(165+110.8*j,768,2,12,Color("431525a8"))
	if az and phase==1:
		var gate=166+1108*AZ_LIMIT/AZ_HP
		box(gate-2,766,4,16,WHITE)
		poly([gate-5,762,gate+5,762,gate,767],GOLD)
	if cd("damage_window")>0:
		var glow=cd("big_hit")/0.24
		var opacity=minf(1,cd("damage_window")*4)
		box(edge-2,766,4,16,Color(WHITE,opacity))
		if glow>0: plasma(4,Vector2(edge,774),94*glow,41*glow,GOLD)
		if burst_damage>=340 and (not resist or absf(edge-720)>240):
			var anchor=clampf(edge,214,1224)
			panel(anchor-50,694,100,31,Color(PANEL,opacity*0.9))
			mid(anchor,717,"−%.1f %%"%(100*burst_damage/max_health),17,Color(GOLD,opacity))

func intro():
	var won=screen=="win"
	box(0,0,1440,810,Color("03122695"))
	var accent=MINT if won else RED
	panel(484,209,472,460,PANEL,accent)
	var shot=HAMP if arena==Arena.HAMP else (RESCUE_ART if won else (ZEKE_ART if arena==Arena.ZEKE else SPELL_ART[6]))
	var center=Vector2(493,342) if arena==Arena.HAMP else (Vector2(600,227) if won else Vector2(470,260))
	if arena==Arena.AZALEA:
		shot=AZ_CARDS[phase-1]
		center=Vector2(600,246 if phase==1 else 217)
	draw_texture_rect_region(shot,Rect2(485,213,470,156),Rect2(Vector2(0,clampf(center.y-190,0,801)),Vector2(1200,398)))
	var title="汉普击破" if arena==Arena.HAMP else "泽克击破"
	if arena==Arena.AZALEA: title="阿泽莉亚·节制击破"
	mid(720,444,title if won else "作战失败",39 if arena==Arena.AZALEA and won else 48,accent,460)
	mid(720,498,"用时 %d 秒     剩余生命 %d     牌库 %d"%[int(t),ceili(hp),kit.deck.size()],18,ICE,430)
	mid(720,550,"换装 %d     施法 %d     回收 %d     破甲 %d"%[summary.swaps,summary.hands,summary.recover,summary.breaks],17,GOLD)
	var next_duel=arena==Arena.AZALEA or (won and arena==Arena.HAMP)
	mid(720,577,"B   调整卡组      ESC   返回大厅" if next_duel else "B   调整卡组",14,WHITE)
	panel(521,587,398,65,accent)
	var action="再次出击"
	if won and arena==Arena.ZEKE: action="迎击汉普"
	elif arena==Arena.HAMP: action="迎击阿泽莉亚" if won else "重试汉普"
	elif arena==Arena.AZALEA: action="再战阿泽莉亚" if won else "重试阿泽莉亚"
	mid(720,628,"ENTER     "+action,23,INK)

func select_ui():
	box(0,0,1440,810,Color("071323bb"))
	var p=get_local_mouse_position()
	if menu=="wheel":
		disc(Vector2(720,400),91,PANEL)
		ring(Vector2(720,400),93,GOLD,2)
		mid(720,397,"LINK ×%d"%support.links if support else "即时换装",24)
		mid(720,429,"点击换装" if support else "1 — 4   /   点击",16,GOLD)
		for f in range(1,5):
			var v=FORM_POS[f]
			var c=Color(Kit.TINT[f])
			var state=kit.blocked(f)
			if (lesson==3 and f!=1) or (lesson==9 and f!=2): state="未开放"
			panel(v.x-111,v.y-65,222,130,NAVY if wheel_pick(p)==f else PANEL,c)
			portrait(f,v+Vector2(-67,-11),34,true)
			mid(v.x+35,v.y-22,"%d  %s  ×%d"%[f,Kit.FORMS[f],kit.stock[f]],20,c)
			mid(v.x+35,v.y+9,ROUTES[kit.form][f] if kit.form and f!=kit.form and not roze else Kit.TRAIT[f],14)
			mid(v.x,v.y+46,Kit.CARDS[kit.mounts[f]] if state=="" else state,16,GOLD if state else DIM)
		var hint="右键取消    /    0 解甲拔刀    /    离场机甲自动整备"
		if support:
			for tile in [SUPPORT_TILE,ZEKE_TILE]:
				var z=tile==ZEKE_TILE
				var active=roze and (kit.form==2)==z
				var enabled=(roze and support.links>=2) if z else not support.cooldown
				var origin=tile.position
				var c=Color("ffc96b" if z else "ff82c5")
				panel(origin.x,origin.y,tile.size.x,tile.size.y,NAVY if tile.has_point(p) or active else PANEL,c)
				portrait(2 if z else 0,origin+Vector2(43,52),33,false,[ZEKE_ART,Rect2(488,12,280,280)] if z else [ROZE_PORTRAIT,ROZE_FACE])
				mid(origin.x+151,origin.y+38,"5  泽克" if z else "0  露世",21,c)
				mid(origin.x+151,origin.y+65,"LINK ≥ 2   −1" if z else "LINK +1",15,ICE)
				var state=("需要露世出战" if z else "冷却 %.1f 秒"%support.cooldown)
				if enabled: state="点击装备" if z else ("点击召唤" if support.called else "召唤并回满生命")
				if active: state="已装备" if z else "已出战"
				mid(origin.x+117,origin.y+102,state,16,MINT if active else (WHITE if enabled else DIM))
			var call="0  露世支援" if not support.cooldown else "0  露世冷却 %ds"%ceili(support.cooldown)
			if roze and not kit.form: call="露世已出战"
			var link="泽克已装备" if roze and kit.form==2 else "5  露世 → 泽克    −1 LINK"
			hint=call+"     /     "+link+"     /     1 – 4  零衣换装"
		mid(720,702,hint,18,WHITE,780)
		return
	var recover=menu=="recover_form"
	var title={"search":"交闪   /   检索魔法","recover_card":"回收魔法","recover_form":"回收机甲","base":"大力神基地  /  回收魔法"}[menu]
	var subtitle="剩余 %d 次   ·   立即填槽，满槽时预留"%searches
	if menu=="base": subtitle="还可回收 %d 张，洗回牌库"%selects
	if recover: subtitle="回收并解除换装冷却" if return_form else "恢复一次可用次数，原有冷却保留"
	if menu=="recover_card": subtitle="所选魔法直接入槽，机甲将普通回收" if return_form else "选择一张魔法洗回牌库"
	panel(206,127,1027,559,PANEL,MINT)
	mid(720,182,title,30,MINT)
	mid(720,218,subtitle,17,ICE)
	var tip=""
	for i in choices.size():
		var id=choices[i]
		var r=choice_rect(i)
		var hover=r.has_point(p)
		var x=r.position.x
		var y=r.position.y
		var c=Color(Kit.TINT[id]) if recover else MINT
		panel(x,y,r.size.x,r.size.y,Color("225074") if hover else NAVY,c)
		var n=kit.used[id] if recover else (kit.deck.count(id) if menu=="search" else kit.grave.count(id))
		if recover: portrait(id,Vector2(x+38,y+37),28,true)
		else: paint_art(id,Vector2(x+38,y+37),58)
		mid(x+148,y+45,("%s  ×%d"%[Kit.FORMS[id] if recover else Kit.CARDS[id],n]),17,c if hover else WHITE,159)
		if hover: tip=Kit.TRAIT[id] if recover else Kit.DESC[id]
	mid(720,604,tip,16,WHITE,752)
	mid(720,649,"左键选牌直接入槽   /   右键选牌洗回牌库，改为解除换装冷却" if menu=="recover_card" and return_form else "左键选择    /    右键跳过",17,GOLD,734)

func builder():
	box(0,0,1440,810,Color("031226bb"))
	panel(96,72,1248,681,PANEL,MINT)
	label(137,133,"出击卡组",34)
	var total=counts.reduce(func(a,b):return a+b)
	label(362,132,"%02d / 20"%total,26,MINT if total==20 else GOLD)
	label(601,130,"左键添加    /    右键移除    /    每种最多 3 张    /    Backspace 重置",18,ICE)
	var preview=-1
	for i in Kit.CARDS.size():
		var r=build_rect(i)
		var x=r.position.x
		var y=r.position.y
		var hover=r.has_point(get_local_mouse_position())
		if hover and artwork.has(i): preview=i
		panel(x,y,580,65,Color("214564") if hover else NAVY,MINT if counts[i] else DIM)
		paint_art(i,Vector2(x+38,y+32),56)
		label(x+78,y+25,Kit.CARDS[i],20,MINT)
		label(x+267,y+25,"回收设施" if i>=10 else "手牌",14,ICE)
		label(x+503,y+25,"× %d"%counts[i],20,GOLD)
		label(x+78,y+52,Kit.DESC[i],14,WHITE)
	label(138,697,"手牌消耗 150 EN，机载消耗 450 EN。拖入插图可替换卡图，悬停预览。",17,DIM)
	label(138,726,art_tip,16,MINT)
	if preview>=0:
		var center=Vector2(1015 if preview%2==0 else 420,410)
		panel(center.x-202,195,404,432,PANEL,MINT)
		paint_art(preview,center,384)
	panel(1130,673,178,54,MINT if total==20 else GOLD)
	mid(1219,708,"确认  Enter" if total==20 else "请补满 20 张",18,INK)

func encounter_help(): return ""

func guide():
	box(0,0,1440,810,Color("031226a9"))
	panel(146,74,1148,672,PANEL,MINT)
	label(194,137,"战术暂停",34)
	label(524,133,"N  音乐"+("关" if audio.music_off else "开"),18,ICE)
	label(711,133,"TAB  继续     V  战斗特写"+("开" if show_intros else "关")+"     M  "+("打开声音" if audio.muted else "静音"),18,ICE)
	var rows=[
		["W A S D","鼠标瞄准，Ctrl 低速，擦弹补给"],
		["空格","提前闪避每剩 1 秒消耗 600 EN"],
		["E","格挡反击  /  被抓后连按三次空格" if arena==Arena.ZEKE else "格挡后下一击 +40%，精准 +65%"],
		["Caps Lock / X","切换 A / B 模式，本体除外"],
		["左键 / 右键",["剑斩 / 蓄力重斩","自瞄 / 激光蓄力至 1.1 秒" if melee else "追踪导弹 / 爆裂弹","剑斩 / 爆炎十字" if melee else "火焰刀波 / 持续喷火","斩击 / 回旋水刃" if melee else "连射 / 蓄力水炮","重拳 / 蓄力重拳" if melee else "飞拳 / 飞拳散射"][kit.form]],
		["左左右 / 左右左","瞬发满蓄重斩 / 回旋清弹"],
		["Q → 1 – 4","先开轮盘再换装，Q → 0 解甲"],
		["1   2   3   /   4","手牌 −150 EN / 机载 −450 EN"],
	]
	if support: rows[6][1]="1 – 4 零衣换装   /   0 露世   /   5 泽克"
	if special_mount():
		rows[7][1]="手牌 −150 EN / 机载不耗能" if not kit.form else "手牌 −150 EN / 歼星炮命中耗尽 EN"
		if kit.form==0:
			rows[4][1]="红刃连斩 / 蓄力重斩"
		else:
			rows[1][1]="连续闪避 %d 次，超出后消耗能量"%(3 if roze.sealed.size()>=2 else 2)
			rows[4][1]="连斩 / 蓄力分裂刀波" if melee else "齐射 / 突进斩，满蓄 1.1 秒"
			rows[5]=["三连斩" if melee else "满蓄命中","穿身追斩" if melee else "三机锁定激光"]
	for i in rows.size():
		label(198,207+i*49,rows[i][0],18,GOLD)
		label(366,207+i*49,rows[i][1],17)
	ln(677,173,677,611,Color("3c546e"))
	label(712,205,"当前武装    /    "+frame_name(kit.form),22,MINT)
	for i in 4:
		var id=kit.hand[i] if i<3 else kit.mounts[kit.form]
		var y=264+i*91
		if roze and i in roze.sealed:
			label(786,y,"%d    已封锁，换装解除"%(i+1),18,RED)
			continue
		if i==3 and special_mount():
			portrait(kit.form,Vector2(741,y+9),28)
			label(786,y,"4    "+Rig.MOUNTS[kit.form]+("   50 s" if kit.form==0 else "   45 s"),19,GOLD)
			label(786,y+34,"护盾 1500，5 秒内衰减至零" if kit.form==0 else "封一手牌，依次增伤、三闪、免伤并蓄能歼星炮",15)
			continue
		if id>=0: paint_art(id,Vector2(741,y+9),57)
		label(786,y,["1","2","3","4"][i]+"    "+(Kit.CARDS[id] if id>=0 else "空槽"),19,GOLD)
		if id>=0: label(786,y+34,Kit.DESC[id],14)
	var tip="格挡前 0.5 秒免伤，雫空衰减较慢。松开 E 满 0.3 秒恢复。"
	if kit.form==3:
		tip="受击后 2 秒内增伤衰减，斩击附带分裂巨浪，蓄力回旋三轮散射。" if melee else "轻击留下半透明水印，蓄力命中引爆水印。换装清除水印。"
	elif kit.form==4:
		tip="命中散出碎片，近战 5 – 6 发，蓄力重击 7 – 8 发，飞拳 1 – 3 发。"
	elif roze and kit.form==2:
		tip="第三次解放后蓄能 3 秒，锁定生命最高的敌人。解体后停机 10 秒。"
	label(198,596,tip,15,ICE)
	label(718,596,"牌库 %d    墓地 %d    回收 %d%%"%[kit.deck.size(),kit.grave.size(),supply],16,ICE)
	label(198,628,"同色每五击    露世追爆  ·  泽克破衡    /    雫空减伤回能  ·  魁奈回血" if roze else "异色命中    飒天增伤  ·  燎里增失衡  ·  雫空减伤回能  ·  魁奈回血  ·  零衣全效减半",16,WHITE)
	label(872,628,"标记 12 秒，冷却 24 秒，四色引爆 +%d 真伤"%MARK_TRUE_DAMAGE,15,GOLD)
	ln(198,653,1236,653,Color("3c546e"))
	label(198,681,"露世每 60 秒可召唤，LINK +1。首次召唤回满生命，未召唤时致命伤自动呼叫。露世有 2 LINK 可按 5 换装泽克。" if support else "致命伤优先消耗 %d EN 抵挡，冷却 %d 秒。能量不足或冷却中，机甲可紧急脱离一次，零衣满血回场。"%[BARRIER_COST,BARRIER_COOLDOWN],16,ICE)
	if encounter_help():
		label(198,718,encounter_help(),16,MINT)
	elif arena==Arena.AZALEA:
		label(198,718,"30% 换装    ·    镰刃内圈安全    ·    绕后破盾    ·    干扰波可打断双瞳齐射",17,AZ_VIOLET)
	else: label(198,718,"G 回收    ·    B 墓地满 12 张时洗回 6 张发动联合轰击    ·    "+("0 召唤露世" if support else "Q → 0 解甲拔刀"),17,DIM)
	label(1010,718,"Backspace  返回整备",17,GOLD)

func catalogue():
	box(0,0,1440,810,Color("071526df"))
	var owned=unlocked(checkpoint)
	label(100,96,"闪刀魔法档案",38)
	label(462,93,"已解锁   %02d  /  13"%owned.size(),23,MINT)
	label(1035,92,"全数解锁后可编辑卡组",20,ICE)
	for j in LESSONS.size():
		for id in LESSONS[j][4]:
			var n=unlocked(j).size()+LESSONS[j][4].find(id)
			var x=98+(n%5)*252
			var y=130+floori(n/5.0)*197
			var known=id in owned
			panel(x,y,234,179,PANEL,MINT if known else DIM)
			if known:
				paint_art(id,Vector2(x+117,y+70),115)
			else:
				ring(Vector2(x+117,y+68),42,Color("466482"),2)
				mid(x+117,y+79,"%02d"%(j+1),29,DIM)
			mid(x+117,y+160,Kit.CARDS[id] if known else LESSONS[j][0]+"后解锁",18,WHITE if known else DIM)
	mid(720,767,"B   /   返回整备",21,MINT)

func training_result():
	var row=LESSONS[lesson]
	var last=lesson==LESSONS.size()-1
	box(0,0,1440,810,Color("051429ab"))
	panel(350,93,740,629,PANEL,MINT)
	mid(720,145,"实战许可已获取" if last else "训练完成    /    %02d   %s"%[lesson+1,row[0]],28,MINT,620)
	mid(720,193,"魔法解锁     ·     %02d  /  13"%unlocked(lesson+1).size(),19,ICE)
	var ids=row[4]
	for i in ids.size():
		var x=720+(i-(ids.size()-1)*0.5)*298
		var id=ids[i]
		panel(x-106,216,212,212,NAVY,GOLD)
		paint_art(id,Vector2(x,322),200)
		mid(x,463,Kit.CARDS[id],25,GOLD)
		mid(720,503+30*i,Kit.DESC[id],18,WHITE,690)
	if not last: mid(720,553,"下一课    /    "+LESSONS[lesson+1][0],18,ICE,660)
	else: mid(720,553,"三贤者   /   零衣，敌机越过边界了。我们等你回来。",18,ICE,660)
	panel(521,587,398,65,MINT)
	mid(720,628,"ENTER    选择章节" if last else "ENTER    继续训练",22,INK,388)
	var back="B  调整卡组       Esc  返回整备" if last else "Esc  返回整备    ·    进度已保存"
	mid(720,692,"进度写入失败，请在本次游戏内继续" if progress_error else back,16,RED if progress_error else DIM,600)

func range_world():
	if lesson==0:
		var target=GATES[successes]
		draw_dashed_line(pos,target,Color("c2fffa99"),2,10)
		plasma(5,target,152,152,Color(MINT,0.8))
		ring(target,49,MINT,4)
		ring(target,61+5*sin(t*5),ICE,1.6)
		mid(target.x,target.y+9,str(successes+1),26,WHITE)
		return
	var tint=RED if lesson in [4,5,6,8,11] else MINT
	ring(boss,90,Color(tint,0.55),2)
	for i in 4:
		var a=i*PI*0.5+t*0.58
		ring(boss,103,tint,4,a,a+0.48)
	draw_set_transform(boss,sin(t*2.5)*0.08)
	part(7,Vector2.ZERO,183,Color("ffddd4") if tint==RED else WHITE)
	reset_view()
	plasma(4,boss,106,106,WHITE if cd("flash") else tint)
	if lesson in [1,2,9]:
		draw_dashed_line(Vector2(110,boss.y),boss,Color("bcfffa96"),2,15)
		for side in [-1,1]: ln(boss.x-95,boss.y+70*side,boss.x-56,boss.y+70*side,tint,3)
	if lesson==5:
		box(310,355,193,100,Color("ffb63e33"))
		ln(503,355,503,455,GOLD,3)
		mid(409,333,"穿弹区",18,GOLD)
	if locked_y>0:
		if not in_flight: box(93,locked_y-12,961,24,Color("f7456331"))
		draw_dashed_line(Vector2(93,locked_y),Vector2(1040,locked_y),Color("ff657a"),2.6,10)
		if in_flight and shots.size()>0 and shots[0].p.x<510 and lesson in [5,6]:
			mid(280,524,"空格  现在！" if lesson==5 else "E  格挡",25,GOLD)
	if lesson==11:
		bar(783,164,439,12,boss_hp/TRIAL_HP,RED)
		label(1246,178,"%d"%ceili(boss_hp),21,WHITE)

func range_hud():
	var row=LESSONS[lesson]
	var title=["基础飞行","武装训练","实战考核"][0 if lesson<7 else (1 if lesson<11 else 2)]
	panel(34,28,435,117,PANEL,MINT)
	label(59,68,"%s     /     %02d   —   12"%[title,lesson+1],18,MINT)
	label(57,117,row[0],31,WHITE)
	for j in LESSONS.size(): box(59+j*32,131,27,4,MINT if j<=lesson else Color("365171"))
	panel(483,28,920,117,PANEL,ICE)
	label(514,77,row[2],23,WHITE)
	label(515,119,row[3],18,DIM)
	transmission()
	var action=row[1]
	match lesson:
		0,1: action+="      %d / 3"%successes
		2:
			if hold_time>=0: action="按住右键蓄力" if hold_time<0.55 else "松开右键！"
		4: action+="      %d / 2"%successes
		7:
			if summary.hands: action="4    机载技能" if not summary.mounts else "等待命中"
			elif summary.mounts: action="1    手牌"
		8:
			if cd("windup"): action="1    干扰波"
		9:
			if kit.form==2: action="左键    斩击" if cd("blaze") else "4    烈火再燃"
		11:
			action="换装 %s     手牌 %s     击毁训练机"%["完成" if summary.swaps else "待命","完成" if summary.hands else "待命"]
	panel(34,662,1370,121,PANEL,MINT)
	portrait(kit.form,Vector2(98,723),41)
	label(156,708,frame_name(kit.form)+"   /   "+("B 模式" if melee else "A 模式") if kit.form else frame_name(0),20,WHITE)
	bar(156,728,169,8,energy/MAX_EN,ICE)
	label(156,762,"EN %d"%roundi(energy)+("    格挡 %d%%"%roundi(guard_factor()*100) if guarding else ""),15,DIM)
	if lesson>=7:
		for j in 4:
			var x=368+j*145
			var id=kit.hand[j] if j<3 else kit.mounts[kit.form]
			if id>=0: paint_art(id,Vector2(x+26,713),49)
			var left=kit.slots[j] if j<3 else kit.mount_cd[kit.form]
			label(x+60,719,["1","2","3","4"][j],21,MINT if j<3 else GOLD)
			label(x,764,("%.1f s"%left if left>0 and left<100 else (Kit.CARDS[id] if id>=0 else "空槽")),16,ICE)
		label(970,710,"墓地 %02d     牌库 %02d"%[kit.grave.size(),kit.deck.size()],18,ICE)
		label(970,754,"G  回收  %d%%"%supply,18,GOLD)
	else:
		label(386,716,"魔法档案     %02d / 13"%unlocked(lesson).size(),19,MINT)
		for j in unlocked(lesson).size(): paint_art(unlocked(lesson)[j],Vector2(641+j*55,721),46)
	label(1204,708,"Tab  暂停",17,ICE)
	label(1204,754,"Backspace  重练",17,DIM)
	var tip=notice if cd("note")>0 and lesson in [4,5,6,11] else action
	panel(476,598,488,49,PANEL,GOLD)
	mid(720,631,tip,20,GOLD,471)
