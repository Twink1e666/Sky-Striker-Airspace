extends "res://silver_art.gd"

const BACK_BUTTON=Rect2(1193,39,170,47)
const LAUNCH_BUTTON=Rect2(1054,675,308,68)
const AGAIN_BUTTON=Rect2(794,632,388,67)
const EXIT_BUTTON=Rect2(263,632,239,67)
const KEY_ART=[ROZE_ART,ZEKE_ART,HAMP,AZ_CARDS[0],CAM_ART,AZ_CARDS[0],SPEC_ART]
var focus_stage=0
var view_easy=false
const RECORD_TABS=[Rect2(1021,40,134,45),Rect2(875,40,134,45)]

func trophy_count(book=null):
	if book==null: book=logbook
	var count=mini(1,book.rush)
	for i in 7:
		count+=int(bool(book.clears & (1<<i)))+int(bool(book.flawless & (1<<i)))
	return count

func lobby_route():
	return ["第 %02d 战"%(unlocked_stage+1),TITLES[unlocked_stage]]

func lobby_score():
	return "%02d  /  15"%trophy_count()

func choose_home(i):
	selected=0
	audio.cue("select")
	match i:
		0:
			if checkpoint<LESSONS.size(): train(checkpoint)
			else:
				focus_stage=unlocked_stage
				screen="route"
		1:
			start_lab()
			console_open=true
		2:
			focus_stage=0
			screen="raid"
		3: train(0)

func stage_rect(i):
	return Rect2(74,128+i*56,433,50) if screen=="raid" else Rect2(74,128+i*76,433,66)

func show_stage(id):
	if screen=="route" and id>unlocked_stage: return
	if screen=="raid":
		if id>=8:
			if secrets & (1<<(id-8)):
				if id==8: start_malice()
				elif id==9: start_pearl()
				else: start_castle()
			return
		start_route(0 if id==7 else id,"rush" if id==7 else "duel")
	else: start_route(id,"story")

func action_text():
	if screen=="lose":
		if run_kind=="rush": return "从首战开始"
		if arena==Arena.SWARM: return "重试道中"
		return "重试首领战"
	if run_kind=="duel": return "选择其他首领"
	if chapter==Stage.SPECTRA: return "查看成就与统计"
	return "下一战   /   "+TARGETS[chapter+1] if run_kind=="rush" else "下一章   /   "+TITLES[chapter+1]

func advance_result():
	if screen=="lose":
		if run_kind=="rush": start_route(0,"rush")
		elif arena==Arena.SWARM: start_route(chapter,"story")
		else:
			incoming_hp=MAX_HP
			start_target()
	elif run_kind=="duel":
		prepare()
		focus_stage=chapter
		screen="raid"
	elif chapter==Stage.SPECTRA:
		prepare()
		view_easy=easy_mode
		screen="records"
	elif run_kind=="rush":
		incoming_hp=minf(MAX_HP,hp+300)
		chapter+=1
		start_target()
	else:
		prepare()
		focus_stage=chapter+1
		screen="route"

