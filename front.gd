extends "res://tactics.gd"

const SECTOR=4
const WAVES=[8,10,12,14,12,14,16,18]
const ZEKE_HP=65100.
const CUT_RANGE=248.
const CUT_HALF=1.14
var wave_index=0
var wave_pause=0.
var wave_alive=0
var z_axis=Vector2.LEFT
var z_target=Vector2.ZERO
var z_lasers=[]
var z_move=0.
var z_switch=0.
var z_slash=0.
var z_intro=0.
var z_after=[]
var z_burst=0
var z_interval=0.

const ARRIVAL=3.4
const RESCUE_TIME=3.6
var epilogue=0.
var z_barrel=0

func _process(delta):
	if screen=="win" and finale<=0: epilogue=maxf(0,epilogue-delta)
	super(delta)

func finish_battle():
	super()
	if screen=="win" and arena==Arena.ZEKE: epilogue=RESCUE_TIME

func muzzle(axis,barrel):
	var down=Vector2(-axis.y,axis.x)*(-1 if axis.x<0 else 1)
	return boss+axis*126+down*(-31 if barrel==0 else 8)


# Stop simulation during the cut-in, including attack buffers and skill cooldowns.
func simulate(dt):
	if arena==Arena.ZEKE and z_intro>0:
		z_intro=maxf(0,z_intro-dt)
		return
	if arena==Arena.ZEKE and capture>0:
		capture_step(dt)
		return
	super(dt)

func _input(event):
	if screen=="win" and finale<=0 and epilogue>0:
		if (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
			epilogue=0
		return
	if screen in ["win","lose"] and finale<=0:
		var confirm=event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]
		var click=event is InputEventMouseButton and event.pressed and event.button_index==1 and Rect2(521,587,398,65).has_point(event.position)
		if (confirm or click) and ((arena==Arena.ZEKE and screen=="win") or (arena==Arena.HAMP and screen=="lose")):
			launch_hamp()
			return
	if screen=="fight" and arena==Arena.ZEKE and capture>0:
		if event is InputEventMouseMotion: cursor_at=event.position
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_SPACE:
				taps+=1
				audio.cue("clang")
				if taps>=ESCAPE_TAPS: end_capture(true)
			elif event.keycode in [KEY_TAB,KEY_ESCAPE,KEY_M,KEY_V]: super(event)
		return
	if screen=="fight" and arena==Arena.ZEKE and z_intro>0:
		if event is InputEventMouseMotion:
			cursor_at=event.position
			return
		if event is InputEventMouseButton or (event is InputEventKey and event.keycode==KEY_ENTER):
			if event.pressed: z_intro=0
			return
		if event is InputEventKey and event.keycode not in [KEY_TAB,KEY_ESCAPE,KEY_V,KEY_M]: return
	super(event)

func launch(preview_hand=false):
	begin(preview_hand)
	arena=Arena.SWARM
	kit.sortie=true
	epilogue=0
	mode=0
	plating=0
	wave_index=0
	z_intro=0
	z_after.clear()
	spawn_wave()

const BRIEFINGS=[
	"西埃拉   /   机群越界！留意扇形弹之间的空隙。",
	"阿卡丝   /   狙击机上场了，金线亮起就侧移。",
	"希默尔   /   两列机群交替推进，小心第二梯队。",
	"零衣   /   看见维修机了。先打掉绿十字！",
	"希默尔   /   两翼都有信号，别让冲撞机封住退路。",
	"阿卡丝   /   拉开狙击线，再从中线突围。",
	"西埃拉   /   螺旋弹群接近，沿着空隙绕进去！",
	"零衣   /   最后一队。后面还有个巨大的信号。"
]
var reserve=0
var deployment=0.

func spawn_drone(start,goal,role,hull,slot,delay):
	mobs.append({"p":start,"goal":goal,"hp":float(hull),"max_hp":float(hull),"stun":0.,"ally":0.,
		"fire":delay,"slot":slot,"medic":role=="medic","role":role,"angle":slot*.79,"burst":0,
		"vector":Vector2.ZERO,"rush":0.,"warn":false,"target":Vector2.ZERO})

func deploy_group(first,end):
	var advanced=wave_index>=SECTOR
	var pattern=[
		["fan","bloom","fan","spiral"],
		["fan","sniper","bloom","fan","spiral"],
		["spiral","fan","bloom","spiral","sniper"],
		["medic","bloom","sniper","fan","fan","spiral","fan"],
		["ram","fan","bloom","spiral","fan","sniper"],
		["sniper","ram","fan","sniper","medic","bloom","fan"],
		["spiral","ram","spiral","fan","sniper","bloom","fan","spiral"],
		["medic","ram","sniper","bloom","fan","ram","spiral","fan","bloom"]
	][wave_index]
	for i in range(first,end):
		var j=i-first
		var flank=-1 if advanced and (i+int(first>0))%3==0 else 1
		var row=(j*3+2*int(first>0))%5
		var column=floori(j/5.)+int(first>0)
		var lane=203.+row*99.+column*19.
		var goal=Vector2(720+flank*(229+column*146+57*cos(row*1.57)),lane)
		var start=Vector2(720+flank*(747+j*29),lane)
		var role=pattern[j%pattern.size()]
		var hull=240+wave_index*31+(110 if role=="medic" else 0)
		spawn_drone(start,goal,role,hull,i,1.35+j*.16)

func spawn_wave():
	wave_pause=0
	wave_alive=WAVES[wave_index]
	reserve=wave_alive/2 if wave_index>=2 else 0
	deployment=3.9
	deploy_group(0,wave_alive-reserve)
	say(BRIEFINGS[wave_index],3.2)
	audio.cue("alert")

