extends "res://flight.gd"

const DUMMY_HP=100000.
var lab=false
var lab_page=0
var console_open=false
var slot=0
var speed_index=0
var stop_regen=false
var immortal=true
var infinite=false
var instant_cd=false
var pinned=false
var patrol=false
var incoming=0
var total=0.
var last=0.
var started=-1.
var last_time=0.
var buttons=[]
var wait_release=false
var frozen=false
var manual_step=false

func begin(use_preview=false):
	lab=false
	lab_page=0
	console_open=false
	frozen=false
	manual_step=false
	super(use_preview)

func reset_meter():
	total=0.
	last=0.
	started=-1.
	last_time=0.

func place(at):
	if mobs.size()>=12: return
	var p=at.clamp(Vector2(56,148),Vector2(1370,672))
	spawn_drone(p,p,"fan",DUMMY_HP,mobs.size(),0.)
	mobs.back().fire=INF

func lab_kind():
	if arena==Arena.AZALEA: return 3 if phase==1 else 4
	return {Arena.ZEKE:1,Arena.HAMP:2}.get(arena,0)

func hidden_lab(_kind): pass
func lab_secrets(): pass
func lab_secret_panel(): pass
func lab_button(_id): return false

func start_lab(kind=0):
	var stay_open=lab and console_open
	var previous_page=lab_page
	var f=kit.form if lab and not roze else 0
	var loadout=kit.hand.duplicate() if lab else [2,3,9]
	var mounts=kit.mounts.duplicate() if lab else Kit.MOUNT.duplicate()
	var b=melee if lab and not roze else false
	if kind>=5: hidden_lab(kind)
	elif kind in [3,4]:
		launch_azalea()
		if kind==4:
			boss=az_end
			az_transform()
			az_set("rest",.7)
	elif kind==2: launch_hamp()
	else:
		begin()
		arena=Arena.SWARM
		kit.sortie=true
		if kind==1:
			enter_zeke()
			z_intro=0
		else:
			place(Vector2(713,411))
			pos=Vector2(460,411)
	lab=true
	console_open=stay_open
	if stay_open and previous_page==1: lab_page=1
	kit.hand=loadout
	kit.mounts=mounts
	for i in 3:
		if kit.hand[i]<0: kit.slots[i]=.1
	fit(f)
	melee=b
	timers.note=0
	incoming=0
	reset_meter()

func fit(f):
	if kit.sealed: return
	if fusion: fusion.leave()
	if kit.form==3 and f!=3: payload.leave_water(self)
	if roze:
		roze.leave()
		roze=null
	if f==0 and slot==3: slot=0
	kit.stock=Kit.STOCK.duplicate()
	kit.used.fill(0)
	kit.form=0
	kit.equip(f)
	kit.unlock()
	reset_weapon()
	reservoir=0
	chain=""
	pending_attack.clear()
	queued_cut.clear()
	lunge=0
	ignition=0
	for k in ["attack","swing","kick","volley","tether","winch","skill"]: timers[k]=0

func _input(event):
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var mouse=event.button_index if event is InputEventMouseButton and event.pressed else 0
	if screen=="ready" and not drawer and not preview_form and not preview and key==KEY_F1:
		start_lab()
		console_open=true
		return
	if lab and screen=="fight":
		if key==KEY_F1 or (console_open and key in [KEY_ESCAPE,KEY_ENTER]):
			console_open=not console_open
			if console_open and menu=="wheel": close_select()
			cancel_trigger()
			pending_attack.clear()
			cutin_left=0
			audio.stop_intro()
			return
		if console_open:
			if mouse==1:
				for item in buttons:
					if item.rect.has_point(event.position):
						run_option(item.id)
						break
			return
		if key==KEY_P:
			frozen=not frozen
			return
		if key==KEY_PERIOD and frozen:
			manual_step=true
			return
		if key==KEY_R:
			start_lab(lab_kind())
			return
		if mouse==3 and arena==Arena.SWARM and not menu:
			if event.shift_pressed:
				for m in mobs:
					if m.p.distance_to(event.position)<56:
						mobs.erase(m)
						break
			else: place(event.position)
			return
	super(event)

