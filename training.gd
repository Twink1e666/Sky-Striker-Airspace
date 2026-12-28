extends "res://flight.gd"

const DUMMY_HP=100000.
var lab=false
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
func lab_secret_panel(): return false
func lab_button(_id): return false

func start_lab(kind=0):
	var stay_open=lab and console_open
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
	panel(x,y,w,41,LIME if hover else (Color("165663") if on else NAVY),MINT if on else DIM)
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
				panel(543,140,350,33,PANEL,MINT)
				mid(718,163,"F1 调试    R 重置    "+("P 继续   . 单帧" if frozen else "P 暂停"),15,MINT)
		return
	buttons.clear()
	box(0,0,1440,810,Color("020816da"))
	panel(114,42,1212,727,Color("061727fc"),MINT)
	headline(152,96,"LAB   /   训练场",30,MINT)
	if lab_secret_panel(): return
	label(465,94,"模拟暂停     ·     先选槽位，再选魔法     ·     机载槽仅限四种机载魔法",17,DIM)
	for i in 5: option(i,154+i*189,122,179,Kit.FORMS[i],not roze and not zero_active() and kit.form==i,not kit.sealed)
	option(22,1099,122,182,mode_title(),melee,kit.form!=0 or zero_active())
	for i in 4:
		var id=kit.hand[i] if i<3 else kit.mounts[kit.form]
		if i==3 and zero_active():
			option(8,1006,176,275,"4    交闪零式",false,false)
			continue
		if i==3 and special_mount():
			option(8,1006,176,275,"4    "+Rig.MOUNTS[kit.form],false,false)
			continue
		option(5+i,154+i*284,176,275,("%d    "%(i+1))+("空槽" if id<0 else Kit.CARDS[id]),i==slot,i<3 or kit.form!=0)
	if fusion: option(213,154+6*162,282,154,Kit.CARDS[13],false,slot<3)
	for i in 13: option(9+i,154+i%7*162,233+floori(i/7.)*49,154,Kit.CARDS[i],false,slot!=3 or (not roze and kit.form!=0 and i in [2,3,4,5]))
	option(49,1126,330 if fusion else 282,154,"停自然回能",stop_regen)
	lab_secrets()
	label(154,363,"机体调试     /     HP %d     EN %d     墓地 %d"%[hp,energy,kit.grave.size()],18,MINT)
	var texts=["锁生命","锁能量","重置技能冷却","固定手牌","速度 ×"+str([1.,.5,.25][speed_index]),"EN 归零","EN 500","EN 620","EN 充满","HP 充满","HP 500","单靶重置","三靶编队","清空靶场","移动靶","来弹 "+["关","250","350","500"][incoming],"清零伤害","模拟泽克","模拟汉普","清弹灭火","墓地 +3"]
	for i in texts.size():
		var lit=[immortal,infinite,instant_cd,pinned,speed_index!=0][i] if i<5 else (i==14 and patrol or i==15 and incoming>0)
		option(i+23,154+i%6*189,382+floori(i/6.)*50,179,texts[i],lit)
	option(46,721,532,179,"补给充满")
	option(47,910,532,179,"清空墓地")
	option(48,1099,532,179,"重演节制换装" if arena==Arena.AZALEA else "重演交叉斩" if arena==Arena.ZEKE else ("重演落弹" if arena==Arena.HAMP else "解除策反"))
	if arena==Arena.AZALEA:
		label(155,615,"重演招式",17,AZ_VIOLET)
		for j in AZ_MOVES.size():
			var move=AZ_MOVES.keys()[j]
			option(53+j,250+j*103,588,98,AZ_MOVES[move],az_move==move)
	else: label(155,624,"A    导弹 / 火焰刀波 / 水炮 / 飞拳       B    激光 / 爆炎十字 / 回旋水刃 / 延伸重拳",18,ICE)
	label(155,658,"P 暂停后按句号逐帧推进      R 重置对局      重演招式将重置首领      训练不影响主线进度",16,DIM)
	option(51,401,690,166,"模拟阿泽莉亚",arena==Arena.AZALEA and phase==1)
	option(52,578,690,166,"模拟节制",arena==Arena.AZALEA and phase==2)
	if arena==Arena.HAMP: option(50,755,690,198,"重演纵向连射")
	option(45,154,690,234,"返回大厅")
	option(44,964,690,317,"F1    /    开始或继续训练",true)
