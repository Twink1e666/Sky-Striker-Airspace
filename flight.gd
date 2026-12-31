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

const ZERO_FACE=[preload("res://art/zero_badge.png"),Rect2(441,68,286,286)]
const ZERO_GATE=preload("res://art/zero_gate.png")
const FACILITIES=preload("res://art/facilities.png")

func _ready():
	if progress_path().begins_with("user://"): bindings.load_keys()
	super()
	heading.font_names=PackedStringArray(["Bahnschrift","Arial"])
	heading.font_weight=750
	get_window().files_dropped.connect(drop_art)
	for id in Kit.CARDS.size():
		if id==13: artwork[id]=ZERO_GATE
		elif id<10: artwork[id]=SPELL_ART[id]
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
	if f==0 and zero_active(): return ZERO_FACE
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
const MENU_ROWS=[Rect2(88,133,424,65),Rect2(88,210,424,47),Rect2(88,268,424,47),Rect2(88,326,424,47)]
const PROFILE=Rect2(34,16,455,87)
const SORTIE=Rect2(996,623,378,131)
const NEWS=Rect2(88,398,424,237)
const MISSION=Rect2(88,657,424,98)
const SIDE=Rect2(1311,19,85,75)
const DIFFICULTY_BUTTON=Rect2(927,20,371,74)
const HARD_TINT=Color("ff956b")
const EASY_TINT=Color("56f4cd")
const OPTIONS=[KEY_M,KEY_N,KEY_V,KEY_K]
var heading=SystemFont.new()
var selected=0
var drawer=false
var slide=0.0
var twins=preload("res://twin_channel.gd").new(self)
var preview_form=0

func _input(event):
	if screen=="pause" and guide_input(event): return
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
	if key==KEY_K:
		bindings.edit()
		screen="bindings"
		return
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
	var data=ZERO_FACE if zero_selected and f==0 else ([ROZE_PORTRAIT,ROZE_FACE] if alternate else face_data(f))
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
func fracture_light(): pass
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
	if hot or roze_available() or zero_selected:
		disc(Vector2(111,82),13,PANEL)
		ring(Vector2(111,82),12,pink if roze_selected else ICE,1.6)
		for d in [-1,1]:
			ln(104,82-d*3,118,82-d*3,WHITE,1.5)
			ln(111+d*7,82-d*3,111+d*3,82-d*6,WHITE,1.5)
	var hint="换为紧急脱离" if zero_selected else ("换为露世支援" if roze_available() and not roze_selected else "换为零露支援")
	var who="零露" if zero_selected else ("露世" if roze_selected else "紧急脱离")
	label(143,51,hint if hot else "支援  /  "+who,18,LIME if hot else (pink if roze_selected else WHITE))
	label(143,84,"卡组整备   /   B",16,LIME if PROFILE.has_point(p) else ICE)
	label(363,43,"教程进度",14,ICE)
	headline(363,69,"%02d / 12"%checkpoint,21,LIME)
	bar(363,78,95,4,checkpoint/12.,LIME)
	panel(919,16,477,82,Color("020510c6"))
	draw_difficulty(p)
	var icon=LIME if SIDE.has_point(p) else WHITE
	for i in 3: box(1337,36+i*11,33,4,icon)
	mid(1354,87,"菜单",15,icon,80)
	var hints=["主线游戏" if cleared else "飞行训练","自由训练","首领挑战","操作教程"]
	for i in 4:
		var r=MENU_ROWS[i]
		var active=selected==i
		var y=r.get_center().y
		if active:
			for j in range(7,0,-1): draw_rect(r.grow(j*2),Color(LIME,.026))
			draw_rect(r,LIME)
			for line in range(0,int(r.size.y),3): box(r.position.x,r.position.y+line,r.size.x,1,Color("38530022"))
			arrow(489,y,1,Color.BLACK)
		else:
			draw_rect(r,Color("081124be"))
			box(89,r.position.y+6,3,r.size.y-12,LIME)
		var c=Color.BLACK if active else WHITE
		headline(111,y+(15 if i==0 else 10),["DUEL","LAB","BOSS","GUIDE"][i],43 if i==0 else 29,c)
		label(261,y+7,hints[i],20 if active else 18,c)
		var key=["ENTER","F1","F2","T"][i]
		draw_rect(Rect2(390,y-13,70,26),Color(INK,.18) if active else Color("1b304a"))
		mid(425,y+6,key,15,INK if active else ICE,68)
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
	fit_label(1020,711,current_route[1] if cleared else LESSONS[checkpoint][0],32,WHITE,267)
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
		label(58,y+35,["M     全部声音","N     背景音乐","V     首次换装特写","K     自定义键位"][i],19)
		if i<3: label(403,y+35,"开" if [not audio.muted,not audio.music_off,show_intros][i] else "关",18,LIME)
		arrow(458,y+27,1,ICE)
	label(37,443,"战斗操作",22)
	for i in 5:
		var row=[[KEY_Q,"打开换装轮盘"],[KEY_X,"切换 A / B 模式"],[KEY_SPACE,"闪避 / 挣脱"],[KEY_E,"格挡，前 0.5 秒免伤"],[KEY_G,"回收手牌与机甲"]][i]
		mid(91,498+i*48,key_text(row[0]),17,GOLD,97)
		label(163,498+i*48,row[1],17,ICE)
	reset_view()

const KEY_SAVE=Rect2(1007,680,239,53)
const KEY_RESET=Rect2(196,680,195,53)
const KEY_BACK=Rect2(1107,64,139,53)
func binding_cell(i):
	return Rect2(196+536*floori(i/10.),148+51*(i%10),514,44)

func binding_input(e):
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var click=e is InputEventMouseButton and e.pressed
	if bindings.waiting>=0:
		if key==KEY_ESCAPE or (click and e.button_index==2):
			bindings.waiting=-1
			bindings.feedback=""
		elif key: bindings.bind(key)
		return
	var at=e.position if click else Vector2.ZERO
	if key==KEY_ESCAPE or (click and e.button_index==2) or KEY_BACK.has_point(at):
		screen="ready"
	elif KEY_RESET.has_point(at):
		bindings.draft=bindings.ACTIONS.duplicate()
		bindings.feedback=""
	elif key==KEY_ENTER or KEY_SAVE.has_point(at):
		if bindings.commit(): screen="ready"
	elif click:
		for i in bindings.draft.size():
			if binding_cell(i).has_point(at):
				bindings.waiting=i
				bindings.feedback=""