func run_option(id):
	if id in [101,102]:
		lab_page=id-101
		return
	if id==213 and fusion and slot<3:
		kit.hand[slot]=13
		kit.ephemeral[slot]=false
		kit.slots[slot]=0
		return
	if lab_button(id): return
	if special_mount() and (id==8 or (slot==3 and id>=9 and id<22)): return
	if id>=53 and id<53+AZ_MOVES.size():
		var move=AZ_MOVES.keys()[id-53]
		var first=move in ["cut","rush"] or (move in ["fan","lotus"] and phase==1)
		start_lab(3 if first else 4)
		az_practice=true
		pos=Vector2(483,417)
		boss=pos+Vector2(164 if move in ["orbit","cut"] else 416,0)
		az_previous=move
		az_warn(move)
		return
	if id<5: fit(id)
	elif id<9: slot=id-5
	elif id<22:
		if slot==3:
			if kit.form and id-9 in [2,3,4,5]:
				kit.mounts[kit.form]=id-9
				kit.mount_cd[kit.form]=0
		else:
			kit.hand[slot]=id-9
			kit.ephemeral[slot]=false
			kit.slots[slot]=0
	else:
		match id:
			22:
				if kit.form or zero_active():
					melee=not melee
					queued_cut.clear()
					timers.swing=0
					lunge=0
					chain=""
			23: immortal=not immortal
			24:
				infinite=not infinite
				if infinite: energy=MAX_EN
			25: instant_cd=not instant_cd
			26: pinned=not pinned
			27: speed_index=(speed_index+1)%3
			28,29,30,31:
				infinite=false
				energy=[0,500,620,MAX_EN][id-28]
			32: hp=MAX_HP
			33: hp=500
			34: start_lab()
			35:
				if arena!=Arena.SWARM: start_lab()
				mobs.clear()
				for j in [-1,0,1]: place(Vector2(722,j*88+410))
				reset_meter()
			36: if arena==Arena.SWARM: mobs.clear()
			37: patrol=not patrol
			38: incoming=(incoming+1)%4
			39: reset_meter()
			40: start_lab(1)
			41: start_lab(2)
			42:
				shots.clear()
				jam_fields.clear()
				burns.clear()
				timers.feed=0
			43:
				for i in 3: kit.grave.append(i+2)
			44:
				console_open=false
				wait_release=true
			45: prepare()
			46: supply=100
			47: kit.grave.clear()
			49: stop_regen=not stop_regen
			51: start_lab(3)
			52: start_lab(4)
			50:
				if arena==Arena.HAMP:
					start_lab(2)
					start_columns()
			48:
				if arena==Arena.AZALEA:
					start_lab(3)
					boss=az_end
					boss_hp=AZ_LIMIT
					az_transform()
				elif arena==Arena.ZEKE:
					start_lab(1)
					start_move("scissor")
				elif arena==Arena.HAMP:
					start_lab(2)
					mark_salvo()
				else:
					for m in mobs: m.ally=0

func _process(delta):
	if lab and screen=="fight":
		if console_open or wait_release:
			position=Vector2.ZERO
			wait_release=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			queue_redraw()
			return
		if frozen:
			queue_redraw()
			if not manual_step: return
			manual_step=false
			delta=1./60.
		else: delta*=[1.,.5,.25][speed_index]
	super(delta)

func cast(i):
	if not lab or not pinned or i==3:
		super(i)
		return
	var card=kit.hand[i]
	super(i)
	if kit.hand[i]<0:
		kit.hand[i]=card
		kit.slots[i]=0

func lose_health(damage,blocked):
	if lab and immortal:
		var before=hp
		hp=MAX_HP
		super(damage,blocked)
		hp=before
	else: super(damage,blocked)

func regenerate(dt):
	if not lab or not stop_regen: super(dt)