func pellet(at,axis,speed,damage=LOW,style=0,emitter=null):
	projectile("orb",at,axis*speed,damage)
	shots.back().radius=7. if damage==LOW else 11.
	shots.back().palette=style
	if emitter!=null: shots.back().emitter=emitter

const FAN_STEP=.235

func fan_width(level):
	return 2 if level==0 else 3

func fire_pattern(m):
	var axis=m.p.direction_to(pos)
	if axis==Vector2.ZERO: axis=Vector2.LEFT
	var level=phase if arena!=Arena.SWARM else mini(4,wave_index)
	var speed=169+level*13
	m.warn=false
	m.fire=3.45+.19*(m.slot%4)
	match m.role:
		"lance":
			# Two parallel rails close on the previous point of aim, then cross.
			for side in [-1,1]:
				var start=m.p+m.vector.orthogonal()*side*30.
				for j in 4:
					pellet(start,m.vector.rotated(-side*(.044+.042*j)),502.-j*61.,LOW,1,m)
			ray_flash(m.p-m.vector.orthogonal()*31.,m.p+m.vector.orthogonal()*31.,Color("ff923d"))
			m.fire=3.7
		"relay":
			# A rotating pair re-aims once between bursts.
			if not m.burst: m.burst=3
			for side in [-1,1]:
				var station=m.p+Vector2.from_angle(m.angle)*37.*side
				for j in [-1,0,1]: pellet(station,station.direction_to(pos).rotated(j*.32+side*.13*m.burst),214.+m.burst*21,LOW,2,m)
			m.burst-=1
			m.angle+=PI/3.
			m.fire=.47 if m.burst else 4.2
		"fan":
			var width=fan_width(level)
			for i in range(-width,width+1): pellet(m.p,axis.rotated(i*FAN_STEP),speed+38,LOW,0,m)
		"bloom":
			# A missing pair creates one wide, rotating escape lane.
			var petals=16+2*level
			for i in range(2,petals):
				pellet(m.p,Vector2.RIGHT.rotated(m.angle+TAU*i/petals),speed,LOW,1,m)
			m.angle+=.56
		"spiral":
			if m.burst==0: m.burst=6+level
			for i in 3:
				pellet(m.p,Vector2.RIGHT.rotated(m.angle+TAU*i/3.),speed,LOW,2,m)
			m.angle+=.173*(-1 if m.slot%2 else 1)
			m.burst-=1
			if m.burst: m.fire=.14
		"sniper":
			var end=m.p+m.vector*1590.
			ray_flash(m.p,end,Color("ffae38"))
			audio.cue("shot")
			if Geometry2D.get_closest_point_to_segment(pos,m.p,end).distance_to(pos)<=9:
				hurt(MID,true,220,m)
			m.fire=3.7
		"ram":
			m.rush=.48
			m.fire=4.8
		"medic":
			if arena==Arena.HAMP and not cd("broken") and m.p.distance_to(boss)<440:
				boss_hp=minf(BOSS_HP,boss_hp+70)
				old_health=maxf(old_health,boss_hp)
				fx("repair_ray",m.p,Color("4bff94"),1,.42)
			for unit in mobs:
				if unit!=m and not unit.get("wing",false) and unit.role!="pod" and unit.ally<=0 and unit.hp>0 and m.p.distance_to(unit.p)<390:
					var repair=minf(37.5,unit.max_hp-unit.hp)
					if repair>0:
						unit.hp+=repair
						fx("heal",unit.p,Color("61ffbb"),repair,.48)
			fx("nova",m.p,Color("5dffc7"),390,.46)
			m.fire=4.4

func drone_goal(m):
	return m.goal+Vector2(56*sin(t*1.3+m.slot),31*cos(t*1.8+m.slot*2.4))

func squad_step(dt):
	for m in mobs:
		if m.hp<=0 or m.role=="pod" or m.get("wing",false): continue
		m.stun=maxf(0,m.stun-dt)
		if m.stun:
			m.rush=0
			m.warn=false
			m.fire=maxf(.85,m.fire)
			continue
		if m.rush>0 and m.ally<=0:
			m.rush=maxf(0,m.rush-dt)
			var start=m.p
			m.p=(m.p+m.vector*dt*1030).clamp(Vector2(68,165),Vector2(1372,665))
			if Geometry2D.get_closest_point_to_segment(pos,start,m.p).distance_to(pos)<31:
				hurt(MID,true,220,m)
				m.rush=0
			continue
		var goal=drone_goal(m)
		if not m.warn:
			var previous=m.p
			m.p=m.p.move_toward(goal,dt*(343+(mini(wave_index,4) if arena==Arena.SWARM else phase)*22))
			m.bank=lerpf(m.get("bank",0.),clampf((m.p.y-previous.y)/maxf(dt*520,.001),-.42,.42),minf(dt*8.,1.))
		m.fire-=dt
		if m.ally>0:
			m.warn=false
			m.ally-=dt
			var target=closest_enemy(m.p)
			if m.fire<=0 and target!=null:
				projectile("seek",m.p,m.p.direction_to(target)*970,120)
				m.fire=.6
			if m.ally<=0: m.hp=0
			continue
		if m.fire<=.76 and m.role in ["sniper","ram","lance"] and not m.warn:
			m.vector=m.p.direction_to(pos)
			m.warn=true
		if m.fire<=0:
			if m.p.distance_to(pos)<105 and not m.warn: m.fire=.38
			else: fire_pattern(m)