func binding_view():
	box(0,0,1440,810,Color("040c20e6"))
	panel(157,46,1126,716,PANEL,MINT)
	label(196,108,"自定义键位",30)
	label(420,104,"点击操作，然后按新键。菜单中的鼠标选择不受影响。",16,DIM)
	mid(1177,99,"Esc   取消",18,ICE)
	var cursor=get_local_mouse_position()
	for i in bindings.draft.size():
		var rect=binding_cell(i)
		var active=i==bindings.waiting
		draw_rect(rect,NAVY if active or rect.has_point(cursor) else Color("183248"))
		var p=rect.position
		label(p.x+22,p.y+29,bindings.TITLES[i],18,WHITE)
		mid(p.x+395,p.y+29,"按下新键…" if active else bindings.title(bindings.draft[i]),18,GOLD if active else MINT,204)
	draw_rect(KEY_RESET,NAVY)
	mid(293,714,"恢复默认",18,ICE)
	mid(701,714,bindings.feedback if bindings.feedback else ("Esc 取消录入" if bindings.waiting>=0 else "保存后生效"),16,GOLD,585)
	draw_rect(KEY_SAVE,LIME if KEY_SAVE.has_point(cursor) else MINT)
	mid(1126,714,"保存键位",20,INK)

func _process(delta):
	super(delta)
	home_step(delta)
	var sortie=lesson<0 and screen in ["fight","pause"]
	audio.menu_step(screen,minf(delta,.05))
	audio.score_step(phase if sortie else 0,screen=="pause",minf(delta,0.05))
	position=Vector2.ZERO
	if screen=="fight" and not menu and cutin_left<=0:
		var u=1.-cd("impulse")/.16
		var kick=kick_vector*cos(u*6.3)*(1.-u)*(1.-u)
		position=(kick+Vector2(sin(real_t*151),cos(real_t*127))*shake*.39).limit_length(9.)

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
	fracture_light()
	ornaments()
	if cd("jam_break"): draw_interrupt()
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
	if screen=="reward":
		training_result()
		return
	if screen=="pause":
		guide()
		return
	if screen=="fight" and cd("impact_red") and not menu and not cutin_left: wound_edges()
	if lesson>=0: range_hud()
	else: hud()
	if lesson<0 and screen=="fight" and not menu and not cutin_left:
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

const DEPLOY_RIG=preload("res://art/deploy/rig.png")
const CUTS={
	5:[preload("res://art/deploy/zero1.webp"),preload("res://art/deploy/zero2.webp"),preload("res://art/deploy/zero3.webp")],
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
	if screen=="fight" and zero_active():
		f=5
		c=Color("ffe596")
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
	mid(720,616,"L I N K   /   0 2" if f==5 else "L I N K   /   0%d"%f,17,Color(c,open),580)
	mid(720,670,"闪刀姬 ＝ 零露" if f==5 else frame_name(f),40,Color(WHITE,open),560)
	mid(720,731,"流晶连斩  ·  雷光重刃       "+key_text(KEY_4)+"    交闪零式" if f==5 else Kit.TRAIT[f]+"       4    "+Kit.CARDS[kit.mounts[f]],19,Color(ICE,open),870)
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
	mid(x,y+18,"连按 %s 挣脱    %d / %d"%[key_text(KEY_SPACE),taps,ESCAPE_TAPS],22,GOLD,350)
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
			plasma(4,boss,890,348,Color(WHITE,.71*sin(PI*u)))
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
	# Only the next actionable cue follows the player. Passive bonuses live
	# with the gauges, away from the contact point and enemy bullets.
	var text=""
	var color=GOLD
	var fraction=0.
	if cd("stun"):
		text="硬直"
		color=RED
	elif guarding:
		var k=guard_factor()
		text="完全格挡" if k>=1 else "减伤 %d%%"%roundi(k*100)
		color=MINT
		fraction=k
	elif can_finish():
		text=key_text(-2)+"  瞬发重斩"
		fraction=cd("chain")/.93
	elif cd("combo_label"):
		text=combo_name
		color=WHITE
		fraction=cd("combo_label")/.65
	if not text: return
	var width=clampf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+27.,96.,208.)
	var x=clampf(pos.x,width*.5+10.,1430.-width*.5)
	var gap=119. if roze or ignition else 99.
	var y=pos.y+(gap if pos.y+gap<703 else -gap)
	panel(x-width*.5,y-14,width,28,Color("041226df"))
	box(x-width*.5,y+12,width*clampf(fraction,0.,1.),2,color)
	mid(x,y+6,text,15,color,width-10.)

func draw_battery():
	var hot=Color("ff6235")
	var rim=Color("ffc454")
	for b in battery:
		if b.delay>1.18: continue
		var f=1.-clampf(b.delay/minf(b.lead,1.18),0.,1.)
		var fire=b.delay<=0
		var c=hot if not fire else rim
		var p=b.p
		if b.mine:
			disc(p,b.width,Color(c,.17 if not fire else .43))
			ring(p,b.width,c,2.3)
			ring(p,b.width*(1.35-.35*f),rim,2.,-PI*.5,TAU*f-PI*.5)
			for i in 3:
				var a=TAU*i/3.-t*3.
				ring(p,26.-11.*f,c,5.,a,a+1.2)
			plasma(4,p,46.+f*36.,46.+f*36.,rim)
		else:
			var axis=p.direction_to(b.end)
			var span=axis.orthogonal()*b.width
			if fire:
				draw_line(p,b.end,Color(hot,.55),2.*b.width,true)
				draw_line(p,b.end,rim,1.36*b.width,true)
				draw_line(p,b.end,WHITE,b.width*.53,true)
			else:
				draw_line(p,b.end,Color(hot,.11+.1*f),2.*b.width)
				for side in [-1,1]:
					draw_line(p+span*side,b.end+span*side,Color(c,.66),1.4)
				draw_dashed_line(p,b.end,Color(WHITE,.52+.44*f),1.5+f,18)
			if p.x>0 and p.x<1440 and p.y>0 and p.y<810:
				var u=smoothstep(0.,.32,salvo_clock)
				var arm=(boss+Vector2(-36,signf(p.y-boss.y)*71.)).lerp(p,u)
				if u<1.: draw_dashed_line(arm,p,Color(hot,.71),1.7,10.)
				draw_set_transform(arm,axis.angle())
				for side in [-1,1]:
					poly([-32,side*(13+11*u),3,side*(10+10*u),32,side*6,-20,side*6],INK)
					ln(-30,side*(13+11*u),3,side*(10+10*u),Color("9b99aa"),2)
					ln(-22,side*12,20,side*9,hot,3)
				plasma(4,Vector2(12,0),68*f,61*f,rim)
				reset_view()
	if battery:
		var at=Vector2(clampf(boss.x,151,1289),clampf(boss.y-157,134,624))
		panel(at.x-84,at.y-18,168,33,PANEL,hot)
		mid(at.x,at.y+5,BATTERY_NAMES[hamp_last],17,rim)