func simulate(dt):
	if lab and instant_cd:
		kit.unlock()
		kit.slots.fill(0.)
		kit.mount_cd.fill(0.)
		if fusion: fusion.cooldown=0.
		if support:
			support.cooldown=0.
			support.mounts={0:0.,2:0.}
		timers.dash_cd=0
		timers.barrier_cd=0
		timers.water_guard=0
		timers.restock=0
	super(dt)
	if lab and infinite: energy=MAX_EN

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if not lab or arena!=Arena.SWARM:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	if incoming and not cd("feed"):
		var at=Vector2(1375 if pos.x<720 else 65,pos.y)
		projectile("orb",at,at.direction_to(pos)*495,[0,LOW,MID,HIGH][incoming])
		timers.feed=1.6
	update_shots(dt)
	for m in mobs:
		m.p=m.goal+Vector2(0,sin(t*2+m.slot)*72 if patrol else 0.)
		m.ally=maxf(0,m.ally-dt)
		m.stun=maxf(0,m.stun-dt)
		var loss=DUMMY_HP-m.hp
		if loss>0:
			if started<0: started=t
			last=loss
			last_time=t
			total+=loss
			m.last_hit=roundi(loss)
			m.hit_time=t
			m.hp=DUMMY_HP
	if hp<=0:
		start_lab()
		console_open=true

func finish_battle():
	if lab and (boss_hp<=0 or hp<=0):
		start_lab(lab_kind())
		console_open=true
		return
	super()

func front_hud():
	if not lab or arena!=Arena.SWARM:
		super()
		return
	panel(1054,82,360,91,PANEL,MINT)
	label(1072,111,"木桩  ×%02d     总伤害   %d"%[mobs.size(),total],18)
	label(1072,146,"上次  %d      DPS  %.1f"%[last,total/maxf(1.,last_time-started)],17,MINT)
	for m in mobs:
		ring(m.p,32,MINT,1.6)
		mid(m.p.x,m.p.y-45,"%d m"%pos.distance_to(m.p),14,WHITE,95)
		if t-m.get("hit_time",-1.)<.56:
			var x=m.p.x+(67 if m.p.x<1345 else -67)
			panel(x-31,m.p.y-16,62,30,PANEL,GOLD)
			mid(x,m.p.y+6,str(m.last_hit),17,GOLD,60)

func option(id,x,y,w,title,on=false,enabled=true):
	var rect=Rect2(x,y,w,41)
	if enabled: buttons.append({"id":id,"rect":rect})
	var hover=enabled and rect.has_point(get_local_mouse_position())
	panel(x,y,w,41,LIME if hover else (Color("165663") if on else NAVY),MINT if on else Color("375677"))
	mid(x+w*.5,y+27,title,16,INK if hover else ((MINT if on else WHITE) if enabled else Color("687286")),w-6)

func _draw():
	super()
	if not lab or screen!="fight": return
	reset_view()
	if not console_open:
		if not menu and not cutin_left:
			if arena==Arena.SWARM:
				panel(232,742,976,42,PANEL,MINT)
				mid(720,770,"F1 调试     R 重置     "+key_text(KEY_X)+" 切模式     中键放木桩     Shift + 中键移除     "+("P 继续    . 单帧" if frozen else "P 暂停"),17,MINT,958)
			else:
				panel(1054,80,360,32,Color(PANEL,.78),MINT)
				mid(1234,102,"F1 调试    R 重置    "+("P 继续    . 单帧" if frozen else "P 暂停"),15,MINT,340)
		return
	buttons.clear()
	box(0,0,1440,810,Color("020816da"))
	panel(114,42,1212,727,Color("061727fc"),MINT)
	headline(154,96,"LAB   /   训练场",30,MINT)
	option(101,696,63,182,"武装配置",lab_page==0)
	option(102,897,63,182,"战场调试",lab_page==1)
	lab_secrets()
	ln(154,126,1282,126,Color("324d67"))
	match lab_page:
		0: equipment_console()
		1: field_console()
		2: lab_secret_panel()
	ln(154,668,1282,668,Color("324d67"))
	option(45,154,690,184,"返回大厅")
	label(382,717,"R  重置对局      P  暂停      .  单帧推进",16,DIM)
	option(44,964,690,317,"F1    /    开始或继续训练",true)