func swarm_step(dt):
	if reserve:
		deployment-=dt
		if deployment<=0 or wave_alive<=reserve:
			deploy_group(WAVES[wave_index]-reserve,WAVES[wave_index])
			reserve=0
			audio.cue("rush")
	squad_step(dt)
	var nearest=closest_enemy(pos)
	if nearest!=null: boss=nearest
	update_shots(dt)
	wave_alive=reserve
	for m in mobs:
		if m.hp<=0:
			wreck(m,Color("ff9950"),78,.34)
			gain_supply(3)
		elif m.ally<=0: wave_alive+=1
	mobs=mobs.filter(func(m):return m.hp>0)
	if wave_alive or hp<=0: return
	if wave_pause<=0:
		clear_hostile()
		mobs.clear()
		wave_pause=1.36
		if wave_index==WAVES.size()-1: say("零衣   /   等等，那架机体里有生命反应。",1.35)
	wave_pause-=dt
	if wave_pause<=0:
		wave_index+=1
		if wave_index<WAVES.size():
			if wave_index==SECTOR:
				hp=minf(MAX_HP,hp+300)
				kit.unlock()
				energy+=MAX_EN*.25
			spawn_wave()
		else: enter_zeke()

func enter_zeke(resupply=true):
	arena=Arena.ZEKE
	jam_fields.clear()
	boss_mark.clear()
	burns.clear()
	mobs.clear()
	shots.clear()
	boss=Vector2(1180 if pos.x<720 else 260,393)
	boss_hp=ZEKE_HP
	old_health=ZEKE_HP
	if resupply:
		hp=minf(MAX_HP,hp+260)
		energy+=MAX_EN*.25
		kit.unlock()
		for f in range(1,5):
			if kit.stock[f]==0: kit.recover(f)
	stagger=0
	plating=0
	mode=0
	z_axis=boss.direction_to(pos)
	z_intro=ARRIVAL
	z_switch=0
	z_slash=0
	z_burst=0
	z_last=""
	z_deck.clear()
	z_retreat=false
	z_pods=false
	phase=1
	special=""
	capture=0
	support_time=3.5
	support_count=0
	support_wave=0
	read_form=-1
	read_damage=0
	z_after.clear()
	z_lasers.clear()
	z_move=2.8
	next_attack=.48
	close_select()
	pending_attack.clear()
	timers.inv=maxf(cd("inv"),.45)
	timers.damage_window=0
	timers.tether=0
	audio.cue("shift")
	say("阿卡丝   /   识别代号「泽克」。小心它的双炮！",3.25)

func zeke_line(direction_axis):
	return boss+direction_axis*1820.

func zeke_dash():
	var side=-1 if boss.x>720 else 1
	z_target=Vector2(720+side*(365+95*sin(t)),210 if pos.y>=410 else 609)
	timers.z_dash=.39
	z_move=5.15-.48*phase
	audio.cue("rush")
	z_burst=0
	next_attack=.35

func zeke_fan(count,spread):
	for j in range(-count,count+1):
		projectile("crescent",boss,z_axis.rotated(spread*j)*(357+24*phase),MID)
	audio.cue("cleave")

var z_last=""
var z_deck={}
var z_cut_time=.5
var z_retreat=false
var z_pods=false
var beam_hit=false

func deploy_pods():
	z_pods=true
	for side in [-1,1]:
		mobs.append({"p":boss+z_axis*80,"hp":780.,"max_hp":780.,"stun":0.,"ally":0.,"fire":2.15+side*.44,
			"slot":side,"role":"pod","medic":false,"vector":Vector2.ZERO,"warn":false})
	audio.cue("shift")

func pods_step(dt):
	if phase>=2 and not z_pods: deploy_pods()
	for p in mobs:
		if p.hp<=0 or p.role!="pod": continue
		p.stun=maxf(0,p.stun-dt)
		if p.stun or cd("broken"):
			p.warn=false
			p.fire=maxf(p.fire,.9)
			continue
		var side=p.slot
		var station=Vector2(720+side*(327+92*cos(t*1.25)),430+side*122*sin(t*.93))
		if not p.warn: p.p=p.p.move_toward(station,dt*340)
		p.fire-=dt
		if p.ally>0:
			p.warn=false
			p.ally-=dt
			if p.fire<=0:
				ranged_shot("return",p.p,p.p.direction_to(boss)*1150,225)
				p.fire=.63
			if p.ally<=0: p.hp=0
		elif p.fire<=.74 and not p.warn:
			p.warn=true
			p.vector=p.p.direction_to(pos)
		elif p.fire<=0:
			for i in range(-2,3):
				pellet(p.p,p.vector.rotated(i*.22),278,LOW,1,p)
			p.fire=3.65+side*.37
			p.warn=false
	for p in mobs:
		if p.hp<=0:
			wreck(p,Color("ffaf59"),129,.38)
			if p.role=="pod":
				apply_stagger(220)
				gain_supply(10)
			else:
				gain_supply(3)
	mobs=mobs.filter(func(p):return p.hp>0)

# Keep the read on the frame that dealt damage, including shots still in flight.
const READ_LIMIT=3800.
var read_form=-1
var read_damage=0.
var support_time=0.
var support_count=0
var support_wave=0
const CLAW_RANGE=388.
const CLAW_RADIUS=43.
const HOLD_TIME=1.45
const ESCAPE_TAPS=3
var capture=0.
var taps=0
var special=""
var stage_time=0.
var repeats=0
var trace_end=Vector2.ZERO

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	var before=boss_hp
	super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
	if arena not in [Arena.ZEKE,Arena.HAMP,Arena.AZALEA] or boss_hp>=before: return
	var attacker=kit.form if shooter<0 else shooter
	if attacker!=read_form:
		read_damage=0
		read_form=attacker
	var previous=read_damage
	read_damage=minf(READ_LIMIT,read_damage+before-boss_hp)
	timers.memory=4.
	if previous<READ_LIMIT and read_damage>=READ_LIMIT:
		fx("nova",boss,Color(Kit.TINT[attacker]),144,.35)
		audio.cue("lock")