func core_telegraph():
	if arena==Arena.HAMP: draw_battery()
	# Brackets mark the same vertical band used for melee and projectile hits.
	if cd("rush_warn") or cd("rush"):
		var y=rush_y
		box(0,y-64,1160,128,Color("a618ad45"))
		for side in [-1,1]: ln(0,y+64*side,1160,y+64*side,Color("ff6ff9"),3)
		if cd("rush_warn"):
			panel(526,y-20,348,40,PANEL,Color("ff78ff"))
			mid(700,y+6,"突袭   /   纵向闪避     %.1f"%cd("rush_warn"),20)
	if plating>0 and arena!=Arena.HAMP:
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
		var at=Vector2(527+i%10*35,34+floori(i/10.)*35)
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
				"B": mid(x,y+6,key_text(KEY_B),14,c,28)
		ring(at,14,c,1.8,-PI/2,-PI/2+TAU*icons[i][1])
		if icons[i][2]:
			disc(at+Vector2(11,9),7,INK)
			mid(at.x+11,at.y+13,icons[i][2],11,WHITE,14)

var compact_hud=false

func status_obstructed(region):
	return region.has_point(pos) or (arena!=Arena.SWARM and region.has_point(boss))

func hud():
	var tint=frame_tint(kit.form)
	var padding=56. if compact_hud else 0.
	var region=Rect2(0,0,554+padding,(263 if zero_active() else 227)+padding)
	compact_hud=screen=="fight" and status_obstructed(region)
	draw_set_transform(-position,0.,Vector2.ONE*.93)
	if compact_hud:
		panel(24,18,466,57,Color(PANEL,.76),Color(tint,.65))
		player_health(39,28,248,10)
		bar(39,48,248,7,energy/MAX_EN,ICE)
		mid(331,40,ceili(hp),17,WHITE,69)
		mid(331,59,int(energy),15,ICE,69)
		mid(423,49,mode_title() if kit.form or zero_active() else frame_name(0),14,tint,118)
		for i in 4:
			var left=slot_delay(i)
			var sealed=roze and i in roze.sealed
			var x=40+109*i
			var c=RED if sealed else (ICE if left else MINT)
			box(x,67,100,3,c)
			var suffix="  ×" if sealed else ("  %.1f"%left if left>0 else "")
			mid(x+50,87,key_text(HAND_KEYS[i])+suffix,14,c,101)
	else: full_status(tint)
	draw_set_transform(-position)
	if screen=="fight" and not menu and not cutin_left:
		status_icons()
	combat_details()

func slot_delay(i):
	if i<3: return kit.slots[i]
	if zero_active(): return fusion.cooldown
	if special_mount(): return roze.mounts[kit.form]
	return kit.mount_cd[kit.form]

func player_health(x,y,w,h):
	var ratio=hp/MAX_HP
	var c=RED if ratio<=.25 else MINT
	bar(x,y,w,h,ratio,c)
	if cd("impact_red") and hp<MAX_HP:
		var k=smoothstep(.0,.39,cd("impact_red"))
		var span=minf(wound,MAX_HP-hp)*w/MAX_HP*k
		box(x+w*ratio,y,span,h,Color(GOLD if wound_guarded else RED,.94))
		box(x+w*ratio-1,y-2,2,h+4,Color(WHITE,k))