func _input(event):
	if screen=="bindings":
		binding_input(event)
		return
	if screen=="pause" and event is InputEventKey and event.pressed and not event.echo and event.keycode==bindings.codes[bindings.ACTIONS.find(KEY_TAB)]:
		screen="fight"
		return
	if screen=="fight" and (not lab or not console_open) and gate_time<=0:
		if not (event is InputEventMouseButton and menu!=""):
			event=bindings.translate(event,cursor_at if cursor_at!=null else get_local_mouse_position())
			if event==null or (menu!="" and event is InputEventMouseButton): return
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var mouse=event.button_index if event is InputEventMouseButton and event.pressed else 0
	var p=event.position if event is InputEventMouse else Vector2(-10,-10)
	var confirm=key in [KEY_ENTER,KEY_KP_ENTER]
	if screen=="ready" and not drawer and not preview_form and not preview:
		if mouse==1 and AVATAR.has_point(p):
			if zero_selected: set_zero(false)
			elif roze_selected or not roze_available(): set_zero(true)
			else: roze_selected=true
			save_log()
			audio.cue("select")
			return
		if key==KEY_F2:
			choose_home(2)
			return
		if key==KEY_B:
			screen="build"
			return
		if key in [KEY_H,KEY_J]: return
		if key==KEY_T:
			train(0)
			return
		if mouse==1 and DIFFICULTY_BUTTON.has_point(p):
			switch_difficulty()
			return
		if mouse==1 and MISSION.has_point(p):
			view_easy=easy_mode
			screen="records"
			return
	if screen in ["route","raid","records"]:
		if key==KEY_ESCAPE or mouse==2 or (mouse==1 and BACK_BUTTON.has_point(p)):
			screen="ready"
			return
		if key in [KEY_M,KEY_N]:
			super(event)
			return
		if screen=="records":
			if key in [KEY_LEFT,KEY_RIGHT]: view_easy=not view_easy
			if mouse==1:
				for i in RECORD_TABS.size():
					if RECORD_TABS[i].has_point(p): view_easy=bool(i)
			return
		var cap=7+SECRET_TITLES.size() if screen=="raid" else unlocked_stage
		if key in [KEY_DOWN,KEY_UP] or mouse in [4,5]:
			var previous=focus_stage
			focus_stage=posmod(focus_stage+(1 if key==KEY_DOWN or mouse==5 else -1),cap+1)
			# Wrapping upward from the first row goes to the last playable entry.
			if screen=="raid" and not previous and focus_stage==cap:
				while focus_stage>=8 and not (secrets & (1<<(focus_stage-8))): focus_stage-=1
		if mouse==1:
			for i in cap+1:
				if stage_rect(i).has_point(p):
					focus_stage=i
					audio.cue("select")
					return
		if confirm or (mouse==1 and LAUNCH_BUTTON.has_point(p)): show_stage(focus_stage)
		return
	if run_kind and screen in ["win","lose"]:
		if finale>0:
			if confirm or mouse==1: finale=0.
			return
		if key==KEY_ESCAPE or mouse==2 or (mouse==1 and EXIT_BUTTON.has_point(p)): prepare()
		elif confirm or (mouse==1 and AGAIN_BUTTON.has_point(p)): advance_result()
		elif key==KEY_B:
			prepare()
			screen="build"
		return
	if run_kind and screen=="fight" and gate_time>0:
		if event is InputEventMouseMotion: cursor_at=p
		if confirm or mouse==1: gate_time=0.
		if key in [KEY_TAB,KEY_ESCAPE,KEY_M,KEY_N]: super(event)
		return
	super(event)
	if screen=="route" and lesson<0: focus_stage=unlocked_stage

func _draw():
	if screen=="bindings":
		reset_view()
		lobby_art()
		binding_view()
		return
	if screen in ["route","records","raid"]:
		material.set_shader_parameter("clock",real_t)
		reset_view()
		lobby_art()
		box(0,0,1440,810,Color("040c20df"))
		menu_header()
		if screen=="records": record_screen()
		else: stage_screen()
		return
	if run_kind and screen=="fight" and gate_time>0 and (chapter in [Stage.PAIR,Stage.SPECTRA] or enraged):
		reset_view()
		material.set_shader_parameter("clock",real_t)
		landscape(t)
		if enraged: zeke_world()
		else: ace_world()
		arrival_banner()
		return
	super()
	if run_kind and screen=="fight" and gate_time>0:
		reset_view()
		arrival_banner()

func nav_button(rect,caption,accent,primary=false):
	var hot=rect.has_point(get_local_mouse_position())
	var lit=hot or primary
	panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,(WHITE if hot else accent) if lit else NAVY,accent)
	var c=INK if lit else WHITE
	mid(rect.get_center().x-5,rect.get_center().y+7,caption,19,c,rect.size.x-30)
	arrow(rect.end.x-20,rect.get_center().y,1,c)

func menu_header():
	var names={"route":["主线游戏","STORY"],"raid":["首领挑战","BOSS"],"records":["成就与统计","RECORDS"]}
	box(75,48,5,38,LIME)
	label(98,80,names[screen][0],34)
	headline(316,77,names[screen][1],21,ICE)
	ln(74,104,1362,104,Color("415977"))
	if screen=="records":
		for i in RECORD_TABS.size():
			var rect=RECORD_TABS[i]
			var c=EASY_TINT if i else HARD_TINT
			var active=bool(i)==view_easy
			var hot=rect.has_point(get_local_mouse_position())
			panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,c if active else NAVY,c if hot or active else DIM)
			mid(rect.get_center().x,70,"EASY" if i else "HARD",19,INK if active else (c if hot else ICE),127)
	else:
		label(982,70,"难度",17,ICE)
		headline(1049,73,"EASY" if easy_mode else "HARD",26,EASY_TINT if easy_mode else HARD_TINT)
	nav_button(BACK_BUTTON,"ESC   大厅",LIME)