func counter_form():
	return read_form if read_damage>=READ_LIMIT and kit.form==read_form else -1

func escort_count():
	var count=0
	for m in mobs:
		if m.role!="pod" and m.hp>0: count+=1
	return count

func support_step(dt):
	support_time-=dt*boss_tempo()
	if support_time>0 or cd("broken"): return
	if not support_count:
		support_count=mini(phase+2,6-escort_count())
		if support_count<=0: return
		support_time=1.25
		audio.cue("alert")
		return
	var roster=[
		["fan","spiral","fan","ram","sniper"],
		["ram","sniper","bloom","fan","spiral"],
		["spiral","fan","sniper","ram","bloom"]
	][support_wave%3]
	for i in support_count:
		var side=1 if (support_wave+i)%2 else -1
		var y=226+((i*3+support_wave)%5)*92
		spawn_drone(Vector2(720+side*792,y),Vector2(720+side*(491-51*i),y),roster[i],335+55*phase,i,1.42+i*.36)
	support_count=0
	support_wave+=1
	support_time=13.-phase*1.5
	audio.cue("rush")

func end_capture(escaped):
	capture=0
	clear_hostile(160)
	if escaped:
		timers.attack=0
		timers.inv=.62
		timers.riposte=COUNTER_TIME
		next_attack=1.35
		apply_stagger(280)
		fx("nova",pos,Color("65ffdf"),174,.4)
		audio.cue("parry")
	else:
		timers.execution=.31
		hurt(HIGH,false,260)
		audio.cue("impact")
		finish_battle()

func capture_step(dt):
	capture=maxf(0,capture-dt)
	pos=pos.move_toward((boss+z_axis*89).clamp(Vector2(43,125),Vector2(1389,709)),750*dt)
	if capture<=0: end_capture(false)

func lock_path(grab):
	var prediction=style_drift*94 if counter_form()==1 and not grab else Vector2.ZERO
	z_axis=boss.direction_to(pos+prediction)
	if z_axis==Vector2.ZERO: z_axis=Vector2.LEFT
	trace_end=boss+z_axis*(CLAW_RANGE if grab else 680.)
	if not grab: trace_end=trace_end.clamp(Vector2(109,178),Vector2(1325,634))
	special="hook" if grab else "line"
	stage_time=.79 if grab else .54
	audio.cue("alert")

func trail_step():
	if cd("z_trail"): return
	z_after.append({"p":boss,"life":.23,"axis":z_axis,"style":mode})
	timers.z_trail=.044

func special_step(dt):
	stage_time-=dt
	match special:
		"scissor":
			if stage_time>0: return
			special=""
			timers.scissor_snap=.28
			var caught=false
			for angle in [-.68,.68]:
				var offset=Vector2.RIGHT.rotated(angle)*340.
				ray_flash(scissor_point-offset,scissor_point+offset,Color("ff50be"))
				if Geometry2D.get_closest_point_to_segment(pos,scissor_point-offset,scissor_point+offset).distance_to(pos)<26: caught=true
			if caught: hurt(HIGH)
			audio.cue("cleave")
			shake=6
		"hook","line":
			if stage_time>0: return
			special="claw" if special=="hook" else "slice"
			stage_time=.21
			audio.cue("rush")
		"claw":
			var reach=clampf(1-stage_time/.21,0,1)
			var tip=boss.lerp(trace_end,reach)
			if Geometry2D.get_closest_point_to_segment(pos,boss,tip).distance_to(pos)<CLAW_RADIUS:
				# Resolve the first contact once. A successful dodge cannot be caught by the trailing cable.
				special=""
				if cd("inv") or cd("eagle") or cd("hurt") or cd("shell") or shield:
					hurt(HIGH,false)
					return
				capture=HOLD_TIME
				taps=0
				move_dir=Vector2.ZERO
				guarding=false
				close_select()
				pending_attack.clear()
				queued_cut.clear()
				cancel_trigger()
				timers.swing=0
				timers.parry=0
				lunge=0
				chain=""
				audio.cue("lock")
			elif stage_time<=0: special=""
		"slice":
			trail_step()
			var old=boss
			boss=boss.move_toward(trace_end,dt*3400)
			if Geometry2D.get_closest_point_to_segment(pos,old,boss).distance_to(pos)<38:
				hurt(MID)
			if boss==trace_end:
				repeats-=1
				if repeats: lock_path(false)
				else: special=""
		"withdraw":
			if cd("snare"):
				special=""
				return
			trail_step()
			boss=boss.move_toward(z_target,dt*2870)
			z_axis=boss.direction_to(pos)
			if boss==z_target:
				special=""
				mode=0
				z_switch=0
				timers.transforming=.32
				for j in range(-10,11):
					if abs(j)!=3:
						pellet(boss,z_axis.rotated(j*.133),363-abs(j)*7,LOW,3)
				audio.cue("shot")
		"orbit":
			var side=1 if support_wave%2 else -1
			z_axis=boss.direction_to(pos)
			if not cd("snare"):
				boss=(boss+z_axis.orthogonal()*dt*side*288).clamp(Vector2(109,178),Vector2(1325,634))
			z_interval-=dt
			if z_interval<=0:
				var offset=sin(stage_time*3.7)*.42
				var width=4 if close_combat() else 6+phase
				for j in range(-width,width+1):
					if abs(j)==2: continue
					pellet(boss,z_axis.rotated(offset+j*.165),246+phase*17,LOW,2 if j%2 else 1)
				z_interval=.245
				timers.salvo=.12
				audio.cue("shot")
			if stage_time<=0: special=""

func should_withdraw(gap):
	return counter_form()==2 and gap<360 and not cd("snare") and not cd("withdraw_cd")