func full_status(tint):
	panel(24,19,510,90,PANEL,tint)
	portrait(kit.form,Vector2(71,64),35)
	label(120,46,frame_name(kit.form),21,tint)
	label(188,45,mode_title() if kit.form or zero_active() else "红色刀波",16,WHITE,129)
	var barrier_time=cd("barrier_cd")
	var barrier_ready=not barrier_time and energy>=BARRIER_COST
	var status=""
	var color=MINT
	if zero_active():
		var wait=fusion.shock if melee else fusion.gem_wait
		status=("雷爆" if melee else "宝石")+("  %.1f s"%wait if wait>.01 else "就绪")
	elif roze:
		status="LINK ×%d   %s 泽克"%[roze.links,key_text(KEY_5)]
		if kit.form==2:
			status=["等待解放","增幅 ×1","三连闪","免伤就绪" if roze.ward else "免伤 %d s"%ceili(roze.ward_time)][roze.sealed.size()]
		if roze.barrier>0: status="蜂群盾  %d"%ceili(roze.barrier)
		if roze.fusion: status="蓄能  %.1f s"%roze.fusion
		elif roze.linked: status="坍缩中"
		elif roze.disabled: status="停机  %.1f s"%roze.disabled
	elif fusion: status=key_text(KEY_5)+"  零露支援"
	elif support:
		status="LINK ×%d    "%support.links+(key_text(KEY_0)+" 露世" if not support.cooldown else "露世 %d s"%ceili(support.cooldown))
		color=Color("ffb1d5")
	else:
		status="护盾 %d s"%ceili(barrier_time) if barrier_time else ("护盾就绪" if barrier_ready else "护盾待充")
		color=MINT if barrier_ready else DIM
		if revived: status+="   已脱离"
	label(323,45,status,15,color,193,HORIZONTAL_ALIGNMENT_RIGHT)
	label(120,72,"HP",15)
	label(120,95,"EN",15,ICE)
	player_health(157,59,287,13)
	bar(157,84,287,9,energy/MAX_EN,Color("46baff"))
	if kit.form==3 and melee:
		var ready=not cd("water_guard") and energy>WATER_RESERVE
		var threshold=157+287*WATER_RESERVE/MAX_EN
		box(threshold,81,2,15,GOLD if ready else DIM)
	if not roze and not barrier_time and (not support or support.called): box(157+287*BARRIER_COST/MAX_EN,81,2,15,MINT)
	mid(484,72,ceili(hp),18)
	mid(484,95,int(energy),16,ICE)
	disc(Vector2(62,155),35,PANEL)
	ring(Vector2(62,155),32,GOLD,3,-PI/2,-PI/2+TAU*clampf(1-kit.swap_cd/kit.swap_duration,0.002,1))
	mid(62,163,key_text(KEY_Q) if kit.swap_cd<=0 else "%.1f"%kit.swap_cd,22,GOLD,65)
	for i in 4:
		var fixed=i==3
		var card=kit.mounts[kit.form] if fixed else kit.hand[i]
		var x=110+i*105+int(fixed)*9
		var cooldown=slot_delay(i)
		var special=fixed and (special_mount() or zero_active())
		var sealed=roze and i in roze.sealed
		var tether=cd("tether") and anchor_slot==i
		var cost=0 if special or tether else (Kit.MOUNT_COST if fixed else Kit.HAND_COST)
		var accent=tint if fixed else (GOLD if kit.grave.size()>=3 else MINT)
		if sealed: accent=RED
		elif cooldown>0 or card<0 and not special: accent=DIM
		elif energy<cost: accent=Color("ff9980")
		panel(x,118,99,72,Color(PANEL,.94),accent)
		if special: portrait(kit.form,Vector2(x+27,142),18)
		elif card>=0 and not sealed: paint_art(card,Vector2(x+27,142),36)
		mid(x+72,149,key_text(HAND_KEYS[i]),18,accent,52)
		var title=Kit.CARDS[card] if card>=0 else ("机载" if fixed else "空槽")
		if special: title="交闪零式" if zero_active() else ("完全解放" if roze.sealed.size()==3 else Rig.MOUNTS[kit.form])
		if sealed: title="封锁"
		elif tether: title="突进"
		elif cooldown>0: title="%.1f s"%cooldown
		elif card>=0 and energy<cost: title="%d EN"%cost
		elif not fixed and kit.ephemeral[i]: disc(Vector2(x+9,127),3,GOLD)
		mid(x+49,181,title,15,accent if sealed or cooldown or tether or energy<cost else WHITE,96)
	if zero_active():
		panel(110,195,424,29,PANEL,tint)
		for j in 2:
			var x=121+j*209
			var count=fusion.force_layers if j else fusion.tempo
			var c=Color("ff98aa") if j else MINT
			label(x,216,"伤害" if j else "攻速",15,c)
			for k in 6: box(x+49+k*23,206,19,8,c if k<count else Color("364d60"))

# Share the same loss trail and contact glint across standard and secret bosses.
func boss_meter(x,y,w,h,ratio,accent,maximum):
	var value=clampf(ratio,0.,1.)
	var edge=x+w*value
	bar(x,y,w,h,value,accent)
	if old_health>boss_hp:
		box(edge,y,w*minf(1.-value,(old_health-boss_hp)/maximum),h,Color("ff9864"))
	if cd("damage_window") and old_health>boss_hp:
		box(edge-1.5,y-1,3,h+2,WHITE)
		var glow=cd("big_hit")/.24
		if glow>0: plasma(4,Vector2(edge,y+h*.5),89.*glow,41.*glow,GOLD)

func combat_windows():
	var windows=[]
	if kit.form==3 and melee:
		var wait=cd("water_guard")
		var ready=not wait and energy>WATER_RESERVE
		windows.append(["护体 %d s"%ceili(wait) if wait else ("护体就绪" if ready else "护体待充"),MINT if ready else DIM,1.-wait/WATER_COOLDOWN])
	if cd("surge") and kit.form==3:
		windows.append(["怒潮 +%d%%"%ceili(cd("surge")*75),ICE,cd("surge")*.5])
	if cd("riposte"):
		windows.append(["反击 +%d%%"%int((65 if cd("perfect_guard") else 40)*boost()),GOLD,cd("riposte")/COUNTER_TIME])
	if cd("slip"): windows.append(["追击 +%d%%"%int(20*boost()),MINT,cd("slip")/PERFECT_SLIP])
	for i in windows.size():
		var x=(510. if compact_hud else 23.)+i*112.
		var y=88. if compact_hud else (217. if zero_active() else 184.)
		var row=windows[i]
		panel(x,y,105,27,Color(PANEL,.84))
		mid(x+52,y+19,row[0],15,row[1],101)
		box(x,y+25,105*row[2],2,row[1])

func combat_clock():
	var clean=clean_flight()
	var x=891 if clean else 1034
	panel(x,19,1415-x,52,Color(PANEL,.91))
	if clean:
		var msg="无伤中断" if cd("clean_lost") else ("无伤  +%d%%"%roundi(100.*clean_gain()) if clean_bonus else "无伤  %d / 15"%int(clean_time))
		mid(963,50,msg,16,GOLD if clean_bonus else (RED if cd("clean_lost") else ICE),133)
		box(910,59,108,3,NAVY)
		box(910,59,108*(1. if clean_stacks()==6 else fmod(clean_time,CLEAN_TIME)/CLEAN_TIME),3,GOLD if clean_bonus else MINT)
		ln(1034,30,1034,59,Color("35506b"))
	var price=dash_price()
	var c=MINT if not price else (GOLD if energy>=price else DIM)
	var msg="闪避就绪"
	if price: msg="闪避 %.1f s  %d EN"%[ceilf(cd("dash_cd")*10.)/10.,price]
	elif roze and kit.form==2:
		var left=(3 if roze.sealed.size()>=2 else 2)-(roze.extra+1 if cd("dash_cd") else 0)
		msg="闪避 ×%d"%left
	if price:
		mid(1119,51,msg,15,c,165)
	else:
		for i in 2:
			var dx=1063+i*7
			ln(dx,38,dx+6,45,c,2.4)
			ln(dx,52,dx+6,45,c,2.4)
		mid(1133,51,msg,16,c,110)
	ln(1207,30,1207,59,Color("35506b"))
	headline(1224,53,"%02d:%02d"%[int(t/60),int(t)%60],23)
	mid(1357,51,key_text(KEY_TAB)+"  暂停",15,DIM,105)