func stage_art(id,x,y,w,h):
	if id==7:
		for j in 7:
			var tex=AZ_CARDS[1] if j==5 else KEY_ART[j]
			var cx=[746,614,570,697,709,503,513][j]
			story_panel(tex,x+(w-21)*j/7.,(w-21)/7.+21,y,h,21,Vector2(cx-113,36),1.65,1.)
		return
	if id==Stage.PAIR:
		story_panel(AZ_CARDS[0],x,w*.5+43,y,h,43,Vector2(229,0),1.92,1.)
		story_panel(CAM_ART,x+w*.5,w*.5,y,h,43,Vector2(245,0),1.92,1.)
		return
	var src=[Rect2(0,37,1200,608),Rect2(0,3,1200,608),Rect2(0,45,1254,635),Rect2(0,0,1200,608),Rect2(0,0,1200,608),Rect2(),Rect2(0,116,1200,608)][id]
	var tex=KEY_ART[id]
	if id==Stage.HAMP:
		plasma(4,Vector2(x+w*.5,y+h*.5),w,h,Color(RED,.37))
		src=Rect2(45,0,1164,589)
	draw_texture_rect_region(tex,Rect2(x,y,w,h),src)

# A boss-specific, difficulty-specific award, derived from the existing save bits.
func ace_badge(at,id,r):
	var c=TONES[id]
	var metal=GOLD if not easy_mode else ICE
	draw_set_transform(at,0.,Vector2.ONE*r/38.)
	var zero=Vector2.ZERO
	for side in [-1,1]:
		for j in 3:
			var x=side*(58.-j*8.)
			var y=-15.+j*12.
			poly([side*20,y+6,x,y-8,x-side*10,y+3,side*24,y+13],metal)
	disc(zero,35,INK)
	ring(zero,34,metal,2.8)
	ring(zero,27,Color(metal,.62),1.3)
	for i in 7:
		var angle=-PI*.5+i*TAU/7.
		disc(Vector2.from_angle(angle)*30.,3. if i==id else 1.4,WHITE if i==id else metal)
	poly([0,-25,14,-1,0,24,-14,-1],c)
	poly([0,-25,6,-1,0,24,-4,-1],WHITE)
	for side in [-1,1]: ln(0,10,side*21,-9,metal,3.)
	reset_view()