# Score tactical options from smoothed behavior, then draw from eligible attacks.
var scissor_point=Vector2.ZERO
var shell_marks=[]

func mark_salvo():
	shell_marks.clear()
	var along=style_drift.normalized() if style_drift.length()>.15 else Vector2.DOWN
	for j in [0,1,-1,2,-2]:
		var at=pos+along*float(j)*142.
		if Rect2(20,95,1400,642).has_point(at):
			shell_marks.append({"at":at,"left":.94+.18*shell_marks.size()})
	timers.battery=1.86
	timers.battery_cd=8.
	next_attack=2.46
	audio.cue("alert")

func shell_step(dt):
	if cd("broken") or not cd("battery"):
		shell_marks.clear()
		return
	for mark in shell_marks.duplicate():
		mark.left-=dt
		if mark.left>0: continue
		shell_marks.erase(mark)
		fx("detonation",mark.at,Color("ff5a32"),96,.32)
		timers.kickback=.16
		audio.cue("impact")
		shake=maxf(shake,5.)
		if pos.distance_to(mark.at)<=96: hurt(MID)

func choose_move(gap):
	var choices={}
	var counter=counter_form()
	if should_withdraw(gap):
		return "withdraw"
	if not cd("scissor_cd") and gap>190: choices.scissor=2.+phase
	if gap<=CLAW_RANGE and not cd("hook_cd") and not cd("snare"):
		choices.grab=(6. if mode else 2.)+style_guard*11.+(23 if counter==3 else 0)
	if gap<580 and not cd("snare") and not cd("cross_cd"):
		choices.cross=4.+(14 if counter in [0,1,4] else 0.)
	if mode:
		choices.cut=6.
		choices.delay=1.+style_guard*7.
		choices.retreat=16. if counter==2 else (3. if gap<200 else 1.)
		if counter==3: choices.delay+=6.
	else:
		choices.burst=5.
		if gap>338 and not cd("orbit_cd"): choices.orbit=14. if counter in [0,2] else 6.
		if counter==1: choices.burst+=4.
		choices.fan=2.+style_drift.length()*4.
		choices.predict=1.+style_drift.length()*5.+style_gun*2.+(13. if counter==1 else 0.)
	if not cd("silenced") and not cd("laser_lock"):
		choices.laser=(1. if mode else 3.)+style_guard*4.+phase*.65+(9. if counter==4 else 0.)
	if not cd("snare") and z_move<2.: choices.dash=2.+style_gun*3.
	if close_combat() and not mode:
		choices.burst*=.25
		if choices.has("orbit"): choices.orbit*=.18
		if gap>420 and not cd("snare"): choices.pursue=6.
	return draw_move(choices,z_last)

func draw_move(choices,previous):
	var total=0.
	for key in choices:
		if key==previous: choices[key]*=.12
		total+=choices[key]
	var roll=randf()*total
	for key in choices:
		roll-=choices[key]
		if roll<=0: return key
	return choices.keys().back()

func start_move(action):
	z_last=action
	z_deck[action]=z_deck.get(action,0)+1
	z_retreat=false
	match action:
		"scissor":
			special="scissor"
			scissor_point=(pos+style_drift*74.).clamp(Vector2(50,130),Vector2(1380,700))
			z_axis=boss.direction_to(scissor_point)
			stage_time=.96
			timers.scissor_cd=7.
			next_attack=.85
			audio.cue("alert")
		"withdraw":
			special="withdraw"
			z_target=Vector2(1285 if pos.x<720 else 155,225 if pos.y>410 else 589)
			z_move=4.6
			timers.withdraw_cd=6.
			next_attack=.28
			audio.cue("rush")
		"grab":
			lock_path(true)
			timers.hook_cd=7.
			next_attack=1.12
		"cross":
			repeats=2
			lock_path(false)
			timers.cross_cd=5.8
			next_attack=.82
		"orbit":
			special="orbit"
			stage_time=1.36+.13*phase
			z_interval=.26
			next_attack=.68
			timers.orbit_cd=5.
			audio.cue("lock")
		"pursue":
			z_target=(pos-z_axis*196).clamp(Vector2(109,178),Vector2(1325,634))
			timers.z_dash=.29
			z_move=3.8
			next_attack=.35
			audio.cue("rush")
		"dash": zeke_dash()
		"laser":
			z_lasers=[z_axis]
			for side in [-1,1]: z_lasers.append(z_axis.rotated(side*.41))
			if phase==3:
				for side in [-1,1]: z_lasers.append(z_axis.rotated(side*.82))
			timers.windup=1.02-.09*phase
			timers.laser_lock=4.3
			next_attack=.54
			audio.cue("alert")
		"cut","retreat","delay":
			z_cut_time=(.92 if action=="delay" else .62)-.045*phase
			z_slash=z_cut_time
			z_retreat=action=="retreat"
			next_attack=.67-.07*phase
			audio.cue("lock")
		"fan","predict":
			if action=="predict":
				var predicted=pos+style_drift*165
				z_axis=boss.direction_to(predicted)
			zeke_fan(2 if action=="fan" else 1,.33 if action=="fan" else .21)
			next_attack=.94
		"burst":
			z_burst=3 if close_combat() else 4+phase
			z_interval=0
			next_attack=.78-.1*phase

func zeke_phase():
	return 3 if boss_hp<ZEKE_HP*.3 else (2 if boss_hp<ZEKE_HP*.68 else 1)