func wound_edges():
	var k=cd("impact_red")/.52
	var tint=GOLD if wound_guarded else RED
	var strength=k*k*clampf(wound/360.,.4,1.)*(.52 if wound_guarded else 1.)
	# A gradient weighted toward the incoming side keeps the centre clear.
	for side in 4:
		var d=Vector2.RIGHT.rotated(side*PI*.5)
		var tangent=d.orthogonal()
		var edge=Vector2(720.,405.)+d*(720. if side%2==0 else 405.)
		var along=tangent*(405. if side%2==0 else 720.)
		var hot=maxf(0.,wound_axis.dot(d))
		var depth=d*(21.+87.*hot)
		var c=Color(tint,strength*(.24+.61*hot))
		var fade=Color(tint,0.)
		draw_polygon(PackedVector2Array([edge-along,edge+along,edge+along-depth,edge-along-depth]),PackedColorArray([c,c,fade,fade]))

func combat_details():
	if screen=="fight" and not menu and not cutin_left:
		combat_clock()
		combat_windows()
		if cd("note") and not cd("pulse"):
			var w=clampf(font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38.,150.,604.)
			var y=144 if compact_hud else 107
			if Rect2(420.,y-60.,600.,112.).has_point(pos): y=684
			panel(720-w*.5,y-22,w,32,Color("071326d9"))
			mid(720,y,notice,16,WHITE,w-16.)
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
	boss_meter(166,768,1108,12,boss_hp/max_health,accent,max_health)
	var edge=166+1108*boss_hp/max_health
	if az and phase==1:
		var gate=166+1108*AZ_LIMIT/AZ_HP
		box(gate-2,766,4,16,WHITE)
		poly([gate-5,762,gate+5,762,gate,767],GOLD)
	if cd("damage_window")>0:
		var opacity=minf(1,cd("damage_window")*4)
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

func glow_sector(v,c):
	for i in 3:
		draw_rect(Rect2(v-Vector2(110,64),Vector2(220,128)).grow(2.+3.*i),Color(c,.35-.1*i),false,2.)

func select_ui():
	box(0,0,1440,810,Color("071323bb"))
	var p=get_local_mouse_position()
	if menu=="wheel":
		var center=Vector2(720,401)
		ring(center,265.,Color(ICE,.31),2.)
		for i in 60:
			var axis=Vector2.UP.rotated(i*TAU/60.)
			draw_line(center+axis*253,center+axis*260,Color(ICE,.42),1.5)
		var hover=wheel_pick(p)
		var extra=support_sector()
		disc(center,94,PANEL)
		ring(center,94,GOLD,2)
		mid(720,397,"LINK ×%d"%support.links if support else "即时换装",23)
		mid(720,430,key_text(KEY_Q)+"  取消",16,GOLD)
		for f in [1,2,3,4,extra]:
			var v=sector_pos(f)
			var c=Color(Kit.TINT[f]) if f in [1,2,3,4] else (Color("ff86ba") if support else ICE)
			var state=""
			var skill=""
			var title=""
			var data=[]
			if f in [1,2,3,4]:
				state=kit.blocked(f)
				if (lesson==3 and f!=1) or (lesson==9 and f!=2) or (lesson==10 and f!=4): state="未开放"
				title=key_text(MODES[f-1])+"  "+Kit.FORMS[f]+"  ×%d"%kit.stock[f]
				skill=ROUTES[kit.form][f] if kit.form and f!=kit.form and not roze else Kit.TRAIT[f]
				if not state: state=Kit.CARDS[kit.mounts[f]]
			elif f==5 and fusion:
				title=key_text(KEY_5)+"  零露"
				skill="增益 ×2  ·  易伤 +50"
				state="已装备" if zero_active() else "机甲封锁  ·  连刀解除"
				data=ZERO_FACE
				c=Color("a5f5ff")
			elif f==5:
				title=key_text(KEY_5)+"  泽克"
				skill="消耗 1 LINK"
				state="禁限解放" if support.links>=2 else "需要 2 LINK"
				data=[ZEKE_ART,Rect2(488,12,280,280)]
			elif support:
				title=key_text(KEY_0)+"  露世"
				skill="LINK +1"
				state="冷却 %.1f s"%support.cooldown if support.cooldown else ("蜂群护盾" if support.called else "首次召唤回满生命")
				data=[ROZE_PORTRAIT,ROZE_FACE]
			else:
				title=key_text(KEY_0)+"  零衣"
				skill="解甲拔刀"
				state="已出战" if not kit.form else ("冷却 %.1f s"%kit.swap_cd if kit.swap_cd else "脱离当前机甲")
			if hover==f:
				draw_line(center.direction_to(v)*96+center,v,c,2.)
				glow_sector(v,c)
			panel(v.x-110,v.y-64,220,128,NAVY if hover==f else PANEL,c)
			portrait(f if f<5 else 2,v+Vector2(-66,-12),32,true,data)
			mid(v.x+36,v.y-22,title,18,c,142)
			mid(v.x+36,v.y+8,skill,14,ICE,142)
			mid(v.x,v.y+43,state,16,WHITE if hover==f else DIM,210)
		mid(720,766,"点击头像换装    ·    右键取消",16,ICE)
		return
	var recover=menu in ["recover_form","gate_frame"]
	var title={"gate_card":"双纽闪门   /   选择回收魔法","gate_frame":"双纽闪门   /   选择配对机甲","zero_search":"零露   /   选择登场魔法","zero_slot":"零露   /   选择要替换的手牌","search":"交闪   /   检索魔法","recover_card":"回收魔法","recover_form":"回收机甲","base":"大力神基地  /  回收魔法"}[menu]
	var subtitle="剩余 %d 次   ·   立即填槽，满槽时预留"%searches
	if menu=="base": subtitle="还可回收 %d 张，洗回牌库"%selects
	if recover: subtitle="回收并解除换装冷却" if return_form else "恢复一次可用次数，原有冷却保留"
	if menu=="zero_search": subtitle="从牌库选择一张魔法立即入手。使用连刀可以解除机甲封锁。"
	if menu=="zero_slot": subtitle="换入"+Kit.CARDS[kit.reserve.front()]+"，原手牌洗回牌库。右键可改为预留。"
	if menu in ["gate_card","gate_frame"]:
		subtitle="已回收 %d 组   /   每组恢复 200 HP   ·   右键结束"%gate_pairs
		if recover: subtitle=Kit.CARDS[gate_spell]+"   +   机甲    /    "+subtitle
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
		if menu=="zero_slot":
			var card=kit.hand[id]
			paint_art(card,Vector2(x+38,y+37),58)
			mid(x+148,y+45,key_text(HAND_KEYS[id])+"  "+Kit.CARDS[card],17,WHITE,159)
			if hover: tip=Kit.DESC[card]
			continue
		var n=kit.used[id] if recover else (kit.deck.count(id) if menu in ["search","zero_search"] else kit.grave.count(id))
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
		if i==13 and not zero_selected:
			panel(x,y,580,65,NAVY,DIM)
			label(x+22,y+39,"双纽闪门    /    选择零露支援后可以携带",17,DIM)
			continue
		var hover=r.has_point(get_local_mouse_position())
		if hover and artwork.has(i): preview=i
		panel(x,y,580,65,Color("214564") if hover else NAVY,MINT if counts[i] else DIM)
		paint_art(i,Vector2(x+38,y+32),56)
		label(x+78,y+25,Kit.CARDS[i],20,MINT)
		label(x+267,y+25,"闪刀亚式 - 双纽闪门" if i==13 else ("回收设施" if i>=10 else "手牌"),14,ICE)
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