func stage_screen():
	var raid=screen=="raid"
	var p=get_local_mouse_position()
	for i in (8+SECRET_TITLES.size() if raid else 7):
		var r=stage_rect(i)
		var y=r.position.y-(9 if raid else 0)
		var hot=focus_stage==i
		var locked=(not raid and i>unlocked_stage) or (i>=8 and not (secrets & (1<<(i-8))))
		var c=secret_color(i) if i>=8 else (LIME if i==7 else TONES[i])
		var ink=INK if hot else (DIM if locked else WHITE)
		panel(74,r.position.y,433,r.size.y,c if hot else (Color("253957") if r.has_point(p) else PANEL),Color.TRANSPARENT if locked else c)
		headline(94,y+41,"SP" if i>=8 else "EX" if i==7 else "%02d"%(i+1),23,INK if hot else (DIM if locked else c))
		label(151,y+41,(SECRET_TITLES[i-8] if i>=8 else "车轮战" if i==7 else TARGETS[i]) if raid else TITLES[i],19 if raid and i==5 else 21,ink)
		var state=""
		if locked: state="未解锁"
		elif i>=8: state="已解锁"
		elif raid and i==7: state="七连战"
		elif raid and logbook.flawless & (1<<i): state="无伤"
		elif not raid and logbook.clears & (1<<i): state="完成"
		label(414,y+40,state,14,ink)
		if hot: arrow(485,y+34,1,ink)
	var id=focus_stage
	if raid and id>=8:
		secret_preview(id)
		return
	var c=TONES[id] if id<7 else LIME
	panel(545,128,817,518,PANEL,c)
	stage_art(id,547,131,813,407)
	if id<7 and logbook.flawless & (1<<id): ace_badge(Vector2(1282,199),id,47.)
	for j in 70: box(547,398+j*2,813,2,Color("050b20",.93*pow(j/70.,2)))
	var title="全首领车轮战" if id==7 else TARGETS[id]
	headline(575,465,"BOSS RUSH" if id==7 else CALLSIGNS[id],21,c)
	label(574,514,title,37)
	var lines=[]
	if not raid: lines=STORY[id]
	elif id==7: lines=["七场连续作战，击破首领后补给 300 生命，重新整备卡组和机甲。","从露世开始，直至斯佩克特拉。中途战败将从第一战重新开始。"]
	else:
		lines=[["绯樱会连续斩过同一处。避开交点后，留意露世回身的追刃。","她收刀后会短暂停留，抓住这个机会贴身反击。"],
			["泽克剩余 60% 生命时会夺取驾驶权，恢复全部生命。","狂暴后射击间隔缩短，环形弹幕在正前方留有缺口。"],
			["汉普会在 68% 和 30% 生命时变招。轨道扫射会依次封锁多条航线。","交叉炮与围城光束可以用干扰波打断。引爆地雷后，注意向外飞散的弹片。"],
			["生命降至 30% 时装着节制，第二阶段有独立血条。","绕过正面护盾，干扰波可以阻止双瞳齐射。"],
			["翡翠棘冠会向中心合拢，找准没有剑尖的方向突围。","重剑突进之后还有横扫，等她收剑再反击。"],
			["两人各自在半血时狂暴。连线亮起时避开两条突进路线。","留意森罗后的折光与断月后的回锋。集中火力先击破一人。"],
			["先击破青色连线的部件，再攻击核心。每次转阶段都要重新破盾。","残血时双星会合围。沿缺口离开引爆中心，准备闪避随后的贯星。"]][id]
	for j in 2: label(570,576+j*38,lines[j],17,WHITE if j==0 else ICE,775)
	if not raid:
		label(552,705,"道中    %02d  波      /      首领战"%SECTORS[id].size(),19,c)
		label(552,735,"道中结束自动整备，战败可直接重试首领。",15,DIM)
	else:
		if id!=7:
			label(779,718,"无伤徽章已获得" if logbook.flawless & (1<<id) else "无伤击破，获得专属徽章",16,GOLD if logbook.flawless & (1<<id) else ICE)
		var best=logbook.best.get(str(id),0.)
		label(552,718,("通关次数    %d"%logbook.rush) if id==7 else ("最佳用时    %.2f 秒"%best if best else "暂无通关记录"),19,c)
	nav_button(LAUNCH_BUTTON,"ENTER    出击",LIME,true)
	label(76,783,"↑ ↓   选择      /      右键返回",15,DIM)

func record_screen():
	var book=records[int(view_easy)]
	var values=["%d / 15"%trophy_count(book),"%d 分 %02d 秒"%[int(book.time/60),int(book.time)%60],str(book.drones),str(book.wins),str(book.losses),str(book.rush),str(book.swaps),str(book.spells),str(book.breaks)]
	panel(75,132,338,596,PANEL,MINT)
	for i in values.size():
		var y=184+i*62
		label(100,y,["成就进度","作战时间","无人机击坠","首领战胜利","作战失败","车轮战通关","换装次数","魔法发动","击破架势"][i],18,ICE)
		label(238,y,values[i],20,LIME if not i else WHITE)
		if i<8: ln(101,y+20,382,y+20,Color("263a54"))
	panel(434,132,928,596,PANEL,VIOLET)
	for j in 4: label([466,783,978,1177][j],178,["首领","主线通关","无伤击破","最佳用时"][j],18,DIM)
	for i in 7:
		var y=225+i*63
		box(460,y-26,4,31,TONES[i])
		label(483,y,TARGETS[i],19)
		for j in 2:
			var done=(book.clears if not j else book.flawless) & (1<<i)
			label(781+194*j,y,"◆   达成" if done else "◇   未达成",18,(GOLD if j else MINT) if done else DIM)
		var best=book.best.get(str(i),0.)
		label(1180,y,"%.2f 秒"%best if best else "—",18)
		ln(462,y+19,1332,y+19,Color("263a54"))
	label(469,681,"七战全胜    /    完成一次车轮战",20)
	label(1161,681,"◆   达成" if book.rush else "◇   未达成",19,GOLD if book.rush else DIM)
	label(77,776,"存档写入失败，请检查存储空间。" if log_error else "←  →   切换战绩视图。无伤要求整场首领战未损失生命，涵盖全部阶段。",17,RED if log_error else DIM)