func zeke_step(dt,firing):
	phase=zeke_phase()
	if not cd("memory"): read_damage=maxf(0,read_damage-dt*1200.)
	pods_step(dt)
	support_step(dt)
	squad_step(dt)
	for a in z_after: a.life-=dt
	z_after=z_after.filter(func(a):return a.life>0)
	if cd("broken"):
		special=""
		z_slash=0
		z_burst=0
		timers.z_dash=0
		return
	if special:
		special_step(dt)
		return
	if cd("commandeer") and not cd("remote"):
		projectile("seek",pos,pos.direction_to(boss)*1300,85)
		timers.remote=.42
	if cd("z_dash"):
		trail_step()
		boss=boss.move_toward(z_target,dt*3150)
		z_axis=boss.direction_to(pos)
		return
	if firing and not cd("windup"):
		timers.beam=.32
		beam_hit=false
		audio.cue("impact")
		shake=4
	if cd("beam"):
		if beam_hit: return
		for ray in z_lasers:
			if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,boss,zeke_line(ray)))<18:
				if not cd("inv") and not cd("eagle"): beam_hit=true
				hurt(HIGH,guarding,65)
				break
		return
	if cd("windup"): return
	if z_slash>0:
		z_slash=maxf(0,z_slash-dt)
		if not z_slash:
			timers.z_cut=.25
			if boss.distance_to(pos)<CUT_RANGE and boss.direction_to(pos).dot(z_axis)>cos(CUT_HALF):
				hurt(HIGH,true)
				# A single successful block covers this cut’s outgoing wave at melee range.
				if cd("block_glow"): timers.inv=maxf(cd("inv"),.52)
			zeke_fan(1,.53)
			if z_retreat: timers.backstep=.38
		return
	if cd("backstep") and not cd("snare"):
		boss=(boss-z_axis*dt*825).clamp(Vector2(109,178),Vector2(1325,634))
		return
	if cd("z_cut") or cd("execution"): return
	var gap=boss.distance_to(pos)
	var toward=boss.direction_to(pos) if gap>1 else z_axis
	z_axis=toward
	z_move-=dt*boss_tempo()
	if z_move<=0 and not cd("snare") and not should_withdraw(gap):
		zeke_dash()
		return
	# Hysteresis keeps baiting the guns useful during a close approach.
	var counter=counter_form()
	var close_limit=[268,389,218,365,395][counter] if counter>=0 else 314
	var desired=1 if gap<close_limit else (0 if gap>close_limit+95 else mode)
	z_switch=z_switch+dt if desired!=mode else 0.
	if z_switch>.42:
		mode=desired
		mode_changed()
		z_switch=0
		z_burst=0
		timers.transforming=.32
		next_attack=.17
		audio.cue("shift")
	if not cd("snare"):
		var distance_goal=135 if mode else 531
		if counter in [1,3,4]: distance_goal=115 if mode else 284
		elif counter==2: distance_goal=210 if mode else 620
		var speed=0. if z_switch>0 else clampf((gap-distance_goal)*2.7,-235 if counter==2 else -142,403 if counter==1 else 340)
		boss+=dt*(toward*speed+toward.orthogonal()*sin(t*2.1)*(83 if mode else 136))
		boss=boss.clamp(Vector2(109,178),Vector2(1325,634))
	if z_burst>0:
		z_interval-=dt
		if z_interval<=0:
			z_barrel=1-z_barrel
			var barrel=muzzle(toward,z_barrel)
			var axis=barrel.direction_to(pos+style_drift*(126 if counter==1 else 38))
			var width=2 if close_combat() else 2+phase
			for j in range(-width,width+1):
				var offset=.066 if z_burst%2 else 0.
				pellet(barrel,axis.rotated(j*.138+offset),352+phase*22-abs(j)*13,LOW,1 if j else 0)
			timers.salvo=.11
			audio.cue("shot")
			z_burst-=1
			z_interval=.17
		return
	next_attack-=dt*boss_tempo()
	if next_attack>0 or z_switch>0: return
	start_move(choose_move(gap))

# Fire-control sequence. Each weapon locks its own world-space lane once.
const BATTERY_NAMES={"pincer":"交叉钉杀","rail":"轨道扫射","mine":"链式爆雷","siege":"零距围城"}
var battery=[]
var hamp_chain=[]
var hamp_tier=1
var hamp_cycle=0
var salvo_clock=0.
var strafe_from=Vector2.ZERO
var strafe_to=Vector2.ZERO

func laser_charging():
	return (arena==Arena.HAMP and battery.any(func(b):return b.delay>0. and not b.mine)) or super()

func charging():
	return (arena==Arena.HAMP and not battery.is_empty()) or super()

func queue_battery(at,axis,delay,width,mine=false):
	var end=at if mine else at+axis*1760.
	battery.append({"p":at,"end":end,"delay":delay,"lead":delay,"width":width,"mine":mine,"hit":false})

func fire_control(action):
	battery.clear()
	salvo_clock=0.
	var intercept=(pos+style_drift*87.).clamp(Vector2(70,131),Vector2(1370,696))
	var side=-1. if pos.x>720. else 1.
	var sparse=close_combat() or easy_boss()
	match action:
		"pincer":
			for n in [-1,1]:
				var start=Vector2(720+side*641,405+261*n)
				queue_battery(start,start.direction_to(intercept),1.06+n*.13,20.)
			if phase>=2:
				var origin=Vector2(intercept.x,74)
				queue_battery(origin,Vector2.DOWN,1.72,31.)
		"rail":
			strafe_from=boss
			strafe_to=Vector2(738. if boss.x>955. else 1202.,595. if boss.y<405. else 217.)
			var sign_y=-1. if intercept.y>405. else 1.
			var axis=Vector2(-side,.135*sign_y).normalized()
			for j in (4 if sparse else 5):
				var start=Vector2(720+side*644,intercept.y+sign_y*(j-1)*96.-.135*sign_y*absf(720+side*644-intercept.x))
				queue_battery(start,axis,.87+.24*j,17.)
		"mine":
			for j in (3 if sparse else 5):
				var angle=j*PI*.5+style_drift.angle()
				var p=intercept if j==0 else (intercept+Vector2.from_angle(angle)*Vector2(209,156)).clamp(Vector2(72,135),Vector2(1368,688))
				queue_battery(p,Vector2.ZERO,.88+j*.34,69.,true)
		"siege":
			var count=4 if sparse else 6
			for j in count:
				var dir=Vector2.from_angle(PI*j/count+.31)
				queue_battery(intercept-dir*807,dir,.93+.21*j,14.)
			queue_battery(intercept,Vector2.ZERO,1.42,88.,true)
	next_attack=battery.back().delay+.65
	timers.laser_lock=next_attack+1.
	audio.cue("lock")