func equipment_console():
	label(155,167,"机体",19,MINT)
	label(253,166,"切换机体后可调整手牌和机载魔法",16,DIM)
	for i in 5:
		var x=154+i*189
		option(i,x,188,179,"        "+Kit.FORMS[i],not roze and not zero_active() and kit.form==i,not kit.sealed)
		portrait(i,Vector2(x+49,208),17,true)
	option(22,1099,188,182,mode_title(),melee,kit.form!=0 or zero_active())
	label(155,279,"槽位",19,MINT)
	label(253,278,"选择槽位，再点击下方魔法",16,DIM)
	for i in 4:
		var x=154+i*284
		var fixed=i==3
		var card=kit.mounts[kit.form] if fixed else kit.hand[i]
		var special=fixed and (zero_active() or special_mount())
		var caption=Kit.CARDS[card] if card>=0 else "空槽"
		if special: caption="交闪零式" if zero_active() else Rig.MOUNTS[kit.form]
		option(5+i,x,300,275,key_text(HAND_KEYS[i])+"    "+caption,i==slot,not fixed or (kit.form!=0 and not special))
	label(155,393,"魔法",19,MINT)
	label(253,392,"机载槽仅限亮起的四种魔法" if slot==3 else "当前选择    手牌 %d"%(slot+1),16,ICE)
	var preview_id=-1
	var pointer=get_local_mouse_position()
	for i in (14 if fusion else 13):
		var x=154+i%7*162
		var y=413+floori(i/7.)*82
		var card_rect=Rect2(x,y,154,72)
		var enabled=slot!=3 or (not roze and kit.form!=0 and i in [2,3,4,5])
		var hover=card_rect.has_point(pointer)
		if hover: preview_id=i
		if enabled: buttons.append({"id":213 if i==13 else i+9,"rect":card_rect})
		var chosen=i==(kit.hand[slot] if slot<3 else kit.mounts[kit.form])
		panel(x,y,154,72,Color("1a4057") if chosen or hover else NAVY,LIME if hover and enabled else (MINT if chosen else Color.TRANSPARENT))
		paint_art(i,Vector2(x+77,y+25),37)
		if not enabled: box(x,y,154,72,Color("07112799"))
		mid(x+77,y+64,Kit.CARDS[i],16,MINT if chosen else (WHITE if enabled else DIM),149)
	if preview_id<0: preview_id=kit.hand[slot] if slot<3 else kit.mounts[kit.form]
	if preview_id>=0:
		label(155,624,Kit.CARDS[preview_id],18,GOLD)
		label(333,624,Kit.DESC[preview_id],17,ICE,948)

func field_console():
	label(155,167,"机体调试",19,MINT)
	label(315,166,"HP  %d      EN  %d      墓地  %d"%[hp,energy,kit.grave.size()],16,ICE)
	var toggles=["锁生命","锁能量","重置技能冷却","固定手牌","速度 ×"+str([1.,.5,.25][speed_index]),"停自然回能"]
	var states=[immortal,infinite,instant_cd,pinned,speed_index!=0,stop_regen]
	for i in 6: option(23+i if i<5 else 49,154+i*189,185,179,toggles[i],states[i])
	var resources=["EN 归零","EN 500","EN 620","EN 充满","HP 充满","HP 500"]
	for i in 6: option(28+i,154+i*189,237,179,resources[i])
	label(155,322,"靶场",19,MINT)
	label(315,321,"鼠标中键放置木桩，Shift + 中键移除",16,DIM)
	var targets=["单靶重置","三靶编队","清空靶场","移动靶","来弹 "+["关","250","350","500"][incoming],"清零伤害"]
	for i in 6: option(34+i,154+i*189,340,179,targets[i],(i==3 and patrol) or (i==4 and incoming>0))
	for i in 4: option([42,43,46,47][i],154+i*189,392,179,["清弹灭火","墓地 +3","补给充满","清空墓地"][i])
	var replay="重演节制换装" if arena==Arena.AZALEA else ("重演交叉斩" if arena==Arena.ZEKE else ("重演落弹" if arena==Arena.HAMP else "解除策反"))
	option(48,910,392,179,replay)
	if arena==Arena.HAMP: option(50,1099,392,182,"重演纵向连射")
	label(155,480,"首领模拟",19,MINT)
	label(315,479,"重演招式会重置首领，训练不影响主线进度",16,DIM)
	for i in 4:
		option([40,41,51,52][i],154+i*284,497,275,["泽克","汉普","阿泽莉亚","阿泽莉亚 · 节制"][i],lab_kind()==i+1)
	if arena==Arena.AZALEA:
		for j in AZ_MOVES.size():
			var move=AZ_MOVES.keys()[j]
			option(53+j,154+j%5*227,551+floori(j/5.)*50,218,AZ_MOVES[move],az_move==move)