func intro():
	if not run_kind:
		super()
		return
	var win=screen=="win"
	var story=run_kind=="story"
	var final_clear=win and chapter==Stage.SPECTRA and story
	var tint=MINT if win else RED
	box(0,0,1440,810,Color("020917c4"))
	panel(235,82,970,519,PANEL,tint)
	var art=ALLIES if final_clear else (RESCUE_ART if win and story and chapter==Stage.ZEKE else KEY_ART[chapter])
	var y=[213,34,143,92,40,54,280][chapter]
	if final_clear: y=333
	if chapter==Stage.PAIR:
		draw_texture_rect_region(AZ_CARDS[0],Rect2(238,85,481,227),Rect2(237,86,805,380))
		draw_texture_rect_region(CAM_ART,Rect2(721,85,481,227),Rect2(235,0,805,380))
	else: draw_texture_rect_region(art,Rect2(238,85,964,227),Rect2(0,y,1200,283))
	var title="主线完结  /  地平线的彼端" if final_clear else (TARGETS[chapter]+"  ·  击破" if win else "作战失败")
	if win and run_kind=="rush" and chapter==6: title="车轮战  /  七战全胜"
	label(268,371,title,36,tint)
	headline(947,364,"EASY" if easy_mode else "HARD",18,EASY_TINT if easy_mode else HARD_TINT)
	if win and not took_hit:
		ace_badge(Vector2(1117,164),chapter,54.)
		label(1040,363,"无伤击破",20,GOLD)
	if win and story:
		if chapter==Stage.ZEKE: label(268,494,"已解锁露世支援    /    点击大厅左上角头像更换支援",17,MINT)
		for j in 2: label(268,422+j*36,STORY[chapter][3+j],19,WHITE,912)
	else:
		label(268,433,"用时 %.1f 秒      换装 %d 次      魔法 %d 次      失衡 %d 次"%[t,summary.swaps,summary.hands+summary.mounts,summary.breaks],21,ICE)
		if run_kind=="rush" and win and chapter<6: label(268,475,"下一战起始生命    %d / 1500"%mini(1500,int(hp)+300),18,MINT)
	ln(267,499,1171,499,Color("425872"))
	label(268,556,"存档写入失败" if log_error else ("首领用时   %.2f 秒      剩余生命   %d"%[t,ceili(hp)] if win else "调整卡组后可从大厅重新出击。"),18,RED if log_error else DIM)
	label(973,556,"B   返回卡组整备",17,ICE)
	nav_button(EXIT_BUTTON,"ESC   返回大厅",ICE)
	nav_button(AGAIN_BUTTON,action_text(),tint,true)

func secret_color(id):
	return [Color("ef99ff"),Color("72ebff"),Color("e6c5ff")][id-8]

func secret_preview(id):
	var j=id-8
	var c=secret_color(id)
	var access=secrets & (1<<j)
	panel(545,128,817,518,PANEL,c)
	var rect=Rect2(547,131,813,407)
	if j==2:
		castle_cover(rect)
	elif j:
		draw_texture_rect_region(OCEAN,rect,Rect2(0,280,1200,601))
		box(547,131,813,407,Color("07183445"))
		merfolk.draw(self,Tide.REINO,Vector2(854,288),1.,.754,.0,0.,0,Color("d9ecff"),Vector2.ZERO,true)
		merfolk.draw(self,Tide.KIT,Vector2(1124,288),-1.,.77,.0,0.,0,Color.WHITE,Vector2.ZERO,true)
	else:
		draw_texture_rect_region(INTRUSION,rect,Rect2(0,0,1200,601))
	for k in 96: box(547,346+2*k,813,2,Color("051326",pow(k/95.,1.25)))
	headline(575,465,"SPECIAL    /    "+["M ∀ L I C E","TEARLAMENTS","LABRYNTH"][j],21,c)
	label(574,514,SECRET_TITLES[j],37)
	var descriptions=["在红白棋局中击破兵卒，迎接红心皇后的审判。","迎战三位人鱼，再与随机降临的海中首领决战。","穿过机关回廊，击败执事与双女仆，追上白银城的主人。"]
	var hints=["红棋免疫近战，白棋免疫远程。","雷诺哈特抵抗远程，琪多卡洛斯抵抗近战。","巨斧与双剑随机登场。决战时，拉比林斯会换上另一套武器。"]
	label(570,578,descriptions[j],19,WHITE,773)
	label(570,617,hints[j] if access else secret_hint(j),18,c,775)
	label(552,718,"可在训练场单独模拟各形态" if access else "直播双子    /    点击左侧条码",18,ICE)
	nav_button(LAUNCH_BUTTON,"ENTER    出击" if access else "未解锁",LIME if access else DIM,bool(access))
	label(76,783,"↑ ↓   选择      /      右键返回",15,DIM)