func battery_step(dt):
	if cd("broken"):
		battery.clear()
		hamp_chain.clear()
		return
	if not battery: return
	salvo_clock+=dt
	if hamp_last=="rail" and not cd("snare"):
		boss=strafe_from.lerp(strafe_to,smoothstep(0.,1.62,salvo_clock))
	for b in battery:
		b.delay-=dt
		if b.delay>0. or b.delay<=-.22: continue
		if b.delay+dt>0.:
			audio.cue("boom" if b.mine else "impact")
			shake=maxf(shake,4.)
			if b.mine:
				fx("nova",b.p,Color("ff733d"),b.width*1.6,.31)
				var n=5 if close_combat() or easy_boss() else 8
				for j in n: pellet(b.p,Vector2.from_angle(t+TAU*j/n),238,LOW,0)
			else:
				fx("impact",b.p,Color("ff9945"),88,.21)
		if b.hit: continue
		var near=b.p if b.mine else Geometry2D.get_closest_point_to_segment(pos,b.p,b.end)
		if pos.distance_to(near)<=b.width:
			b.hit=true
			hurt(MID if b.mine else HIGH,true,96,null,b.p-pos)
	battery=battery.filter(func(b):return b.delay>-.22)

func hamp_action(choices):
	# One signature sequence at the start of each hull band. The second
	# move depends on player range. Ordinary attacks rotate between barrages.
	if phase>hamp_tier:
		hamp_tier=phase
		hamp_chain=["rail","pulse" if close_combat() else "missiles"] if phase==2 else ["siege","cannon" if close_combat() else "vertical"]
	var banned=cd("silenced") or cd("snare")
	if hamp_chain:
		var move=hamp_chain.pop_front()
		if not banned and (move!="vertical" or not cd("column_cd")): return move
	hamp_cycle+=1
	if not banned and (hamp_cycle==2 or hamp_cycle%4==0):
		var deck={"pincer":3.,"mine":3. if not shell_marks else .1}
		if phase>=2: deck.rail=4.
		if phase>=3: deck.siege=4.
		return draw_move(deck,hamp_last)
	return draw_move(choices,hamp_last)

# HAMP reuses the hull, weak point, four modes and telegraphs from the original encounter.
# Enemy squads, guard, hit reactions and frame analysis share the sortie rules.
var hamp_last=""
var hamp_moves={}
var hamp_summon=0.

# Every beam locks its own column at the start of its warning. No tracking after lock.
const COLUMN_HALF=31.
const COLUMN_ACTIVE=.19
var columns=[]

func start_columns():
	columns.clear()
	var warning_time=.84-.06*phase
	var interval=.425-.035*phase
	for i in range(3+phase):
		columns.append({"left":warning_time+i*interval,"lead":warning_time,
			"x":0.,"locked":false,"fired":false,"hit":false})
	timers.vertical=columns.back().left+COLUMN_ACTIVE
	timers.laser_lock=timers.vertical+3.
	timers.column_cd=timers.vertical+7.
	next_attack=timers.vertical+.7
	audio.cue("alert")
	column_step(0.)

func column_step(dt):
	if not cd("vertical") or cd("broken"):
		columns.clear()
		return
	for i in columns.size():
		var col=columns[i]
		col.left-=dt
		if col.left>col.lead or col.left<=-COLUMN_ACTIVE: continue
		if not col.locked:
			var offset=0.
			if i%2:
				# Alternate a direct shot with a lead shot. Cover the exit if stationary.
				offset=style_drift.x*122.
				if absf(offset)<70.: offset=109. if pos.x<525 else -109.
			col.x=clampf(pos.x+offset,43.,FIELD_RIGHT)
			col.locked=true
		if col.left>0: continue
		if not col.fired:
			col.fired=true
			audio.cue("impact")
			timers.kickback=.16
			shake=maxf(shake,3.)
		if not col.hit and absf(pos.x-col.x)<=COLUMN_HALF:
			if not cd("inv") and not cd("eagle"): col.hit=true
			hurt(MID)

func disrupt():
	super()
	if arena==Arena.HAMP:
		battery.clear()
		hamp_chain.clear()
	if not cd("vertical"): columns.clear()

var hamp_velocity=Vector2.ZERO
var hamp_destination=Vector2.ZERO
var hamp_cross=0.

func heavy_drift(dt,y):
	if arena!=Arena.HAMP:
		super(dt,y)
		return
	if cd("rush_warn"):
		boss=boss.move_toward(Vector2(1120,rush_y),dt*1050.)
		hamp_cross=0.
		return
	if charging() or cd("beam") or cd("transforming") or cd("counter") or cd("kickback"):
		hamp_cross=0.
		return
	hamp_cross-=dt
	if hamp_cross<=0:
		var closing=boss.x>972.
		var reach=[215.,331.,410.,370.][mode]
		var x=clampf(pos.x+reach,635.,886.) if closing else 1215.
		var lane=pos.y+style_drift.y*150.
		if absf(lane-boss.y)<112. or not closing: lane=551. if boss.y<405 else 242.
		hamp_destination=Vector2(x,clampf(lane,201.,607.))
		hamp_cross=randf_range(1.01,1.43)-phase*.083
	var delta=hamp_destination-boss
	var speed=minf(820.+phase*96.,198.+delta.length()*5.7)
	boss=boss.move_toward(hamp_destination,speed*dt)