var guide_page=0
const GUIDE_TABS=[Rect2(408,101,156,44),Rect2(574,101,156,44)]
const RESUME=Rect2(1058,99,205,48)

func pause_flight():
	guide_page=0
	super()

func guide_input(event):
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	if key in [KEY_LEFT,KEY_RIGHT]:
		guide_page=1-guide_page
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index==1:
		if RESUME.has_point(event.position):
			screen="fight"
			return true
		for i in GUIDE_TABS.size():
			if GUIDE_TABS[i].has_point(event.position):
				guide_page=i
				return true
	return false

func fit_label(x,y,msg,size,c,width):
	var actual=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var fitted=mini(size,floori(size*width/maxf(1.,actual)))
	label(x,y,msg,maxi(12,fitted),c,width)

func guide():
	box(0,0,1440,810,Color("030f21c9"))
	panel(132,70,1176,672,Color("081729fc"),MINT)
	label(177,134,"战术暂停",34)
	var pointer=get_local_mouse_position()
	for i in GUIDE_TABS.size():
		var r=GUIDE_TABS[i]
		var hot=guide_page==i
		panel(r.position.x,r.position.y,r.size.x,r.size.y,MINT if hot else NAVY,ICE if r.has_point(pointer) else Color.TRANSPARENT)
		mid(r.get_center().x,130,"操作与武装" if not i else "战斗机制",18,INK if hot else WHITE)
	label(751,129,"←  →   切页",15,DIM)
	panel(RESUME.position.x,RESUME.position.y,RESUME.size.x,RESUME.size.y,LIME if RESUME.has_point(pointer) else MINT)
	mid(RESUME.get_center().x,131,key_text(KEY_TAB)+"   继续战斗",18,INK,190)
	ln(177,169,1263,169,Color("314d67"))
	ln(702,203,702,586,Color("314d67"))
	if guide_page==0:
		guide_controls()
		guide_loadout()
	else: guide_rules()
	panel(174,611,1090,53,NAVY)
	var hint=encounter_help()
	if not hint:
		if arena==Arena.AZALEA: hint="生命降到 30% 时换装。镰刃内圈安全，绕后破盾，干扰波可打断双瞳齐射。"
		else: hint="%s 回收    ·    墓地满 12 张时按 %s，洗回 6 张发动联合轰击。"%[key_text(KEY_G),key_text(KEY_B)]
	fit_label(198,645,hint,17,MINT,1040)
	label(180,709,"M   "+("打开声音" if audio.muted else "静音"),16,ICE)
	label(347,709,"N   音乐 "+("关" if audio.music_off else "开"),16,ICE)
	label(527,709,"V   换装特写 "+("开" if show_intros else "关"),16,ICE)
	label(1025,709,"Backspace   返回整备",17,GOLD,235,HORIZONTAL_ALIGNMENT_RIGHT)

func guide_controls():
	var rows=[
		["%s %s %s %s"%[key_text(KEY_W),key_text(KEY_A),key_text(KEY_S),key_text(KEY_D)],"鼠标瞄准，"+key_text(KEY_CTRL)+" 低速，擦弹补给"],
		[key_text(KEY_SPACE),"提前闪避每剩 1 秒消耗 600 EN"],
		[key_text(KEY_E),"格挡反击  /  被抓后连按三次"+key_text(KEY_SPACE) if arena==Arena.ZEKE else "格挡后下一击 +40%，精准 +65%"],
		[key_text(KEY_X),"切换 A / B 模式，本体除外"],
		[key_text(-1)+" / "+key_text(-2),["剑斩 / 蓄力重斩","自瞄 / 激光蓄力至 1.1 秒" if melee else "追踪导弹 / 爆裂弹","剑斩 / 爆炎十字" if melee else "火焰刀波 / 持续喷火","斩击 / 回旋水刃" if melee else "连射 / 蓄力水炮","重拳 / 蓄力重拳" if melee else "飞拳 / 飞拳散射"][kit.form]],
		["轻轻重 / 轻重轻","瞬发满蓄重斩 / 回旋清弹"],
		[key_text(KEY_Q)+" 换装",key_text(KEY_0)+(" 露世   /   "+key_text(KEY_5)+" 泽克" if support else " 解甲拔刀")],
		["%s  %s  %s / %s"%[key_text(KEY_1),key_text(KEY_2),key_text(KEY_3),key_text(KEY_4)],"手牌 −150 EN / 机载 −450 EN"],
	]
	if fusion: rows[6][1]=key_text(KEY_5)+" 零露   /   使用连刀解除封锁"
	if zero_active():
		rows[2][1]="格挡后下一击 +80%，精准 +130%"
		rows[4][1]="长按连斩 / 蓄力雷爆，冷却 10 秒" if melee else "刀波与追踪晶石 / 蓄力连斩"
		rows[5]=["轻轻重","瞬发蓄力斩，刀波最多分裂三次"]
		rows[7][1]="手牌 −150 EN / 交闪零式不耗能"
	if special_mount():
		rows[7][1]="手牌 −150 EN / 机载不耗能" if not kit.form else "手牌 −150 EN / 歼星炮命中耗尽 EN"
		if kit.form==0:
			rows[4][1]="红刃连斩 / 蓄力重斩"
		else:
			rows[1][1]="连续闪避 %d 次，超出后消耗能量"%(3 if roze.sealed.size()>=2 else 2)
			rows[4][1]="连斩 / 蓄力分裂刀波" if melee else "齐射 / 突进斩，满蓄 1.1 秒"
			rows[5]=["三连斩" if melee else "满蓄命中","穿身追斩" if melee else "三机锁定激光"]
	for i in rows.size():
		var y=226+i*49
		fit_label(183,y,rows[i][0],17,GOLD,151)
		fit_label(346,y,rows[i][1],17,WHITE,334)