func launch_hamp():
	begin()
	arena=Arena.HAMP
	kit.sortie=true
	z_intro=0
	capture=0
	epilogue=0
	read_form=-1
	read_damage=0
	shell_marks.clear()
	columns.clear()
	hamp_last=""
	hamp_moves.clear()
	battery.clear()
	hamp_chain.clear()
	hamp_tier=1
	hamp_cycle=0
	hamp_summon=4.
	hamp_cross=0.
	hamp_velocity=Vector2.ZERO
	# Always open with the visible assault rig, then shuffle the other three.
	mode=0
	plating=0
	mode_bag=[1,2,3]
	mode_bag.shuffle()
	next_mode=pick_mode()
	mode_time=13.
	next_attack=1.25
	timers.note=0.
	audio.cue("alert")

func summon():
	if arena!=Arena.HAMP:
		super()
		return
	var roles=["fan","sniper","ram","spiral","bloom","lance","relay"]
	var n=mini(5-escort_count(),phase+1)
	for i in n:
		var role="medic" if mode==3 and i==0 else roles[(i+turn)%roles.size()]
		var lane=202.+((turn+i*2)%5)*98
		spawn_drone(Vector2(1478,lane),Vector2(903 if role=="medic" else 615+i*68,lane),role,365+phase*40,i,1.65+i*.4)
	hamp_summon=12.-phase
	if n>0: audio.cue("alert")

func update_mobs(dt):
	if arena!=Arena.HAMP:
		super(dt)
		return
	hamp_summon-=dt*boss_tempo()
	if hamp_summon<=0 and not cd("broken"): summon()
	squad_step(dt)
	for m in mobs:
		if m.hp<=0:
			wreck(m,Color("ff9950"),82,.32)
			gain_supply(4)
	mobs=mobs.filter(func(m):return m.hp>0)

func pattern():
	if arena!=Arena.HAMP:
		super()
		return
	if charging() or cd("beam") or cd("transforming"):
		next_attack=.22
		return
	var counter=counter_form()
	var choices={"spread":4., "cannon":2., "missiles":2.}
	if not cd("battery_cd"): choices.battery=3.+phase
	match mode:
		0: choices.rush=7.
		1: choices.cannon=8.
		2: choices.missiles=7.
		3:
			if escort_count()<4 and hamp_summon<7: choices.escort=8.
			choices.spread=7.
	if counter==0: choices.rush=7.
	if counter==3: choices.cannon+=7.
	if counter==2 and pos.distance_to(boss)<PULSE_RADIUS+100: choices.pulse=9.
	if not cd("silenced") and not cd("laser_lock"):
		choices.beam=10. if counter in [1,4] else 3.+phase
		if not cd("column_cd"): choices.vertical=4.+phase+(3. if mode==2 else 0.)
	if cd("snare"): choices.erase("rush")
	if close_combat():
		choices.spread*=.25
		choices.missiles*=.39
		choices.cannon+=2.
	var action=hamp_action(choices)
	hamp_last=action
	hamp_moves[action]=hamp_moves.get(action,0)+1
	turn+=1
	timers.salvo=.4
	next_attack=1.66-phase*.17
	var aim_point=pos+style_drift*(142 if counter==1 else 45)
	match action:
		"pincer","mine","rail","siege": fire_control(action)
		"battery": mark_salvo()
		"vertical": start_columns()
		"beam":
			aim_y=clampf(aim_point.y,125,709)
			beam_lanes=[aim_y]
			for side in [-1,1]:
				var lane=aim_y+side*213
				if beam_lanes.size()<phase and lane>=125 and lane<=709: beam_lanes.append(lane)
			timers.windup=1.45-.11*phase
			timers.laser_lock=4.6
			next_attack=2.36
			audio.cue("alert")
		"rush":
			timers.rush_warn=1.14-.055*phase
			rush_y=clampf(aim_point.y,125,709)
			audio.cue("alert")
		"cannon":
			timers.counter=1.15 if counter==3 else .78
			if mode==1: timers.armor=1.32
			audio.cue("lock")
		"pulse":
			close_time=0
			timers.pulse=PULSE_WINDUP
			audio.cue("alert")
		"escort": summon()
		"missiles":
			for j in [-1,1] if close_combat() else [-1,0,1]:
				projectile("rocket",boss+Vector2(-85,j*58),Vector2(-294 if pos.x<boss.x else 294,j*213),MID)
			audio.cue("rush")
		"spread":
			var axis=boss.direction_to(aim_point)
			var width=2 if close_combat() else 4+phase
			for j in range(-width,width+1):
				pellet(boss,axis.rotated(j*.169),310+phase*15,LOW,1 if j%2 else 0)
			audio.cue("shot")

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if arena==Arena.LEGACY:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	if arena==Arena.HAMP:
		shell_step(dt)
		column_step(dt)
		battery_step(dt)
		if not cd("memory"): read_damage=maxf(0,read_damage-dt*1200.)
		var start=boss
		super(dt,rushing,firing,pulsing,returning_fire)
		hamp_velocity=hamp_velocity.lerp((boss-start)/maxf(dt,.001),1.-exp(-dt*14.))
		return
	if arena==Arena.SWARM: swarm_step(dt)
	else:
		zeke_step(dt,firing)
		if not capture: update_shots(dt)
	finish_battle()