func guide_loadout():
	label(738,226,"当前武装   /   "+frame_name(kit.form),21,MINT)
	label(956,225,"牌库 %d    墓地 %d    回收 %d%%"%[kit.deck.size(),kit.grave.size(),supply],15,ICE,300,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		var id=kit.hand[i] if i<3 else kit.mounts[kit.form]
		var y=279+i*87
		if roze and i in roze.sealed:
			label(816,y,key_text(HAND_KEYS[i])+"    已封锁，换装解除",18,RED)
			continue
		if i==3 and zero_active():
			portrait(0,Vector2(762,y+9),28)
			label(816,y,key_text(KEY_4)+"    交闪零式    /    50 s",18,GOLD)
			label(816,y+31,"虚化合斩并清除敌弹。每次受伤延长 5 秒。",15)
			continue
		if i==3 and special_mount():
			portrait(kit.form,Vector2(762,y+9),28)
			label(816,y,key_text(KEY_4)+"    "+Rig.MOUNTS[kit.form]+("   50 s" if kit.form==0 else "   装备后 15 s  /  冷却 45 s"),19,GOLD)
			label(816,y+31,"护盾 1500，5 秒内衰减至零" if kit.form==0 else "依次增伤、三闪、免伤与歼星炮。易伤 +50 常驻",15)
			continue
		if id>=0: paint_art(id,Vector2(762,y+9),55)
		label(816,y,key_text(HAND_KEYS[i])+"    "+(Kit.CARDS[id] if id>=0 else "空槽"),19,GOLD)
		if id>=0: fit_label(816,y+31,Kit.DESC[id],15,WHITE,447)

func guide_rules():
	var notes=[
		["格挡与护体","格挡前 0.5 秒免伤。雫空 B 每 15 秒可护体一次。","保留 500 EN，每 1.5 EN 抵消 1 点伤害。"],
		["异色标记","每枚异色标记增伤 %d%%，新标记延长旧标记 3 秒。"%int(30*boost()),"标记持续 12 秒，冷却 24 秒。"],
		["无伤加成","每 15 秒伤害和回能提高 %d%%，上限 %d%%。"%[int(5*boost()),int(30*boost())],"生命受损时重置。完全格挡或吸收可保留加成。"],
		["紧急脱离","致命伤消耗 %d EN 抵挡，冷却 %d 秒。"%[BARRIER_COST,BARRIER_COOLDOWN],"护盾不可用时可脱离机甲一次，零衣满血回场。"],
		["换装与回收","按 %s 换装，按 %s 回收魔法与机甲。"%[key_text(KEY_Q),key_text(KEY_G)],"墓地满 12 张时按 %s，洗回 6 张发动联合轰击。"%key_text(KEY_B)],
		["当前武器",Kit.TRAIT[kit.form],"按住重击蓄力。轻、轻、重可快速接蓄力斩。"]]
	if fusion:
		notes[3]=["零露支援","每次受伤额外承受 50 点，增益翻倍。","登场自选魔法。双纽闪门每回收一组恢复 200 HP。"]
		if zero_active(): notes[5]=["流晶连斩","近战命中攻速 +1，挥空 −1。","远程命中伤害 +1，落空 −2。各最多 6 层。"]
	elif support:
		notes[3]=["露世支援","每 60 秒可召唤，LINK +1。首次召唤回满生命。","首次致命伤自动呼叫。露世有 2 LINK 时可按 %s 换装泽克。"%key_text(KEY_5)]
		if roze and kit.form==2: notes[5]=["禁限解放","第三次解放后蓄能 3 秒，锁定生命最高的敌人。","解体后停机 10 秒。"]
		elif roze: notes[5]=["蜂群护盾","护盾吸收至多 1500 点伤害，持续 5 秒。","露世没有紧急脱离，生命耗尽即战败。"]
	if kit.form==3:
		notes[5]=["怒潮","受击后 2 秒内增伤逐渐衰减。","斩击附带分裂巨浪，蓄力回旋三轮散射。" if melee else "轻击留下水印，蓄力引爆。换装清除水印。"]
	elif kit.form==4:
		notes[5]=["碎片","近战散出 5 至 6 发，蓄力重击散出 7 至 8 发。","飞拳命中后散出 1 至 3 发。"]
	for i in notes.size():
		var x=181 if i<3 else 744
		var y=224+(i%3)*134
		label(x,y,notes[i][0],20,MINT)
		for j in 2: fit_label(x,y+35+j*28,notes[i][1+j],16,WHITE if j==0 else ICE,497)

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
	var last=lesson==LESSONS.size()-1
	var k=smoothstep(.23,.68,finish_age)
	if k<=0: return
	var tint=Color(MINT,k)
	var y=667.+18.*(1.-k)
	panel(394,y,652,89,Color(PANEL,k*.95),tint)
	label(421,y+37,("飞行训练完成" if last else "完成   /   "+LESSONS[lesson][0]),21,tint)
	var cards=[]
	for id in LESSONS[lesson][4]: cards.append(Kit.CARDS[id])
	var note="解锁   "+"、".join(cards)
	if lesson==10: note="异色追击 +30%    ·    旧标记延长 3 秒"
	label(421,y+67,"未能保存进度" if progress_error else note,16,Color(ICE,k))
	mid(899,y+53,"Enter   选择章节" if last else "Enter   "+LESSONS[lesson+1][0]+"   〉",19,Color(WHITE,k),280)
	mid(720,y+116,"Esc   返回大厅",14,Color(ICE,k))

func draw_interrupt():
	var k=1.-cd("jam_break")/.79
	var c=Color(MINT,minf(1.,(1.-k)*4.))
	for j in 12:
		var a=TAU*j/12.+k*.32
		var r=72+93*(1.-pow(1.-k,3.))
		ring(interrupt_at,r,c,3.,a,a+.32)
		var axis=Vector2.RIGHT.rotated(a)
		draw_line(interrupt_at+axis*(r-28),interrupt_at+axis*(r-8),c,2.)
	for side in [-1,1]:
		var v=Vector2(44,side*44)*(1.+k*.4)
		draw_line(interrupt_at-v,interrupt_at+v,Color(INK,c.a),11.)
		draw_line(interrupt_at-v,interrupt_at+v,c,6.)
	var p=Vector2(clampf(interrupt_at.x,125,1315),maxf(182,interrupt_at.y-124-17*k))
	panel(p.x-89,p.y-24,178,42,Color(PANEL,c.a),c)
	mid(p.x,p.y+5,"蓄力中断",22,c)

func range_world():
	if lesson==0:
		if successes>=GATES.size(): return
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
			mid(280,524,key_text(KEY_SPACE)+"  现在！" if lesson==5 else key_text(KEY_E)+"  格挡",25,GOLD)
	if lesson==10 and active_marks(boss_mark).has(3):
		ring(boss,114.,Color(Kit.TINT[3]),3.,-PI/2,-PI/2+TAU*minf(1.,(boss_mark.marks[3]-t)/MARK_TIME))
	if lesson==11:
		bar(783,164,439,12,boss_hp/TRIAL_HP,RED)
		label(1246,178,"%d"%ceili(boss_hp),21,WHITE)

func range_hud():
	if menu!="": return
	var shot=key_text(-1)
	var heavy=key_text(-2)
	var q=key_text(KEY_Q)
	var hand=key_text(KEY_1)
	var mount=key_text(KEY_4)
	var tips=[
		["  ".join([key_text(KEY_W),key_text(KEY_A),key_text(KEY_S),key_text(KEY_D)]),"飞入发光航标    %d / 3"%successes,"零衣的受击点是身前的白点"],
		[shot,"瞄准训练机，刀波命中 %d / 3"%successes,"零衣每次挥刀都会发出刀波"],
		[heavy,"按住蓄力，松开使出突进重斩","也可用轻击、轻击、重击快速连招"],
		[q+"  →  "+hand,"打开轮盘，换装飒天","飒天擅长追踪和闪避，切到 B 模式会自动瞄准"],
		[key_text(KEY_W)+" / "+key_text(KEY_S),"等红线锁定，再上下移动    %d / 2"%successes,"连续避开两次射击"],
		[key_text(KEY_SPACE),"松开方向键，子弹进入金色区时闪避","飒天闪避冷却只有 0.9 秒"],
		[key_text(KEY_E),"接近时格挡，挡住后松开","前 0.5 秒完全格挡，雫空的防御衰减更慢"],
		[hand,"用手牌发射虎鲨炮","手牌消耗 150 EN，机载魔法消耗 450 EN"],
		[hand,"发动交闪，选取干扰波","蓄力时打断主炮，可以截停激光"],
		[q+"  →  "+key_text(KEY_2),"换装燎里","燎里擅长近身爆发，蓄力重击打出爆炎十字"],
		[key_text(KEY_G),"打开回收，选择飒天","回收能修复机甲并将墓地魔法洗回牌库"],
		[q,"任选一台机甲","实战演练    ·    换装、用手牌，再击毁训练机"]]
	var row=tips[lesson]
	if lesson==7 and summary.mounts and not summary.hands: row[1]="发射虎鲨炮"
	if lesson==2 and hold_time>=.55: row[1]="松开重击，突进！"
	if lesson==7 and summary.hands and not summary.mounts: row=[mount,"释放矢量冲击波","飒天的机载魔法能拦截来弹"]
	if lesson==8 and kit.hand[0]==3: row=[hand,"打断正在蓄力的主炮","主炮被打断后会短暂免疫干扰"]
	if lesson==9 and kit.form==2:
		row=[shot,"贴近训练机，斩中目标","点燃的刀刃会在命中时引爆"] if cd("blaze") else [mount,"发动烈火再燃","燎里用强化斩追击近处目标"]
	if lesson==10:
		if successes==1: row=[shot,"用雫空射击，给目标挂上蓝色标记","雫空擅长防御，受击后有两秒增伤"]
		elif successes==2:
			row=[q+"  →  "+mount,"趁蓝色标记还在，换装魁奈","魁奈的飞拳命中会散出碎片"]
			if kit.form==4: row=[shot,"用飞拳命中蓝色标记","每枚异色标记增伤 30%，新标记给旧标记续 3 秒"]
	if lesson==11 and summary.swaps:
		row=[shot,"击毁训练机","切换机甲追击标记，叠加伤害"] if summary.hands else [hand,"使用一张手牌","注意躲避来弹"]
	if cd("note")>0 and lesson in [4,5,6]: row[2]=notice
	var c=frame_tint(kit.form)
	panel(408,39,624,101,PANEL,c)
	portrait(kit.form,Vector2(466,89),34)
	label(520,77,"%02d / %02d     %s    ·    %s"%[lesson+1,LESSONS.size(),frame_name(kit.form),LESSONS[lesson][0]],16,c)
	label(520,115,row[1],22,WHITE,468)
	bar(409,137,621,3,(lesson+1.)/LESSONS.size(),c)
	if screen=="pause": return
	var w=clampf(float(str(row[0]).length())*14+48.,102.,360.)
	panel(720-w*.5,666,w,45,NAVY,GOLD)
	mid(720,697,row[0],21,GOLD,w-12.)
	mid(720,748,row[2],18,INK,890)
	mid(720,746,row[2],18,WHITE,890)
	mid(1298,768,key_text(KEY_TAB)+"  暂停    /    退格  重练",14,ICE,270)
