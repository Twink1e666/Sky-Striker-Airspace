extends Node2D
const Kit = preload("res://hangar.gd")
const Audio = preload("res://sound.gd")
const HAND_KEYS = [KEY_1,KEY_2,KEY_3,KEY_4]
const MODES = HAND_KEYS
var bindings=preload("res://controls.gd").new()
func key_text(code): return bindings.text(code)

const BOSS_HP = 71400.0
const BOSS_DAMAGE=1.05
const CORE_HALF_HEIGHT = 70.0
const HULL_HALF_HEIGHT = 177.0
const PULSE_RADIUS = 340.0
const PULSE_WINDUP = 1.2
const BREAK_LIMIT = 1620.0
const BREAK_DURATION = 5.0
var audio = Audio.new()
var counts = Kit.DEFAULT.duplicate()
var kit = Kit.new()
var screen = "ready"
var pending_attack = {}
const GOLD_COUNTER=Color("ffda6c")
const COUNTER_TIME=2.0
const SLIP_TIME=1.1
const PERFECT_SLIP=1.65
var combo_name=""
var menu = ""
var choices = []
var searches = 0
var preferred = -1
var return_form = false
var t = 0.0
var real_t = 0.0
const MAX_HP=1500.
const LOW=150.
const MID=250.
const HIGH=400.
var hp=MAX_HP
var graze=0
var focus=false
var last_loss=0.
const MAX_EN=1500.
const DASH_EN_PER_SECOND=600.
const BARRIER_COST=1200.
const BARRIER_COOLDOWN=50.
const WATER_RESERVE=500.
const WATER_RATE=1.5
const WATER_COOLDOWN=15.
const HIT_REGEN=1./6.
var energy=MAX_EN:
	set(value): energy=clampf(value,0.,MAX_EN)
const MARK_DAMAGE=.30
const MARK_EXTENSION=3.
const MARK_TIME=12.
const MARK_COOLDOWN=2.*MARK_TIME
const CLEAN_TIME=15.
var clean_time=0.
var clean_bonus=false
var wound=0.
var wound_axis=Vector2.RIGHT
var wound_guarded=false
var kick_vector=Vector2.ZERO
var interrupt_at=Vector2.ZERO
func clean_flight(): return false

const LASER_MAX=1.1
var boss_mark={}
var payload=preload("res://ordnance_system.gd").new()


func rejects(_source): return false

var resisted_form=-1
var burns=[]
var spraying=false
var spray_tick=0.
var spray_age=0.
var spray_lag=0.
var repeat_heavy=false
var turns=1
var double_cut=false
var revived = false
var pos = Vector2(255,415)
var move_dir = Vector2.ZERO
var dash_dir = Vector2.ZERO
var melee:
	get: return kit.mode_b
	set(value): kit.mode_b=value
var guarding = false
var chain = ""
var hold_time = -1.0
var timers = {}
var effects = []
var shots = []
var mobs = []
var boss = Vector2(1120,395)
var boss_hp = BOSS_HP
var stagger = 0.0
var phase = 1
var turn = 0
var next_attack = 2.5
var close_time = 0.0
var aim_y = 0.0
var beam_lanes = []
var warning = ""
var notice = ""
var anchors = 0
var charm = false
var shield = 0
var next_swap = 0
var pierce = false
var shake = 0.0
var hitstop = 0.0
const INTRO_LENGTH = 1.54
var cutin_left=0.0
var show_intros=true
var shown={}
var swing_dir=1.0
var motion_length=0.0
var spinning=false
var swing_reach=165.0
const IGNITION_LENGTH=0.82
const JAM_NEAR=245.
const JAM_RESIST=12.
var jam_fields=[]
var skill_id=-1
var skill_axis=Vector2.RIGHT
var ignition_axis=Vector2.RIGHT
const MODES_CN=["歼灭","要塞","轰炸","支援"]
const MODE_COLOR=["ff5669","67bcff","ffbd54","50f6ae"]
const MATCHUP=[[0.85,1.4,0.65,1.0,0.85],[0.85,0.60,1.5,0.85,1.0],[0.85,0.85,0.8,1.4,1.0],[0.85,1.0,0.85,0.75,1.4]]
var mode=0
var next_mode=0
var mode_bag=[]
var mode_time=0.0
var prior_mode=0
var plating=0.0
var rush_y=0.0
var guard_time=0.
var guard_release=0.
var supply=0.0
var link=0
var extra_charge=false
var auto_arm=false
var linked_from=0
var work_count=0
var selects=0
var archive=[]
var anchor_slot=-1
var queued_cut={}
var lunge=0.0
var lunge_dir=Vector2.RIGHT
const LUNGE_SPEED=2250.
var cursor_at=null
var swing_axis=Vector2.RIGHT
var volley_axis=Vector2.RIGHT
enum Arena { LEGACY, SWARM, ZEKE, HAMP, AZALEA, ACE }
var arena=Arena.LEGACY
const FLARE_RANGE=515.
const DIRECT_FIRE=2.
const SPRAY_DAMAGE=201.*DIRECT_FIRE
const FIELD_RIGHT=1389.
var easy_mode=false
const Rig=preload("res://roze_rig.gd")
var roze_selected=false
const ZeroRig=preload("res://zero_rig.gd")
var zero_selected=false
var fusion=null
var other_deck=[]
var gate_spell=-1
var gate_pairs=0

func zero_active():
	return fusion!=null and fusion.active

func set_zero(load_zero):
	if load_zero==zero_selected: return
	zero_selected=load_zero
	if load_zero: roze_selected=false
	if not other_deck:
		other_deck=counts.duplicate()
		var slot=6 if counts[6]>0 else counts.find(counts.max())
		other_deck[slot]-=1
		other_deck[13]=1
	var previous=counts
	counts=other_deck
	other_deck=previous
	kit=Kit.new(counts)

func boost():
	return 2. if zero_active() else 1.

func clean_stacks():
	return mini(6,floori((clean_time+.00001)/CLEAN_TIME))

func clean_gain():
	return .05*clean_stacks()*boost()

# support = equipped rescue option; roze = currently on the field.
var support=null
var roze=null

func frame_name(f):
	if f==0 and zero_active(): return "零露"
	return Rig.NAMES.get(f,Kit.FORMS[f]) if roze else Kit.FORMS[f]

func frame_tint(f):
	if f==0 and zero_active(): return Color("9ef1ff")
	return Color(Rig.HUES.get(f,Kit.TINT[f]) if roze else Kit.TINT[f])

func special_mount():
	return roze!=null

func flame_frame():
	return not roze and kit.form==2


# The campaign enables this only for eligible boss encounters.
func easy_boss():
	return false

func boss_tempo():
	return .85 if easy_boss() else 1.

func incoming_multiplier(target=null):
	var bonus=1.+clean_gain()
	if easy_boss() and (target==null or target.get("wing",false) or target.get("role")=="pod"):
		return 1.2*bonus
	return bonus

const TIDE_RANGE=480.
const TIDE_DAMAGE=110.
const FLARE_RADIUS=162.
const ZEKE_RADIUS=63.

# Airborne fighters use a circular hurtbox. HAMP uses its rectangular hull.
func fighter_radius():
	if arena==Arena.AZALEA: return 54. if phase==1 else 82.
	return ZEKE_RADIUS

func vulnerable_hp():
	return boss_hp


func aim():
	if cursor_at==null: return Vector2.RIGHT
	var delta=cursor_at-pos
	return delta.normalized() if delta.length_squared()>36 else swing_axis

func launch(preview_hand=false):
	begin(preview_hand)

# Detached barrier nodes are also in mobs so every weapon uses the same hit path.
var core_seals=[]

func boss_targetable():
	return arena!=Arena.SWARM and core_seals.is_empty()

func closest_enemy(origin,axis=Vector2.ZERO):
	var target=null
	var best=INF
	if boss_targetable() and (boss-origin).dot(axis)>=0:
		target=boss
		best=origin.distance_squared_to(boss)
	for m in mobs:
		if m.hp<=0 or m.ally>0 or (m.p-origin).dot(axis)<0: continue
		var score=origin.distance_squared_to(m.p)*(.18 if m.get("module",false) else 1.)
		if score<best:
			best=score
			target=m.p
	return target

var summary={}
var ignition=0.0
var preview=false
var old_health=BOSS_HP
var burst_damage=0.0
var finale=0.0

func ignite():
	ignition=IGNITION_LENGTH
	ignition_axis=aim()
	audio.cue("lock")
	timers.swing=0
	queued_cut.clear()
	timers.attack=0

func advance_ignition(dt):
	var before=ignition
	ignition=maxf(0,ignition-dt)
	if before>0.55 and ignition<=0.55: audio.cue("kindle")
	if before>0.21 and ignition<=0.21:
		audio.cue("cleave")
		if not preview:
			fx("ignition",pos,Color("ff620d"),74,.23)
			effects.back().axis=ignition_axis
			shake=1.8

func _init():
	add_child(audio)

func _ready():
	set_process_input(true)

func begin(use_preview=false):
	clean_time=0.
	clean_bonus=false
	wound=0.
	wound_axis=Vector2.RIGHT
	wound_guarded=false
	kick_vector=Vector2.ZERO
	fusion=ZeroRig.new() if zero_selected else null
	support=Rig.new() if roze_selected and not fusion else null
	payload=preload("res://ordnance_system.gd").new()
	roze=null
	core_seals.clear()
	audio.stop_intro()
	arena=Arena.LEGACY
	cursor_at=null
	swing_axis=Vector2.RIGHT
	if not use_preview:
		kit = Kit.new(counts)
	pending_attack.clear()
	pos = Vector2(255,415)
	boss = Vector2(1120,395)
	hp=MAX_HP
	graze=0
	focus=false
	energy=MAX_EN
	burns.clear()
	boss_mark.clear()
	cancel_trigger()
	boss_hp = BOSS_HP
	stagger = 0
	t = 0
	turn = 0
	phase = 1
	next_attack = 2.5
	close_time = 0.0
	hold_time = -1
	shield = 0
	anchors = 0
	next_swap = 0
	shake = 0
	hitstop = 0
	ignition=0
	guard_time=0.
	guard_release=0.
	supply=0
	link=0
	extra_charge=false
	auto_arm=false
	linked_from=0
	work_count=0
	selects=0
	archive.clear()
	anchor_slot=-1
	charm=false
	return_form=false
	preferred=-1
	searches=0
	choices.clear()
	queued_cut.clear()
	lunge=0
	preview=false
	old_health=BOSS_HP
	burst_damage=0
	finale=0
	summary={"swaps":0,"hands":0,"mounts":0,"recover":0,"arms":0,"breaks":0,"peak":0,"melee":0.0,"gun":0.0,"spell":0.0,"switch":0.0}
	mode_bag.clear()
	mode=-1
	next_mode=pick_mode()
	shift_mode(true)
	cutin_left=0.0
	shown.clear()
	swing_dir=1.0
	spinning=false
	revived = false
	melee = false
	guarding = false
	pierce = false
	move_dir=Vector2.ZERO
	chain = ""
	warning = ""
	beam_lanes.clear()
	notice = ""
	menu = ""
	mobs.clear()
	shots.clear()
	effects.clear()
	jam_fields.clear()
	skill_id=-1
	timers.clear()
	screen = "fight"
	say("接敌  /  鼠标瞄准    每斩发射刀波",2.8)

func prepare():
	begin()
	screen="ready"
	timers.clear()

func cd(key):
	return timers.get(key,0.0)

func say(msg,duration=1.6):
	notice = msg
	timers.note = duration

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "fight":
		pause_flight()

func cancel_trigger():
	spraying=false
	repeat_heavy=false
	spray_tick=0.
	hold_time=-1.

func pause_flight():
	cancel_trigger()
	screen = "pause"
	pending_attack.clear()
	hold_time = -1
	guarding = false

func choice_rect(i):
	return Rect2(230+(i%4)*248,236+floori(i/4.0)*83,238,73)

func build_rect(i):
	return Rect2(132+(i%2)*595,161+floori(i/2.0)*71,580,65)

# The fifth sector follows the active pilot. Zeke is only selectable from Roze.
func release_frame(): pass

func support_sector():
	return 5 if fusion or (roze and kit.form==0) else 0

func sector_pos(f):
	var angle=TAU*(f-1 if f>=1 and f<=4 else 4)/5.
	return Vector2(720,401)+Vector2.UP.rotated(angle)*265.

func wheel_pick(p):
	for f in [1,2,3,4,support_sector()]:
		if Rect2(sector_pos(f)-Vector2(110,64),Vector2(220,128)).has_point(p): return f
	return -1

func _input(event):
	if screen=="fight" and menu=="" and event is InputEventMouse and (event is InputEventMouseMotion or event.position!=Vector2.ZERO):
		cursor_at=event.position
	var key = event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var mouse = event.button_index if event is InputEventMouseButton and event.pressed else 0
	var p = event.position if event is InputEventMouse else get_local_mouse_position()
	if key == KEY_M:
		audio.muted = not audio.muted
		return
	if key==KEY_V:
		show_intros=not show_intros
		cutin_left=0
		audio.stop_intro()
		return
	if screen=="ready" and key==KEY_J:
		preview=true
		ignite()
		return
	if screen=="ready" and preview and (key or mouse):
		preview=false
		ignition=0
		return
	if screen=="fight" and cutin_left>0 and (mouse or key):
		cutin_left=0
		audio.stop_intro()
		if mouse or key==KEY_ENTER: return
	if screen=="win" and finale>0 and (mouse or key):
		finale=0
		return
	if screen=="build":
		if key==KEY_ESCAPE or key==KEY_B or key==KEY_ENTER or (mouse==1 and Rect2(1130,673,178,54).has_point(p)):
			if counts.reduce(func(a,b):return a+b)==20:
				prepare()
			return
		if key==KEY_BACKSPACE:
			counts = Kit.DEFAULT.duplicate()
			if zero_selected:
				counts[6]-=1
				counts[13]=1
		for i in Kit.CARDS.size():
			if i==13 and not zero_selected: continue
			if build_rect(i).has_point(p):
				var old_count=counts[i]
				if mouse==2: counts[i]=maxi(0,counts[i]-1)
				if mouse==1 and counts.reduce(func(a,b):return a+b)<20: counts[i]=mini(3,counts[i]+1)
				if old_count!=counts[i]: audio.cue("draw" if mouse==1 else "remove")
		return
	if screen!="fight":
		if screen=="pause":
			if key in [KEY_TAB,KEY_ESCAPE,KEY_ENTER]: screen="fight"
			if key==KEY_BACKSPACE: prepare()
		elif key==KEY_B:
			screen="build"
		elif key==KEY_ENTER or key==KEY_KP_ENTER or (mouse==1 and Rect2(521,587,398,65).has_point(p)):
			launch(screen=="ready")
		return
	if key==KEY_ESCAPE or key==KEY_TAB:
		if menu!="" and key==KEY_ESCAPE:
			cancel_menu()
		else:
			pause_flight()
		return
	if menu!="":
		if menu=="recover_card" and return_form and mouse==2:
			for i in choices.size():
				if choice_rect(i).has_point(p):
					select_item(choices[i],true)
					return
		if mouse==2 or (key==KEY_Q and menu=="wheel"):
			cancel_menu()
		elif menu=="wheel":
			var f = MODES.find(key)+1
			if mouse==1:
				f=wheel_pick(event.position)
				if f in [0,5]:
					if fusion: request_zero()
					elif support: request_support(f==5)
					else: release_frame()
					return
			if f>0: change_form(f)
		elif mouse==1:
			for i in choices.size():
				if choice_rect(i).has_point(p):
					select_item(choices[i])
					break
		return
	if key==KEY_G:
		resupply()
		return
	if key == KEY_Q:
		pending_attack.clear()
		hold_time=-1
		cancel_trigger()
		menu="wheel"
		audio.cue("select")
	elif key in HAND_KEYS:
		cast(HAND_KEYS.find(key))
	elif key in [KEY_CAPSLOCK,KEY_X]:
		if roze and roze.dash_attack: return
		if zero_active() and fusion.busy(): return
		if kit.form==0 and not zero_active():
			say(frame_name(0)+"每斩发射刀波")
		else:
			cancel_trigger()
			melee=not melee
			queued_cut.clear()
			timers.swing=0
			lunge=0
			pending_attack.clear()
			hold_time=-1
			chain=""
			timers.attack=minf(cd("attack"),0.07)
			audio.cue("switch")
	elif key==KEY_SPACE:
		evade(direction())
	elif key==KEY_E and guard_time==0 and not cd("stun"):
		if cd("parry_lock")==0:
			timers.parry=0.25 if kit.form==3 else 0.15
			timers.parry_lock=0.52
	elif mouse==2:
		if not melee and kit.form in [1,2,4] and not (roze and kit.form==2):
			if kit.form==2:
				spraying=energy>0
				spray_tick=.1
				spray_age=0.
				spray_lag=0.
				volley_axis=aim()
			else:
				repeat_heavy=true
				queue_attack(true,false)
		elif can_finish():
			# The press commits the finisher. Its release must never queue another R.
			hold_time=-1
			queue_attack(true,false)
		elif close_combat() and chain=="L" and cd("chain") and pending_attack and not pending_attack.heavy:
			# Both taps arrived during the first swing. Keep the second L in front.
			pending_attack.follow_up=true
			hold_time=-1
		else:
			hold_time=0.0
	elif event is InputEventMouseButton and not event.pressed and event.button_index==2:
		if hold_time>=0:
			# Keep the release time in the input buffer, including a release during recoil.
			if roze and kit.form==2 and not melee: queue_attack(true,minf(hold_time,1.1) if hold_time>=.55 else false)
			elif kit.form==1 and melee: queue_attack(true,minf(hold_time,LASER_MAX))
			else: queue_attack(true,hold_time>=.55)
		cancel_trigger()
	elif mouse==1:
		queue_attack(false,false)

func bonus_dash():
	return roze and kit.form==2 and cd("dash_cd") and roze.extra<(2 if roze.sealed.size()>=2 else 1)

func dash_price():
	if bonus_dash(): return 0
	# Ignore floating point residue when a frame ends exactly on the cooldown.
	return maxi(0,ceili(cd("dash_cd")*DASH_EN_PER_SECOND-.00001))

func evade(dir):
	if cd("stun")>0: return
	var cost=dash_price()
	if energy<cost:
		say("提前闪避需要 %d EN"%cost,.55)
		return
	if roze and kit.form==2:
		if cd("dash") or roze.dash_attack: return
		roze.extra=roze.extra+1 if bonus_dash() else 0
	energy-=cost
	timers.evaded=0.
	cancel_trigger()
	dash_dir=dir if dir!=Vector2.ZERO else Vector2.RIGHT
	timers.dash=0.16
	timers.slip=maxf(cd("slip"),SLIP_TIME)
	timers.wake=0.31
	timers.dash_cd=.9 if kit.form==1 else 1.5
	timers.inv=maxf(cd("inv"),0.22)
	if cd("swing")>0 and queued_cut.is_empty():
		timers.attack=0
		timers.swing=0
	audio.cue("rush")

func can_finish():
	return close_combat() and chain=="LL" and cd("chain")>0

func queue_attack(heavy,charged):
	if guarding and cd("riposte")==0: return
	if cd("attack")<=0 and not guarding:
		pending_attack.clear()
		attack(heavy,charged)
	else:
		if not heavy and pending_attack and (pending_attack.follow_up or pending_attack.heavy): return
		pending_attack={"heavy":heavy,"charged":charged,"follow_up":false}
		var buffer=0.19
		if close_combat() and chain in ["L","LL"] and cd("chain")>0:
			buffer=0.48
		timers.input_window=buffer

func direction():
	return Vector2(float(bindings.held(KEY_D))-float(bindings.held(KEY_A)),float(bindings.held(KEY_S))-float(bindings.held(KEY_W))).normalized()

func close_select():
	menu=""
	choices.clear()
	hold_time=-1

func cancel_menu():
	var old = menu
	close_select()
	if old=="recover_card": offer_form()
	if old=="base": selects=0

func unique_list(list, exclude=-1):
	var items=[]
	for id in list:
		if id!=exclude and not items.has(id): items.append(id)
	items.sort()
	return items

func offer_form():
	choices=[]
	for f in range(1,5):
		if kit.used[f]>0: choices.append(f)
	if not choices.is_empty(): menu="recover_form"

func salvage(enhanced):
	return_form=enhanced
	choices=unique_list(kit.grave,6)
	if choices.is_empty(): offer_form()
	else: menu="recover_card"

func gate_menu():
	choices=unique_list(kit.grave,13)
	if kit.used.max()>0 and choices:
		menu="gate_card"
	else:
		close_select()
		say("双纽闪门  /  已回收 %d 组"%gate_pairs)

func select_item(id,prefer_frame=false):
	var kind = menu
	if not choices.has(id): return
	if kind=="search" and not kit.deck.has(id):
		choices=unique_list(kit.deck,0)
		if not choices: close_select()
		return
	if kind in ["recover_card","base"] and not kit.grave.has(id):
		choices=unique_list(kit.grave,6 if kind=="recover_card" else -1)
		if not choices: cancel_menu()
		return
	if kind=="recover_form" and kit.used[id]==0:
		close_select()
		offer_form()
		return
	close_select()
	match kind:
		"zero_search":
			if not kit.deck.has(id): return
			kit.deck.erase(id)
			if not kit.hand.has(-1):
				# Reserve first so cancelling the slot picker keeps the selected spell.
				kit.reserve.push_front(id)
				kit.flags.push_front(false)
				menu="zero_slot"
				choices=[0,1,2]
			else: kit.fill(id)
		"zero_slot":
			if kit.ephemeral[id]: kit.exiled.append(kit.hand[id])
			else:
				kit.deck.append(kit.hand[id])
				kit.deck.shuffle()
			kit.hand[id]=-1
			kit.fill(kit.reserve.pop_front(),id,kit.flags.pop_front())
		"gate_card":
			gate_spell=id
			for f in range(1,5):
				if kit.used[f]>0: choices.append(f)
			if choices: menu="gate_frame"
		"gate_frame":
			if kit.used[id]>0 and kit.grave.has(gate_spell):
				recycle(gate_spell)
				repair_frame(id)
				gate_pairs+=1
				var heal=minf(200.,MAX_HP-hp)
				hp+=heal
				fx("heal",pos,Color("68ffeb"),heal,.55)
			gate_menu()
		"search":
			kit.deck.erase(id)
			kit.fill(id,preferred)
			preferred=-1
			searches-=1
			if searches>0:
				choices=unique_list(kit.deck,0)
				if not choices.is_empty(): menu="search"
		"base":
			recycle(id)
			selects-=1
			if selects>0 and kit.grave: base_choice()
		"recover_card":
			summary.recover+=1
			kit.grave.erase(id)
			if return_form and not prefer_frame:
				kit.fill(id)
				return_form=false
			else:
				kit.deck.append(id)
				kit.deck.shuffle()
			offer_form()
		"recover_form":
			repair_frame(id)
			if return_form and not kit.sealed:
				return_form=false
				kit.lock[id]=0
				kit.swap_cd=0
				say("整备完成   /   按 Q 换装")
	audio.cue("equip" if kind=="recover_form" else "draw")

func request_support(zeke=false,automatic=false):
	if not support or hp<=0 or (not automatic and cd("stun")): return
	if zeke:
		if roze and kit.form==2: return
		if not roze or support.links<2:
			say("先按 "+key_text(KEY_0)+" 召唤露世  /  需要 LINK ×2")
			return
	elif not automatic:
		if support.cooldown>0:
			say("露世支援  /  %.1f 秒"%support.cooldown)
			return
		if roze and kit.form==0:
			say("露世已出战  /  按 "+key_text(KEY_5)+" 换装泽克")
			return
	var first=not support.called
	if kit.form==3: payload.leave_water(self)
	roze=support
	kit.equip_support(2 if zeke else 0)
	roze.enter(self,zeke)
	close_select()
	queued_cut.clear()
	pending_attack.clear()
	chain=""
	ignition=0.
	lunge=0.
	guarding=false
	spinning=false
	double_cut=false
	for id in ["attack","kick","volley","swing","skill","dash","dash_cd","tether","winch","combo_fx","block_glow","recoil","hurt","stun","relay"]:
		timers[id]=0.
	reset_weapon()
	summary.swaps+=1
	if first:
		hp=MAX_HP
		clear_hostile()
		last_loss=0.
		timers.loss=0.
	timers.inv=maxf(cd("inv"),2.5 if automatic else .48)
	timers.swap_fx=.48
	audio.cue("chain" if zeke else "switch")
	say("泽克  /  LINK −1" if zeke else ("露世支援  /  生命全满  ·  LINK +1" if first else "露世支援  /  LINK +1"))

func request_zero():
	if not fusion or hp<=0 or cd("stun"): return
	if zero_active():
		close_select()
		return
	if kit.swap_cd>0:
		say("换装冷却  %.1f s"%kit.swap_cd)
		return
	if kit.form==3: payload.leave_water(self)
	close_select()
	queued_cut.clear()
	pending_attack.clear()
	hold_time=-1.
	chain=""
	guarding=false
	lunge=0.
	ignition=0.
	summary.swaps+=1
	if kit.form: timers.relay=4.
	kit.equip_support(0)
	kit.seal()
	fusion.active=true
	reset_weapon()
	for id in ["attack","kick","volley","swing","skill","tether","winch","chain"]: timers[id]=0.
	timers.swap_fx=.5
	timers.inv=maxf(.65,cd("inv"))
	if next_swap:
		timers.power=9. if next_swap==2 else 5.
		timers.amp=timers.power if next_swap==2 else 0.
		next_swap=0
	if show_intros and not shown.has(5):
		cutin_left=INTRO_LENGTH
		shown[5]=true
		audio.play_intro(5)
	else: audio.cue("equip")
	choices=unique_list(kit.deck)
	if choices: menu="zero_search"
	say("零露  /  连刀可解除机甲封锁",2.8)

func change_form(f, immediate=false):
	if kit.sealed or (fusion and fusion.busy()):
		say("使用连刀解除封锁" if kit.sealed else "攻击中")
		return
	if f<=0 or f>=5 or kit.stock[f]==0 or (not roze and kit.form==f):
		if f>0 and f<5: say(Kit.FORMS[f]+"  /  "+kit.blocked(f))
		return
	if not immediate and kit.blocked(f)!="":
		say(Kit.FORMS[f]+"  /  "+kit.blocked(f))
		return
	if fusion: fusion.leave()
	var old=0 if roze else kit.form
	if old==3: payload.leave_water(self)
	if roze:
		roze.leave()
		roze=null
	close_select()
	queued_cut.clear()
	ignition=0
	lunge=0
	summary.swaps+=1
	if cd("link")>0: timers.link=minf(4.0,cd("link")+0.9)
	if old!=0:
		timers.relay=4.0
		for id in ["free_dash","ember","shell","grip"]: timers[id]=0
		timers[["","free_dash","ember","shell","grip"][old]]=5.0
		linked_from=old
		timers.combo_fx=0.55 if next_swap else 0.0
	kit.equip(f)
	reset_weapon()
	if show_intros and not shown.has(f):
		cutin_left=INTRO_LENGTH
		shown[f]=true
		audio.play_intro(f)
	else:
		audio.cue("equip")
	pending_attack.clear()
	chain=""
	hold_time=-1
	timers.attack=0.0
	timers.inv=maxf(0.32,cd("inv"))
	timers.swap_fx=0.48
	timers.swing=0.0
	timers.kick=0.0
	timers.volley=0.0
	timers.block_glow=0.0
	timers.skill=0.0
	fx("burst",pos,frame_tint(f),115,0.48)
	if old!=0 and (arena==Arena.LEGACY or next_swap):
		var burst=next_swap>0
		var base_damage=[0,585,840,510,675][f]
		strike(base_damage+(1100 if burst else 0),125 if burst else 56,true,null,false,"switch")
		fx("relay",boss,frame_tint(f),180 if burst else 100,0.46)
		if burst:
			shake=8
			hitstop=0.065
			audio.cue("boom")
			match f:
				1: timers.free_dash=5
				2: timers.blaze=maxf(4,cd("blaze"))
				3: timers.shell=5
				4: apply_stagger(160)
	if next_swap:
		timers.power=9.0 if next_swap==2 else 5.0
		timers.amp=timers.power if next_swap==2 else 0.0
		next_swap=0
	if f==2: salvage(false)

func reset_weapon():
	cancel_trigger()
	energy+=MAX_EN*.5

func close_combat():
	return kit.form==0 or (melee and kit.form!=1)

func mode_title():
	if zero_active(): return "B  雷光重刃" if melee else "A  流晶连斩"
	if not kit.form: return frame_name(0)+"  /  剑术"
	if roze and kit.form==2: return "B  穿身连斩" if melee else "A  突进齐射"
	return (["","B  速射激光","B  爆炎十字","B  水刃回旋","B  重装拳"][kit.form] if melee else ["","A  分裂导弹","A  火焰喷射","A  水流炮","A  飞拳散射"][kit.form])

func repair_frame(id=0):
	if id==0:
		var preferred=next_mode+1 if mode_time<5 else mode+1
		id=preferred if kit.used[preferred]>0 else kit.used.find(kit.used.max())
	if id<=0 or kit.used[id]==0: return
	kit.recover(id)
	summary.arms+=1

func recycle(id,temporary=false):
	if not kit.grave.has(id): return
	kit.grave.erase(id)
	if temporary: kit.fill(id,-1,true)
	else:
		kit.deck.append(id)
		kit.deck.shuffle()
	summary.recover+=1

func base_choice():
	choices=unique_list(kit.grave)
	if not choices.is_empty(): menu="base"

func resupply():
	if cd("restock")>0: return
	if supply<100 and kit.grave.size()<12:
		say("回收进度 %d%%   /   近战终结、弹反或破甲积累"%supply)
		return
	if not kit.grave and not kit.used.max(): return
	supply=0
	timers.restock=20
	var pool=kit.grave.duplicate()
	pool.shuffle()
	var count=mini(3,pool.size())
	for j in count: recycle(pool[j])
	audio.cue("lock")
	say("回收 %d 张  /  已洗回牌库"%count)
	return_form=false
	offer_form()

func gain_supply(value):
	supply=minf(100,supply+value)

func spell_chain():
	if cd("link")==0 or link>=5: link=0
	link+=1
	if link==2: audio.cue("chain")
	timers.link=3.0
	summary.peak=maxi(summary.peak,link)
	match link:
		3: extra_charge=true
		4:
			var slot=kit.hand.find(-1)
			if slot!=-1: kit.slots[slot]=0
		5:
			if kit.grave: recycle(kit.grave.pick_random())

func facilities(dt):
	var expired=[]
	for k in ["field","work","base"]:
		if cd(k)>0 and cd(k)<=dt: expired.append(k)
	for k in expired:
		if k=="field": repair_frame()
		elif k=="work":
			var pool=kit.grave.duplicate()
			pool.erase(11)
			pool.shuffle()
			for j in mini(pool.size(),work_count): recycle(pool[j],true)
			work_count=0
		else:
			if auto_arm: repair_frame()
			if kit.grave: archive.append(3)
	if archive and menu=="" and kit.grave:
		selects=archive.pop_front()
		base_choice()

func cast(i):
	if i==3 and zero_active():
		fusion.mount(self)
		return
	if roze and i in roze.sealed:
		say("魔法槽封锁  /  离开泽克后恢复")
		return
	if i==3 and special_mount():
		roze.mount(self)
		return
	if i==anchor_slot and cd("tether")>0:
		lunge_dir=pos.direction_to(boss)
		lunge=maxf(0,pos.distance_to(boss)-136)
		timers.tether=0
		timers.inv=maxf(cd("inv"),0.27)
		timers.winch=lunge/LUNGE_SPEED+.09
		audio.cue("gust")
		return
	var fixed=i==3
	var id=kit.mounts[kit.form] if fixed else kit.hand[i]
	if id<0 or (fixed and kit.mount_cd[kit.form]>0): return
	var enhanced=kit.grave.size()>=3 or extra_charge
	var cost=Kit.MOUNT_COST if fixed else Kit.HAND_COST
	if energy<cost:
		say("能量不足  /  近战命中或精准格挡回能")
		return
	if id==0 and unique_list(kit.deck,0).is_empty(): say("没有可检索的魔法"); return
	if id==6 and unique_list(kit.grave,6).is_empty() and kit.used.max()==0: say("暂无可回收资源"); return
	if id==7 and shield>0: say("无人机正在护航"); return
	if id==13 and (not fusion or not kit.used.max() or not unique_list(kit.grave,13)):
		say("双纽闪门需要已使用的机甲和墓地中的魔法")
		return
	if id>=10 and id<=12 and cd(["base","work","field"][id-10])>0: say("设施运转中"); return
	energy-=cost
	if fixed:
		summary.mounts+=1
	else:
		summary.hands+=1
		if cd("work")>0: work_count=mini(3,work_count+1)
		gain_supply(6)
	kit.consume(i)
	extra_charge=false
	timers.skill=0.43
	skill_id=id
	skill_axis=aim()
	pending_attack.clear()
	if kit.form==4 and hp<MAX_HP:
		var gain=minf(150,MAX_HP-hp)
		hp+=gain
		fx("heal",pos,Color("59ffba"),gain,.72)
	hold_time=-1
	if id==2:
		cancel_trigger()
		ignite()
	elif id==3: audio.cue("scan")
	elif id==4: audio.cue("vector")
	elif id==5: audio.cue("latch")
	else: audio.cue("scan" if id==0 else "spell")
	if id not in [2,3,4,5]:
		fx("sigil",pos,Color(["46eaff","d4ff92","ff6926","27bcff","8dff55","ffcf47","ffae45","c9ff70","67ffec","ffc033","ffba32","5affcf","638cff","91faff"][id]),114,0.55)
	say(("强化  /  " if enhanced else "启动  /  ")+Kit.CARDS[id])
	match id:
		0:
			searches=2 if enhanced else 1
			preferred=i
			choices=unique_list(kit.deck,0)
			menu="search"
		1:
			kit.unlock(true)
			next_swap=2 if enhanced else 1
		2:
			timers.blaze=5.0
			timers.flame=timers.blaze if enhanced else 0.0
			pierce=true
		3: jam(enhanced)
		4:
			ranged_shot("wave",pos,skill_axis*1120,1750,enhanced)
			shots.back().vector_cast=true
			fx("diffuser",pos,Color("98ff67"),115,.42)
			effects.back().axis=skill_axis
			if enhanced and laser_charging(): disrupt()
		5:
			anchor_slot=i
			anchors=3
			charm=enhanced
			projectile("anchor",pos,skill_axis*1200,420,charm)
		6: salvage(enhanced)
		7: shield=2 if enhanced else 1
		8:
			timers.eagle=2.2*boost()
			timers.reflect=timers.eagle if enhanced else 0.0
		9: ranged_shot("shark",pos,aim()*1580,1150,enhanced)
		10:
			timers.base=10
			auto_arm=enhanced
			timers.forge=10
		11:
			timers.work=12
			work_count=0
		12: timers.field=15
	spell_chain()
	if id==13:
		gate_pairs=0
		gate_menu()

func jam(enhanced):
	var duration=1.25 if enhanced else .8
	var radius=440. if enhanced else 330.
	var water=kit.form==3 and arena!=Arena.LEGACY
	var field={"p":pos,"axis":skill_axis,"r":radius,"water":water,
		"life":duration,"maxlife":duration,"boost":enhanced}
	jam_fields.append(field)
	if laser_charging() and not cd("immune"):
		disrupt()
		interrupt_at=boss
		timers.jam_break=.79
		timers.immune=JAM_RESIST
		fx("scramble",boss,Color("78edff"),104,.5)
		audio.cue("parry")
		if enhanced:
			timers.silenced=4
			apply_stagger(180)
	elif cd("immune"): say("主炮抗性中  /  拦截与眩晕仍生效")
	# Shizuku's opening pulse dispels even heavy shots. Only pellets
	# are intercepted by the lingering screen, including newly spawned ones.
	if water: clear_hostile(JAM_NEAR)
	for shot in shots:
		if shot.kind=="orb" and screen_entry(field,shot.p,shot.p)==0.:
			shot.age=10
			fx("cancel",shot.p,Color("79ebff"),17,.16)
	shots=shots.filter(func(s):return s.age<6)
	for m in mobs:
		if m.ally>0 or m.get("hp",1)<=0 or m.p.distance_to(pos)>radius: continue
		m.stun=maxf(m.stun,3. if enhanced else 2.)
		fx("scramble",m.p,Color("78edff"),50,.38)

# Return the first contact as a fraction of this tick, including a round
# spawned inside the field. Rear hits must still land before crossing it.
func disk_entry(center,radius,a,b):
	if a.distance_squared_to(center)<=radius*radius: return 0.
	if a==b: return INF
	var entry=Geometry2D.segment_intersects_circle(a,b,center,radius)
	return entry if entry>=0. else INF

func screen_entry(field,a,b):
	var center=field.p
	var near_hit=disk_entry(center,JAM_NEAR,a,b) if field.water else INF
	var d0=(a-center).dot(field.axis)
	var d1=(b-center).dot(field.axis)
	if d0<0 and d1<0: return near_hit
	var start=d0/(d0-d1) if d0<0 else 0.
	var end=d0/(d0-d1) if d1<0 else 1.
	var entry=disk_entry(center,field.r,a.lerp(b,start),a.lerp(b,end))
	if is_inf(entry): return near_hit
	return minf(near_hit,lerpf(start,end,entry))

func latch(at):
	fx("latch",at,Color("ffbe46"),64,.34)
	audio.cue("clang")

func tracks_target(kind,boost):
	return kind in ["seek","anchor"] or (boost and kind in ["bolt","laser"])

# Only player fire goes through this path. The cluster's straight impact and
# its homing fragments have different damage rules but share one EN payout.
func ranged_shot(kind,p,v,damage,boost=false):
	projectile(kind,p,v,damage if tracks_target(kind,boost) else damage*DIRECT_FIRE,boost)
	if kind=="cluster": shots.back().fragment=damage*.17

func projectile(kind,p,v,damage,boost=false):
	shots.append({"kind":kind,"p":p,"v":v,"damage":damage,"boost":boost,"age":0.0,"hostile":kind in ["orb","heavy","rocket","lance","crescent"],"form":kit.form,"trail":PackedVector2Array([p])})

func wreck(m,color,r,duration):
	if not m.get("erased",false): fx("burst",m.p,color,r,duration)

func fx(kind,p,color,r,duration):
	effects.append({"kind":kind,"p":p,"color":color,"r":r,"life":duration,"maxlife":duration})

# Screen impulse never changes the hitboxes or the simulated attack direction.
func camera_impulse(axis,strength):
	if cd("impulse")*kick_vector.length()>.16*strength: return
	kick_vector=axis.normalized()*strength
	timers.impulse=.16

func contact_spark(at,axis,c,r,style):
	# A single contact reads better than stacked flashes from the same pellet group.
	if style=="round":
		for other in effects:
			if other.kind=="contact" and other.style==style and other.life>.105 and other.p.distance_squared_to(at)<1600.:
				other.r=maxf(other.r,r)
				return
	fx("contact",at,c,r,.16 if style=="round" else .26)
	var e=effects.back()
	e.axis=axis.normalized() if not axis.is_zero_approx() else Vector2.RIGHT
	e.style=style

func deflect(axis,perfect=false):
	contact_spark(pos+axis*39.,axis,Color("ffda73") if perfect else Color("62edff"),78. if perfect else 55.,"guard")
	if perfect: camera_impulse(-axis,3.5)

func clear_hostile(radius=INF):
	shots=shots.filter(func(s):return not s.hostile or s.p.distance_to(pos)>radius)

func ray_flash(origin,end,color):
	fx("ray",origin,color,1,.19)
	effects.back().end=end

# Expiry and reapplication are independent. Consuming a mark never resets its cooldown.
func active_marks(target):
	var marks=target.get("marks",{})
	for f in marks.keys():
		if marks[f]<=t: marks.erase(f)
	return marks

const NO_MARK_BONUS=Vector3(1.,1.,0.)

func signature(f):
	if zero_active() and not f: return 7
	if roze and f in [0,2]: return 5 if f==0 else 6
	return f

func mark_hit(target,at,f):
	if f!=kit.form: return NO_MARK_BONUS
	if not target.has("marks"):
		target.marks={}
		target.mark_ready={}
	var marks=active_marks(target)
	var id=signature(f)
	var count=marks.size()-int(marks.has(id))
	if not marks.has(id) and t>=target.mark_ready.get(id,0.):
		for other in marks:
			marks[other]=minf(t+MARK_COOLDOWN,marks[other]+MARK_EXTENSION)
		marks[id]=t+MARK_TIME
		target.mark_ready[id]=t+MARK_COOLDOWN
		if count and not cd("resound"):
			fx("resonance",at,frame_tint(f),49,.26)
			effects.back().forms=marks.keys()
			timers.resound=.16
	return Vector3(1.+MARK_DAMAGE*count*boost(),1.,0.)

func hit_unit(m,amount,f=-1,limit=INF):
	if m.hp<=0 or m.ally>0 or amount<=0: return
	var bonus=mark_hit(m,m.p,kit.form if f<0 else f)
	if zero_active():
		if cd("power"): amount*=1.+(.55 if cd("amp") else .3)*boost()
		if cd("relay"): amount*=1.+.2*boost()
	m.hp-=minf(limit,amount*bonus.x*incoming_multiplier(m)+bonus.z)

func regenerate(dt):
	energy+=25.*dt*(1.+clean_gain())

func weapon_step(dt):
	for burn in burns.duplicate():
		var m=burn.target
		if m!=null and (m not in mobs or m.hp<=0 or m.ally>0):
			burns.erase(burn)
			continue
		burn.next-=dt
		if burn.next<=0:
			burn.next+=.4
			if m==null: strike(46.,0,false,null,false,"burn",2)
			else: m.hp-=46.*incoming_multiplier(m)
			fx("embers",boss if m==null else m.p,Color("ff7828"),53,.22)
			burn.left-=1
			if not burn.left: burns.erase(burn)
	if menu or guarding or cd("stun") or ignition or cd("dash"):
		if spraying or repeat_heavy: cancel_trigger()
	if not spraying or kit.form!=2 or melee or cd("attack") or energy<=0:
		if energy<=0: spraying=false
		regenerate(dt)
		return
	var fuel=minf(energy,600.*dt)
	energy-=fuel
	spray_age+=dt
	spray_lag=clampf((spray_lag+aim().angle_to(volley_axis))*exp(-dt*10.),-.14,.14)
	volley_axis=aim()
	timers.volley=.15
	timers.kick=.05
	spray_tick-=fuel/600.
	if spray_tick<=.00001:
		spray_tick+=.1
		audio.cue("shot")
		for m in mobs:
			if m.ally<=0 and m.hp>0 and in_flame(m.p,m.get("radius",22)):
				hit_unit(m,SPRAY_DAMAGE)
				fx("embers",m.p,Color("ff9432"),52,.17)
		if boss_targetable() and in_flame(boss,fighter_radius() if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] else 98):
			strike(SPRAY_DAMAGE,11,false,boss.y,false,"gun",2)
			fx("embers",boss,Color("ff9432"),85,.17)
	if energy<=0: spraying=false

func in_flame(at,radius):
	var d=at-pos
	var x=d.dot(volley_axis)
	return x>=-radius and x<=385.+radius and absf(d.cross(volley_axis)+spray_lag*x*x/385.)<=radius+18.+.24*maxf(x,0.)

func ignite_enemy(m):
	for burn in burns:
		if is_same(burn.target,m):
			burn.left=5
			return
	burns.append({"target":m,"left":5,"next":.4})

# One reward per trigger, shared by pellets, split missiles and piercing shots.
func credit(s):
	if s.has("reward") and s.reward.amount:
		energy+=s.reward.amount*HIT_REGEN
		s.reward.amount=0

func wind_laser(axis,power,charged):
	var end=pos+axis*1800.
	var held=float(charged) if typeof(charged)==TYPE_FLOAT else (LASER_MAX if charged else 0.)
	var extra=clampf((held-.55)/.55,0.,1.)
	charged=held>=.55
	var damage=(lerpf(590.,1050.,extra) if charged else 100.)*power*DIRECT_FIRE
	ray_flash(pos+axis*53,end,Color(Kit.TINT[1]))
	effects.back().r=lerpf(1.75,2.8,extra) if charged else .39
	effects.back().life=.23 if charged else .09
	effects.back().maxlife=effects.back().life
	audio.cue("gust" if charged else "shot")
	var w=lerpf(21.,34.,extra) if charged else 6
	var landed=false
	for m in mobs:
		if m.ally>0 or m.hp<=0: continue
		if Geometry2D.get_closest_point_to_segment(m.p,pos,end).distance_to(m.p)<=m.get("radius",22)+w:
			hit_unit(m,damage)
			landed=true
			contact_spark(m.p,axis,Color(Kit.TINT[1]),83 if charged else 27,"round")
	var contact=Geometry2D.get_closest_point_to_segment(boss,pos,end)
	var hit=contact.distance_to(boss)<=fighter_radius()+w if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] else absf(contact.x-boss.x)<95+w and absf(contact.y-boss.y)<HULL_HALF_HEIGHT+w
	if boss_targetable() and hit:
		landed=true
		var before=summary.gun
		strike(damage,64 if charged else 4,false,contact.y,false,"gun",1)
		if summary.gun>before:
			contact_spark(contact,axis,Color(Kit.TINT[1]),96 if charged else 36,"round")
			if charged:
				camera_impulse(axis,4.)
				audio.cue("impact")
	if landed: energy+=(50. if charged else 20.)*HIT_REGEN

func shoot(axis,power,heavy,charged):
	var f=kit.form
	timers.volley=.26
	timers.kick=.105
	timers.attack=.50 if heavy else .22
	volley_axis=axis
	var reward={"amount":20}
	var kind="shot"
	var speed=1240.
	var damage=87.
	var spread=0
	match f:
		1:
			if melee:
				if not heavy:
					var target=closest_enemy(pos,axis)
					if target==null: target=closest_enemy(pos)
					if target!=null and target!=pos: volley_axis=pos.direction_to(target)
				timers.attack=.53 if heavy else .345
				wind_laser(volley_axis,power,charged)
				return
			kind="cluster" if heavy else "seek"
			damage=410 if heavy else 108
			speed=670 if heavy else 1070
			timers.attack=.84 if heavy else .21
		2:
			kind="heatwave"
			damage=110
			swing_axis=axis
			swing_dir=-swing_dir
			spinning=false
			double_cut=false
			motion_length=.36
			timers.swing=.36
			timers.attack=.36
			swing_reach=127
		3:
			kind="laser" if charged else ("bolt" if heavy else "shot")
			damage=(625 if charged else (179 if heavy else 87))*Kit.GUN_DAMAGE[f]
			if charged: reward.amount=50
			if chain=="RL": damage*=2.1
			if (chain=="LLR" or cd("dash")) and not charged: spread=1
		4:
			kind="gauntlet"
			damage=112 if heavy else 235
			spread=2 if heavy else 0
			speed=891
			timers.attack=.89 if heavy else .45
	if anchors>0:
		projectile("anchor",pos,axis*1120,95,charm)
		anchors-=1
	var angles=[0.]
	if spread==1: angles=[-.19,.19,0.]
	if spread==2: angles=[-.51,-.17,.17,.51]
	for j in angles:
		ranged_shot(kind,pos+axis*22,axis.rotated(j)*speed,damage*power*(.6 if f==3 and j!=0 else 1.))
		shots.back().reward=reward
		if f==3: shots.back().strength=power
	audio.cue(["shot","gust","cleave","splash","punch"][f])

func attack(heavy,charged):
	if ignition>0 or cd("attack")>0 or cd("stun")>0 or guarding or menu!="" or screen!="fight": return
	if spraying or (zero_active() and fusion.busy()): return
	if cd("chain")==0: chain=""
	if not roze and not melee and kit.form==2 and heavy: return
	if roze and roze.dash_attack: return
	chain+=("R" if heavy else "L")
	timers.chain=0.93
	var axis=aim()
	var dash = cd("dash")>0
	var finish = chain.length()>=3 or chain=="RR"
	var close = close_combat()
	var instant=close and chain=="LLR"
	if instant: charged=true
	var counter=cd("riposte")>0
	var power=payload.attack_factor(self)
	if cd("slip")>0: power+=0.20
	if counter:
		power+=0.65 if cd("perfect_guard")>0 else 0.40
		timers.riposte=0
		timers.perfect_guard=0
		fx("counter",pos,GOLD_COUNTER,145,0.34)
	if power>1:
		timers.enhanced=0.38
		if not close: fx("surge",pos+axis*56,GOLD_COUNTER if counter else Color("49ffef"),120,0.26)
	combo_name=""
	if instant: combo_name="瞬发重斩"
	elif chain=="LRL" and close: combo_name="回旋斩"
	elif chain=="RR" and close: combo_name="连重斩"
	elif kit.form==3 and chain=="LLR" and not charged and not anchors: combo_name="扇形齐射"
	elif counter: combo_name="精准反击" if power>=1.65 else "格挡反击"
	timers.combo_label=0.65 if combo_name else 0
	if roze:
		if kit.form==2: power*=roze.boost()
		roze.assist(self,axis)
	if zero_active():
		fusion.attack(self,axis,heavy,charged,instant,1.+(power-1.)*boost())
		if finish: chain=""
		return
	var dmg = 0.0
	if close:
		var spin = chain=="LRL"
		var reach = 223 if heavy or dash or spin else 165
		dmg=238 if heavy else 132
		if charged: dmg=558; reach=276
		elif finish: dmg*=1.85 if spin else 1.58
		dmg*=power
		timers.attack=0.85 if charged else (0.59 if heavy or finish else (0.4 if chain.length()==2 else 0.35))
		if instant: timers.attack=0.58
		turns=1
		double_cut=flame_frame() and charged
		if kit.form==4: reach+=96
		if flame_frame() and heavy: dmg*=1.26
		if roze and kit.form==2:
			dmg*=1.5 if not finish else 2.1
			reach+=68
			spin=false
		if kit.form==3 and heavy:
			spin=true
			turns=2 if charged else 1
			reach=245 if charged else 178
			dmg=(355. if charged else 328.)*power
			timers.attack=.88 if charged else .49
		spinning=spin
		swing_dir=-1 if charged else -swing_dir
		motion_length=timers.attack
		timers.swing=motion_length
		swing_reach=reach
		swing_axis=axis
		var target=closest_enemy(pos,axis)
		if target!=null and not spin:
			var offset=target-pos
			var gap=offset.dot(axis)
			if absf(offset.cross(axis))<85 and gap<reach+(355 if charged else 148):
				lunge_dir=axis
				lunge=clampf(gap-133,0,315 if charged else 46)
		if roze and kit.form==2 and finish and not heavy and target!=null and pos.distance_to(target)<365:
			lunge_dir=pos.direction_to(target)
			lunge=pos.distance_to(target)+96.
			timers.inv=maxf(cd("inv"),.29)
			spinning=true
			spin=true
			swing_reach=255
			combo_name="穿身断空"
		queued_cut={"damage":dmg,"heavy":heavy,"charged":charged,"finish":finish,"spin":spin,
			"second":false,"axis":axis,"power":power,"surge":kit.form==3 and cd("surge")>0,"enhanced":power>1 or cd("blaze")>0 or cd("power")>0}
	else:
		if roze and kit.form==2: roze.zeke_shot(self,axis,power,heavy,charged)
		else: shoot(axis,power,heavy,charged)
	if finish: chain=""

func spin_tides(cut):
	var turn=randf()*TAU
	for i in 6:
		var axis=Vector2.from_angle(turn+(i+randf_range(-.43,.43))*TAU/6.)
		ranged_shot("tide",pos+axis*randf_range(119.,166.),axis*randf_range(615.,783.),TIDE_DAMAGE*cut.power)

func cut_contact():
	var a=queued_cut
	queued_cut={}
	var reach=swing_reach
	if kit.form==3 and a.get("surge",false) and not a.second:
		ranged_shot("breaker",pos,a.axis*1030.,213.*a.power)
	var dmg=a.damage*Kit.MELEE_DAMAGE[2 if flame_frame() else kit.form]
	if flame_frame():
		dmg*=1+minf(0.30,kit.grave.size()*0.025)
		if cd("broken")>0: dmg*=1.2
	if cd("blaze")>0: dmg*=1.48
	if cd("base")>0: dmg*=1.15
	audio.cue(["cut","gust","cleave","splash","punch"][kit.form])
	var contact=null
	var explosive=flame_frame() and a.charged
	if a.heavy or a.finish:
		for s in shots:
			if s.p.distance_to(pos)>reach or (not a.spin and pos.direction_to(s.p).dot(a.axis)<0.38): continue
			if s.kind=="orb" or (a.charged and s.kind=="heavy"): s.age=10
	for m in mobs:
		if m.hp>0 and m.ally<=0 and pos.distance_to(m.p)<reach+m.get("radius",24) and (a.spin or pos.direction_to(m.p).dot(a.axis)>.27):
			contact=m.p
			if explosive: ignite_enemy(m)
			hit_unit(m,dmg)
			if kit.form==4: payload.debris(self,m.p,m,false,a.charged)
			contact_spark(m.p,pos.direction_to(m.p),frame_tint(kit.form),72 if a.charged else 44,"blade")
	var radius=fighter_radius() if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] else 91
	if boss_targetable() and pos.distance_to(boss)<reach+radius and (a.spin or pos.direction_to(boss).dot(a.axis)>.27 or pos.distance_to(boss)<radius):
		var strong=a.finish or a.charged
		var poise=84 if strong else (58 if a.heavy else 24)
		var before=summary.melee
		strike(dmg,poise,pierce,pos.y,cd("flame")>0,"melee")
		if kit.form==4 and not rejects("melee"): payload.debris(self,boss,null,false,a.charged)
		contact=boss
		if explosive and not rejects("melee"): ignite_enemy(null)
		if summary.melee>before:
			hitstop=maxf(hitstop,.078 if strong else (.043 if a.heavy else .028))
			shake=maxf(shake,7 if strong else 3)
			timers.recoil=0.2 if strong else 0.09
			audio.cue("impact" if strong else "clang")
			if strong: audio.cue("thud")
			var axis=pos.direction_to(boss) if a.spin else a.axis
			camera_impulse(axis,6. if strong else (3.6 if a.heavy else 2.))
			contact_spark(boss-axis*minf(radius*.65,55.),axis,frame_tint(kit.form),121 if strong else (84 if a.heavy else 64),"blade")
		pierce=false
		if strong:
			gain_supply(8)
			if cd("link")>0: timers.link=minf(4.0,cd("link")+0.65)
			kit.swap_cd=maxf(0,kit.swap_cd-0.65)
			for j in 3: kit.slots[j]=maxf(0,kit.slots[j]-0.65)
			if cd("forge")>0 and kit.used.max():
				repair_frame()
				timers.forge=0
	if contact!=null:
		if not a.get("paid",false):
			energy+=(250. if a.charged else 120.)*HIT_REGEN
			a.paid=true
		if a.charged and not a.spin:
			fx("cleave",contact,frame_tint(kit.form),reach,.29)
			effects.back().angle=a.axis.angle()
		if explosive:
			fx("detonation",contact,Color("ff6927"),156,.37)
			for m in mobs:
				if m.ally<=0 and m.p.distance_to(contact)<156:
					hit_unit(m,225)
					ignite_enemy(m)
			if boss_targetable() and boss.distance_to(contact)<156 and not rejects("melee"):
				strike(225,50,false,null,false,"melee")
				ignite_enemy(null)
	if kit.form==3 and a.charged and a.heavy and turns==2:
		spin_tides(a)
	if turns==2 and not a.get("second",false):
		a.second=true
		queued_cut=a
	if kit.form==0:
		ranged_shot("scarlet",pos,a.axis*1240,(235 if a.charged else (155 if a.heavy or a.finish else 105))*a.power)
		if contact==null: shots.back().reward={"amount":50 if a.charged else 20}
	elif roze and kit.form==2:
		if a.charged:
			ranged_shot("scarlet",pos,a.axis*1080,560*a.power)
			shots.back().giant=true
			if contact==null: shots.back().reward={"amount":50}
	elif flame_frame() and (a.enhanced or a.charged or a.finish or cd("blaze")>0):
		ranged_shot("flare",pos,a.axis*975,(575 if a.charged else 405)*a.power)
		if contact==null: shots.back().reward={"amount":50 if a.charged else 20}
	elif cd("flame")>0: ranged_shot("fire",pos,a.axis*970,157,true)
	if anchors>0:
		projectile("anchor",pos,a.axis*940,95,charm)
		anchors-=1

func laser_charging():
	return cd("windup")>0 or cd("vertical")>0

func charging():
	return laser_charging() or cd("pulse")>0 or cd("rush_warn")>0

func resistance_factor(_source):
	return 1.

# Merge a multi-hit burst within its own lane. Gun and blade readouts
# stay on opposite shoulders, including when the target is near a wall.
func damage_number(value,c,ranged):
	var side=1. if ranged else -1.
	var at=Vector2(clampf(boss.x,146.,1294.)+side*63.,maxf(157.,boss.y-69.))
	for e in effects:
		if e.kind!="number" or e.ranged!=ranged or e.p.distance_squared_to(at)>180.*180.: continue
		if t-e.first<(.42 if ranged else .19):
			e.total+=value
			e.r=roundi(e.total)
			e.life=e.maxlife
			e.p=at
			if e.r>=440: e.color=Color("ffda8e")
			return
		e.life=minf(e.life,.075)
	fx("number",at,c,roundi(value),.43 if ranged else .54)
	var entry=effects.back()
	entry.ranged=ranged
	entry.total=value
	entry.first=t

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	if boss_hp<=0: return
	if arena==Arena.SWARM:
		if source=="switch" or ignore:
			for m in mobs:
				if m.ally<=0 and m.p.distance_to(pos)<250: hit_unit(m,dmg*.45,shooter)
		return
	var f=kit.form if shooter<0 else shooter
	var core=arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] or hit_y==null or absf(boss.y-hit_y)<=CORE_HALF_HEIGHT
	var blade=source=="melee"
	var scale=1.0
	if source in ["gun","melee"]:
		if cd("ember")>0: dmg+=27*boost()
		if cd("grip")>0:
			timers.grip=0
			poise+=140*boost()
			timers.snare=1.0
	if cd("power")>0: scale*=1.+(.55 if cd("amp")>0 else .3)*boost()
	if cd("relay")>0:
		scale*=1.+.2*boost()
		poise*=1.+.4*boost()
	if cd("broken")>0:
		scale*=2.0 if blade else 1.3
	else:
		scale*=mode_multiplier(f,source)
		if core and source in ["gun","melee"]: scale*=1.16
		if arena in [Arena.LEGACY,Arena.HAMP] and mode==1 and plating>0:
			if blade or source!="gun":
				plating=maxf(0,plating-dmg*(2.0 if f==2 and blade else 1.0))
				if plating==0:
					fx("nova",boss,Color("7deaff"),210,0.53)
					poise+=260
					if arena==Arena.LEGACY: say("塔盾破碎")
			elif not ignore:
				scale*=0.4
		if not ignore:
			if charging(): scale*=1.2 if core else 0.6
			elif cd("armor")>0: scale*=0.68 if core else 0.34
			elif not core: scale*=0.42 if blade else 0.45
			if not core:
				poise*=0.4
				timers.glance=0.32
	var bonus=NO_MARK_BONUS if source=="burn" or dmg<=0 else mark_hit(boss_mark,boss,f)
	if source=="burn": source="melee"
	poise*=bonus.y
	var fire_bonus=55. if blade else 55.*DIRECT_FIRE
	var amount=(dmg*scale+(fire_bonus if fire_hit else 0))*bonus.x*incoming_multiplier()+bonus.z
	var dealt=minf(vulnerable_hp(),amount*resistance_factor(source))
	if source=="cross":
		dealt=minf(dealt,ZeroRig.CROSS_LIMIT)
		source="spell"
	boss_hp-=dealt
	if not cd("damage_window"): burst_damage=0
	burst_damage+=dealt
	timers.damage_window=1.8
	if dealt>=440: timers.big_hit=0.24
	summary[source]+=dealt
	if source=="gun" and dealt>0:
		damage_number(dealt,Color("b4ffec") if core else Color("b2bac8"),true)
	elif dealt>60:
		damage_number(dealt,Color("ffda8e") if dealt>=440 else Color.WHITE,false)
	if core or ignore or cd("broken")>0: timers.flash=0.07
	apply_stagger(poise)

func break_duration():
	return 3.25 if arena in [Arena.ZEKE,Arena.HAMP,Arena.AZALEA,Arena.ACE] else BREAK_DURATION

func apply_stagger(amount):
	if not boss_targetable(): return
	if cd("broken")>0: return
	stagger+=amount*(1.6 if cd("fragile")>0 else 1.0)
	if stagger<BREAK_LIMIT: return
	disrupt()
	timers.broken=break_duration()
	summary.breaks+=1
	plating=0
	timers.rush=0
	timers.beam=0
	gain_supply(36)
	fx("fracture",boss,Color("ffbd52"),158.,.47)
	camera_impulse(pos.direction_to(boss),7.)
	timers.counter=0
	timers.armor=0
	close_time=0
	stagger=0
	next_attack=1.0
	shake=9
	if arena==Arena.LEGACY: say("核心暴露  /  近战 ×2   远程 ×1.3",3)
	audio.cue("boom")

func disrupt():
	if not charging(): return
	if arena==Arena.LEGACY: say("蓄力中断")
	next_attack=1.6
	close_time=0
	timers.windup=0
	timers.vertical=0
	timers.rush_warn=0
	timers.pulse=0
	warning=""

# Hold time carries through quick taps. A deliberate release restores the opening window.
const GUARD_TIMES=[.5,1.,1.5,2.,3.,4.]
const GUARD_NORMAL=[1.,.75,.50,.35,.20,.10]
const GUARD_WATER=[1.,.95,.85,.75,.60,.50]

func guard_factor():
	var curve=GUARD_WATER if kit.form==3 else GUARD_NORMAL
	if guard_time<=.500001: return 1.
	for i in range(1,GUARD_TIMES.size()):
		if guard_time<=GUARD_TIMES[i]:
			return lerpf(curve[i-1],curve[i],inverse_lerp(GUARD_TIMES[i-1],GUARD_TIMES[i],guard_time))
	return curve.back()

func guard_pressed():
	return bindings.held(KEY_E)

func guard_tick(dt):
	var held=guard_pressed()
	guarding=held and not cd("stun") and not cd("dash") and menu==""
	if not held:
		guard_release+=dt
		if guard_release>=.299999: guard_time=0.
		timers.parry=0
	elif guarding:
		guard_release=0.
		guard_time=minf(4.,guard_time+dt)
		if not queued_cut.is_empty():
			queued_cut.clear()
			pending_attack.clear()
			chain=""
			timers.swing=0
			lunge=0

func enemy_damage(base,emitter=null):
	# Boss escorts keep their own damage even when firing alongside the boss.
	if emitter==null and arena in [Arena.ZEKE,Arena.HAMP,Arena.AZALEA,Arena.ACE]:
		var normal=roundf(base*BOSS_DAMAGE)+150.
		return roundf(normal*.7) if easy_boss() else normal
	if emitter!=null and easy_boss() and (emitter.get("wing",false) or emitter.get("role")=="pod"):
		return roundf((base+100.)*.7)
	return base+100.

func hurt(dmg,blockable=true,push=220,emitter=null,bearing=Vector2.ZERO):
	if hp<=0 or cd("hurt")>0: return
	dmg=enemy_damage(dmg,emitter)
	if zero_active() or (roze and kit.form==2):
		dmg=maxf(0.,dmg+50.)
	if cd("eagle")>0:
		if cd("reflect")>0 and cd("bounce")==0:
			strike(dmg*2.0*boost(),52,true)
			timers.bounce=0.15
		return
	if cd("inv")>0:
		if cd("dash")>0 and cd("evaded")==0:
			energy+=25*boost()
			timers.evaded=0.4
			timers.slip=PERFECT_SLIP
			fx("surge",pos,Color("5cffe4"),153,0.36)
			gain_supply(5)
		return
	if bearing.is_zero_approx():
		bearing=(emitter.get("p",boss) if emitter is Dictionary else boss)-pos
	bearing=bearing.normalized() if not bearing.is_zero_approx() else Vector2.RIGHT
	if cd("shell")>0:
		deflect(bearing)
		if zero_active() and not cd("shell_echo"): timers.shell_echo=cd("shell")
		else: timers.shell=0
		timers.inv=0.37
		fx("nova",pos,Color("6fcfff"),116,0.31)
		return
	if guarding and blockable:
		deflect(bearing,cd("parry")>0)
		if cd("parry")>0:
			timers.block_glow=0.32
			gain_supply(17)
			timers.riposte=COUNTER_TIME
			timers.perfect_guard=COUNTER_TIME
			timers.attack=minf(cd("attack"),0.08)
			if cd("link")>0: timers.link=minf(4.0,cd("link")+1.0)
			var counter_at=closest_enemy(pos) if core_seals or (arena==Arena.ACE and not boss_targetable()) else boss
			if counter_at!=null:
				ranged_shot("return",pos,pos.direction_to(counter_at)*1400,840 if kit.form==3 else 510)
			timers.inv=0.28
			hitstop=0.05
			audio.cue("parry")
			var restored=minf(MAX_EN-energy,dmg*.25*boost())
			energy+=restored
			say("精准弹反  +%d EN"%restored if restored>=1. else "精准弹反",.8)
			block_damage(dmg,bearing)
			return
		timers.block_glow=0.24
		timers.riposte=COUNTER_TIME
		timers.attack=minf(cd("attack"),0.12)
		timers.inv=0.24
		audio.cue("lock")
		block_damage(dmg,bearing)
		return
	if shield:
		deflect(bearing)
		if shield==2:
			strike(510,160,true)
			for m in mobs: hit_unit(m,325)
			fx("burst",pos,Color.GOLD,1400,0.5)
		if zero_active() and not cd("drone_echo"): timers.drone_echo=INF
		else:
			shield=0
			timers.drone_echo=0.
		timers.inv=0.6
		return
	lose_health(dmg,false)
	if last_loss>0:
		wound_axis=bearing
		camera_impulse(-bearing,clampf(2.+last_loss*.012,3.,8.))
	elif not cd("impact_red"): deflect(bearing)
	if not blockable and not cd("barrier_flash") and not (roze and last_loss==0):
		cancel_trigger()
		pos=(pos+boss.direction_to(pos)*push).clamp(Vector2(43,125),Vector2(1389,709)) if arena!=Arena.LEGACY else Vector2(maxf(43,pos.x-push),pos.y)
		timers.stun=0.65
		queued_cut.clear()
		timers.swing=0
		lunge=0
		timers.dash=0
		chain=""
		hold_time=-1
		pending_attack.clear()

func block_damage(dmg,bearing):
	var damage=roundf(dmg*(1.-guard_factor()))
	if damage>0:
		lose_health(damage,true)
		if last_loss>0: wound_axis=bearing

func damage_feedback(amount):
	if amount<=0: return
	if zero_active(): fusion.cooldown+=5.
	wound=amount
	timers.impact_red=.52
	if clean_bonus: timers.clean_lost=1.
	clean_time=0.
	clean_bonus=false

func water_guard(absorbed):
	if absorbed<=0: return
	energy=maxf(WATER_RESERVE,energy-absorbed*WATER_RATE)
	timers.water_guard=WATER_COOLDOWN
	fx("nova",pos,Color("58dcff"),93,.25)

func lose_health(dmg,blocked):
	last_loss=0.
	if roze:
		dmg=roze.absorb(self,dmg)
		if dmg<=0: return
	# Determine lethality after Shizuku's passive, before charging either energy cost.
	var absorbed=0.
	if kit.form==3 and melee and not cd("water_guard"):
		absorbed=minf(dmg,maxf(0.,energy-WATER_RESERVE)/WATER_RATE)
	if support and not support.called and dmg-absorbed>=hp and hp>0:
		water_guard(absorbed)
		wound_guarded=blocked
		wound_axis=pos.direction_to(boss)
		damage_feedback(hp)
		request_support(false,true)
		return
	if not roze and dmg-absorbed>=hp and hp>0 and energy>=BARRIER_COST and not cd("barrier_cd"):
		energy-=BARRIER_COST
		timers.barrier_cd=BARRIER_COOLDOWN
		timers.barrier_flash=.8
		timers.inv=maxf(cd("inv"),.8)
		timers.loss=0.
		last_loss=0.
		fx("nova",pos,Color("70ffe3"),98,.32)
		audio.cue("parry")
		say("能量护盾抵挡致命伤  −%d EN"%BARRIER_COST,1.35)
		return
	if kit.form==3 and dmg>0: timers.surge=2.
	if kit.form!=3:
		energy-=dmg
	elif absorbed>0:
		water_guard(absorbed)
		dmg-=absorbed
	last_loss=minf(hp,dmg)
	if last_loss>0:
		wound_guarded=blocked
		wound_axis=pos.direction_to(boss)
	damage_feedback(last_loss)
	hp=maxf(0,hp-dmg)
	timers.loss=.56
	if not blocked:
		hit_effects()
	if hp<=0 and not support and not fusion and kit.form and not revived:
		emergency_eject()

func hit_effects():
	timers.hurt=0.65
	if last_loss<=0:
		audio.cue("lock")
		return
	audio.cue("hit")
	var force=clampf(last_loss/500.,.25,1.)
	shake=maxf(shake,3.+4.*force)
	if last_loss>=200.:
		hitstop=maxf(hitstop,.016+.021*force)
		audio.cue("thud")
	fx("burst",pos,Color("ff6051"),43.+32.*force,.24)

func emergency_eject():
	if kit.form==3: payload.leave_water(self)
	kit.equip(0)
	reset_weapon()
	ignition=0
	queued_cut.clear()
	lunge=0
	timers.swap_fx=0.48
	timers.swing=0.0
	timers.relay=0
	revived=true
	hp=MAX_HP
	close_select()
	clear_hostile()
	timers.inv=2.5
	say("紧急脱离  /  零衣满血回场",2.5)
	audio.cue("switch")

func _process(delta):
	var dt=minf(delta,0.05)
	real_t+=dt
	queue_redraw()
	if screen=="ready" and preview:
		advance_ignition(dt)
		if ignition==0: preview=false
		return
	if screen=="win" and finale>0:
		payload.fade_after_battle(dt)
		finale=maxf(0,finale-dt)
		return
	if screen!="fight": return
	if cutin_left>0:
		cutin_left=maxf(0,cutin_left-delta)
		return
	if hitstop>0:
		hitstop-=dt
		return
	if menu in ["zero_search","zero_slot","gate_card","gate_frame"]: return
	if menu!="": dt*=0.075
	if ignition>0: dt*=0.39
	simulate(dt)

func simulate(dt):
	t+=dt
	if clean_flight():
		clean_time=minf(CLEAN_TIME*6.,clean_time+dt)
		clean_bonus=clean_stacks()>0
	shake=maxf(0,shake-32*dt)
	if menu!="search":
		var before_draw=kit.deck.size()
		kit.tick(dt,cd("field")>0)
		if kit.deck.size()<before_draw: audio.cue("draw")
	facilities(dt)
	if ignition>0: advance_ignition(dt/0.39)
	if kit.stock.slice(1).max()==0 or (kit.deck.is_empty() and kit.grave.size()>=3):
		gain_supply(dt*1.7)
	if cd("big_hit")<.14 or old_health<boss_hp:
		old_health=move_toward(old_health,boss_hp,dt*maxf(540,(old_health-boss_hp)*3.8))
	var rushing=cd("rush_warn")>0
	var firing = cd("windup")>0
	var pulsing = cd("pulse")>0
	var returning_fire = cd("counter")>0
	for k in timers: timers[k]=maxf(0,timers[k]-dt)
	for e in effects:
		e.life-=dt
	effects=effects.filter(func(e):return e.life>0)
	guard_tick(dt)
	move_dir=direction() if menu=="" else Vector2.ZERO
	payload.tick(self,dt)
	if support:
		support.tick(dt)
		if roze or support.flight_order(): support.advance(self,dt)
	var speed=480 if kit.form==1 or cd("free_dash") else 392
	if cd("stun"): speed*=0.24
	if lunge>0:
		var shift=minf(lunge,dt*LUNGE_SPEED)
		pos+=lunge_dir*shift
		lunge-=shift
	elif cd("winch")>.09: timers.winch=.09
	focus=arena!=Arena.LEGACY and bindings.held(KEY_CTRL)
	if focus: speed*=.41
	elif guarding or hold_time>0: speed*=0.52
	if cd("dash")>0: pos+=dash_dir*1190*dt
	else: pos+=move_dir*speed*dt
	pos=pos.clamp(Vector2(43,125),Vector2(1015 if arena==Arena.LEGACY else FIELD_RIGHT,709))
	if not queued_cut.is_empty():
		if turns==2 and queued_cut.second and not queued_cut.get("middle",false) and cd("swing")<=motion_length*.51:
			queued_cut.middle=true
			spin_tides(queued_cut)
		var threshold=.54 if turns==1 else (.27 if queued_cut.get("second",false) else .76)
		if cd("swing")<=motion_length*threshold: cut_contact()
	weapon_step(dt)
	if hold_time>=0: hold_time+=dt
	if cd("input_window")==0: pending_attack.clear()
	if menu=="" and not pending_attack.is_empty() and cd("attack")==0 and not guarding:
		var request=pending_attack
		pending_attack={}
		attack(request.heavy,request.charged)
		if request.follow_up and can_finish(): queue_attack(true,false)
	elif menu=="" and repeat_heavy: attack(true,false)
	elif menu=="" and not spraying and bindings.held(-1) and hold_time<0: attack(false,false)
	if fusion: fusion.tick(self,dt)
	encounter(dt*(ZeroRig.TIME_SCALE if fusion and fusion.ultimate>0 else 1.),rushing,firing,pulsing,returning_fire)
	for i in range(jam_fields.size()-1,-1,-1):
		jam_fields[i].life-=dt
		if jam_fields[i].life<=0: jam_fields.remove_at(i)

func encounter(dt,rushing,firing,pulsing,returning_fire):
	update_mode(dt,rushing)
	if cd("commandeer") and cd("remote")==0:
		projectile("seek",pos+Vector2(-40,-42),(boss-pos).normalized()*1300,85)
		timers.remote=0.42
	if returning_fire and cd("counter")==0 and cd("broken")==0:
		projectile("heavy",boss,(pos-boss).normalized()*385,MID if arena==Arena.HAMP else 150)
	if firing and cd("windup")==0 and cd("broken")==0:
		timers.beam=0.59
		timers.hamp_hit=0
		audio.cue("boom")
		shake=6
	if cd("beam")>0:
		for lane in beam_lanes:
			if absf(pos.y-lane)<52 and not cd("hamp_hit"):
				if arena==Arena.HAMP:
					if not cd("inv") and not cd("eagle"): timers.hamp_hit=.62
					hurt(HIGH,true)
				else: hurt(295,false)
				break
	if pulsing and cd("pulse")==0 and cd("broken")==0:
		fx("burst",boss,Color("ff553a"),PULSE_RADIUS,0.30)
		audio.cue("boom")
		shake=8
		if pos.distance_to(boss)<=PULSE_RADIUS: hurt(MID,arena==Arena.HAMP)
	if cd("broken")==0:
		if pos.distance_to(boss)<PULSE_RADIUS:
			close_time+=dt
		else:
			close_time=0
		if close_time>=4.4 and not charging() and cd("beam")==0 and not cd("rush") and not cd("counter"):
			close_time=0
			timers.pulse=PULSE_WINDUP
			timers.armor=0
			audio.cue("alert")
		if cd("pulse")==0 and cd("rush")==0:
			next_attack-=dt*boss_tempo()
			if next_attack<=0: pattern()
	update_mobs(dt)
	update_shots(dt)
	finish_battle()

func finish_battle():
	if boss_hp<=0 or hp<=0:
		close_select()
		screen="win" if boss_hp<=0 and not (roze and hp<=0) else "lose"
		if screen=="win":
			finale=1.24
			shots.clear()
			mobs.clear()
			effects.clear()
			timers.clear()
		audio.cue("boom" if screen=="win" else "defeat")

func pick_mode():
	if mode_bag.is_empty():
		mode_bag=[0,1,2,3]
		mode_bag.shuffle()
		if mode_bag.back()==mode: mode_bag.reverse()
	return mode_bag.pop_back()

# The notice and hit resolution must use the same resistance table.
func mode_multiplier(f,source):
	if arena!=Arena.ZEKE: return MATCHUP[mode][f]
	if source=="melee": return 1.55 if mode==0 else .93
	if source=="gun" and mode==0: return .86
	return 1.

func resists_weapon():
	return arena in [Arena.HAMP,Arena.ZEKE] and not cd("broken") and mode_multiplier(kit.form,"melee" if close_combat() else "gun")<1.

func mode_changed():
	timers.resist_notice=0.
	if not resists_weapon(): return
	resisted_form=kit.form
	timers.resist_notice=2.

func shift_mode(first=false):
	prior_mode=mode
	mode=next_mode
	next_mode=pick_mode()
	mode_time=randf_range(13.5,17.5)
	turn=0
	plating=1300 if mode==1 else 0
	if not first:
		if mode!=prior_mode: mode_changed()
		timers.transforming=0.82
		timers.rush_warn=0
		timers.rush=0
		timers.armor=0
		next_attack=1.4
		fx("nova",boss,Color(MODE_COLOR[mode]),265,0.68)
		audio.cue("shift")

func update_mode(dt,rushing):
	phase=3 if boss_hp<BOSS_HP*0.30 else (2 if boss_hp<BOSS_HP*0.68 else 1)
	if cd("broken")>0: return
	if mode_time>3 and mode_time-dt<=3: audio.cue("alert")
	mode_time=maxf(0,mode_time-dt)
	if rushing and cd("rush_warn")==0:
		timers.rush=0.72
		audio.cue("cleave")
	if cd("rush")>0:
		var u=1-cd("rush")/0.72
		boss=Vector2(1120-883*sin(PI*u),rush_y)
		if absf(pos.y-rush_y)<64 and absf(boss.x-pos.x)<164 and not cd("rush_hit"):
			if arena==Arena.HAMP:
				if not cd("inv") and not cd("eagle"): timers.rush_hit=.78
				hurt(HIGH,true,62)
			else: hurt(166,false,62)
		return
	if mode_time<=0 and not charging() and not cd("beam") and not cd("counter") and not cd("rush_warn"): shift_mode()
	if cd("snare")>0: return
	var y=408+sin(t*[1.07,0.45,0.62,0.74][mode])*[148,75,114,131][mode]
	if cd("rush_warn")>0: y=rush_y
	heavy_drift(dt,y)

func heavy_drift(dt,y):
	boss=boss.move_toward(Vector2(1112+42*sin(t*0.72),y),dt*350)

func fan(count,speed,spacing):
	var dir=(pos-boss).normalized()
	for j in range(-count,count+1):
		projectile("orb",boss,dir.rotated(j*spacing)*speed,58)

func summon():
	for j in 3:
		if mobs.size()>=4: break
		mobs.append({"p":boss+Vector2(0,j*55-65),"hp":165.0,"stun":0.0,"ally":0.0,"fire":1.1+j*0.5,"lane":194+j*177,"slot":j,"medic":mode==3})

func pattern():
	var step=turn%6
	turn+=1
	next_attack=2.38-phase*0.17
	timers.salvo=0.4
	if step==4 and cd("silenced")==0:
		aim_y=pos.y
		beam_lanes=[aim_y]
		if phase>=2: beam_lanes.append(aim_y+(-223 if aim_y>410 else 223))
		if phase==3:
			for lane in [aim_y-223,aim_y+223]:
				if lane>85 and lane<750 and not beam_lanes.has(lane): beam_lanes.append(lane)
		timers.windup=1.78-0.13*phase
		warning="主炮锁定  /  纵向闪避"
		next_attack=3.2
		audio.cue("alert")
		return
	match mode:
		0:
			if step in [1,5]:
				timers.rush_warn=1.28
				rush_y=pos.y
				audio.cue("alert")
			else: fan(3+phase,342,0.177)
		1:
			if step%2==0: fan(3+phase,276,0.193)
			else:
				timers.counter=0.86
				timers.armor=1.48
				projectile("lance",boss,(pos-boss).normalized()*410,98)
		2:
			if step in [0,3,5]:
				for j in range(-1,2): projectile("rocket",boss+Vector2(-85,j*48),Vector2(-294,j*213),92)
			else:
				timers.counter=0.8
				fan(phase+1,298,0.245)
		3:
			if step in [0,3]: summon()
			else: fan(phase+1,250,0.256)
	if phase==3:
		if mode!=2: projectile("rocket",boss,Vector2(-328,130),80)
		else: projectile("lance",boss,(pos-boss).normalized()*377,82)

func update_mobs(dt):
	for m in mobs:
		m.stun=maxf(0,m.stun-dt)
		if m.stun>0: continue
		m.fire-=dt
		if m.ally>0:
			m.ally-=dt
			if m.fire<=0:
				if m.get("medic",false): hp=minf(MAX_HP,hp+20)
				projectile("seek",m.p,(boss-m.p).normalized()*890,72)
				shots.back().form=1
				m.fire=0.44
			if m.ally<=0: m.hp=0
		else:
			var target=Vector2(682+70*sin(t+m.slot),m.lane+50*sin(t*1.6+m.slot))
			m.p=m.p.move_toward(target,195*dt)
			if m.fire<=0:
				if m.get("medic",false) and mode==3 and not cd("broken"):
					boss_hp=minf(BOSS_HP,boss_hp+25.5)
					old_health=maxf(old_health,boss_hp)
					fx("repair_ray",m.p,Color("39ffcc"),1,0.42)
				projectile("orb",m.p,(pos-m.p).normalized()*272,53)
				shots.back().emitter=m
				m.fire=1.85
			if m.p.distance_to(pos)<32: hurt(64,true,220,m)
		if m.hp<=0: wreck(m,Color("ffaf55"),55,0.26)
	mobs=mobs.filter(func(m):return m.hp>0)

func fire_blast(center,s):
	for m in mobs:
		if m.ally<=0 and m.hp>0 and m.p.distance_to(center)<=FLARE_RADIUS:
			hit_unit(m,s.damage,s.form)
	if boss_targetable() and boss.distance_to(center)<=FLARE_RADIUS:
		strike(s.damage,76,false,center.y,true,"gun",s.form)
	fx("detonation",center,Color("58ffbf" if s.kind=="cluster" else "ff7524"),FLARE_RADIUS,.37)
	audio.cue("impact")
	shake=maxf(shake,5)

# Each submunition leaves the burst before acquiring its own nearest target.
const WIND_FAN_TIME=.12
func wind_target(at):
	var target=boss if boss_targetable() and boss_hp>0 else null
	var best=at.distance_squared_to(boss) if target!=null else INF
	for m in mobs:
		if m.hp<=0 or m.ally>0: continue
		var distance=at.distance_squared_to(m.p)
		if distance<best:
			target=m.p
			best=distance
	return target

func release_wind(s):
	for i in 5:
		var axis=s.v.normalized().rotated(i*TAU/5.)
		projectile("seek",s.p,axis*610.,s.get("fragment",s.damage*.17))
		var child=shots.back()
		child.form=s.form
		child.reward=s.reward
		child.split=true
		child.fan=true
	fx("burst",s.p,Color("5bffcb"),74,.21)

func update_shots(world_dt):
	for s in shots.duplicate():
		var dt=world_dt/ZeroRig.TIME_SCALE if not s.hostile and fusion and fusion.ultimate>0 else world_dt
		if s.age>6: continue
		s.age+=dt
		var kind=s.kind
		if kind=="rocket" and s.age<1.45:
			s.v=s.v.lerp((pos-s.p).normalized()*460,dt*2.7)
		elif s.get("fan",false):
			if s.age>WIND_FAN_TIME:
				var target=wind_target(s.p)
				if target!=null:
					var homing_dt=minf(dt,s.age-WIND_FAN_TIME)
					s.v=s.v.lerp(s.p.direction_to(target)*1220,1.-exp(-18.*homing_dt))
		elif tracks_target(kind,s.boost):
			var target=closest_enemy(s.p,Vector2.ZERO if s.get("split",false) else s.v)
			if target!=null: s.v=s.v.lerp(s.p.direction_to(target)*1220,minf(1,dt*14))
		var start=s.p
		var travel=s.v*dt
		if kind in ["flare","tide"]:
			var limit=FLARE_RANGE if kind=="flare" else TIDE_RANGE
			var left=limit-s.get("distance",0.)
			travel=travel.limit_length(left)
			s.distance=limit-left+travel.length()
		s.p+=travel
		if kind=="chip" and s.age*s.v.length()>s.limit:
			s.age=10
			continue
		if not s.hostile and s.trail[-1].distance_squared_to(s.p)>100:
			s.trail.append(s.p)
			if s.kind!="laser" and s.trail.size()>9: s.trail.remove_at(0)
		if s.hostile:
			var radius=s.get("radius",34 if kind=="crescent" else 21 if kind=="heavy" else (16 if kind in ["rocket","lance"] else 12))
			var gap=Geometry2D.get_closest_point_to_segment(pos,start,s.p).distance_to(pos)
			if kind=="orb" and not jam_fields.is_empty():
				var stop=INF
				for field in jam_fields:
					var entry=screen_entry(field,start,s.p)
					if entry<=1. and entry*dt<=field.life: stop=minf(stop,entry)
				if stop<=1. and (gap>=radius or stop<=disk_entry(pos,radius,start,s.p)):
					s.age=10
					fx("cancel",start.lerp(s.p,stop),Color("79ebff"),17,.16)
					continue
			if gap<radius:
				s.age=10
				hurt(s.damage,kind!="lance",65,s.get("emitter"),-s.v)
			elif arena!=Arena.LEGACY and not s.get("grazed",false) and gap<radius+17 and (s.p-pos).dot(s.v)>0:
				s.grazed=true
				if not guarding and not cd("hurt") and not cd("inv") and not cd("eagle"):
					graze+=1

					gain_supply(1)
					timers.graze=.45
					fx("graze",s.p,Color("a5fffd"),21,.18)
			continue
		if kind=="flare":
			# Resolve only the first intersection along the bounded segment.
			var first=INF
			for m in mobs:
				if m.ally>0 or m.hp<=0: continue
				var point=Geometry2D.get_closest_point_to_segment(m.p,start,s.p)
				if point.distance_to(m.p)<36+m.get("radius",22): first=minf(first,start.distance_to(point))
			if boss_targetable():
				var point=Geometry2D.get_closest_point_to_segment(boss,start,s.p)
				if point.distance_to(boss)<fighter_radius()+32: first=minf(first,start.distance_to(point))
			if first<INF:
				credit(s)
				fire_blast(start+s.v.normalized()*first,s)
				s.age=10
			elif s.distance>=FLARE_RANGE-.01:
				fx("embers",s.p,Color("ff9448"),49,.19)
				s.age=10
			continue
		if kind=="wave":
			for enemy in shots.duplicate():
				if enemy.kind in ["rocket","orb"] and s.p.distance_to(enemy.p)<184 and enemy.age<6:
					enemy.age=10
					if enemy.kind=="orb" and arena!=Arena.LEGACY and not cd("redirect"):
						timers.redirect=.08
						projectile("seek",enemy.p,s.v.normalized()*930,105)
		var r=181 if kind=="wave" else (28 if kind=="gauntlet" else (36 if kind in ["fire","scarlet","heatwave"] else 10))
		if s.get("giant",false) or kind=="breaker": r=75
		if kind=="chip": r=5
		if kind=="ripple": r=26
		if kind=="tide":
			r=19
		if kind=="cluster":
			var point=null
			if boss_targetable() and Geometry2D.get_closest_point_to_segment(boss,start,s.p).distance_to(boss)<(fighter_radius()+14 if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE] else 109): point=boss
			for m in mobs:
				if m.ally<=0 and m.hp>0 and Geometry2D.get_closest_point_to_segment(m.p,start,s.p).distance_to(m.p)<40: point=m.p
			if point!=null:
				credit(s)
				fire_blast(point,s)
				s.age=10
			elif s.age>=.72:
				release_wind(s)
				s.age=10
			continue
		for m in mobs:
			if s.has("skip") and is_same(s.skip,m): continue
			if s.get("shard",false) and is_same(s.origin_unit,m): continue
			if m.ally>0 or m.hp<=0 or m.p.distance_to(Geometry2D.get_closest_point_to_segment(m.p,start,s.p))>r+m.get("radius",22): continue
			if kind=="anchor": latch(m.p)
			if (m.get("wing",false) or m.get("module",false)) and kind in ["shark","anchor"]:
				m.stun=maxf(.8,m.stun)
				hit_unit(m,s.damage,s.form)
			elif kind=="shark" or (kind=="anchor" and (s.boost or s.form==4)):
				m.ally=6
				m.stun=0
			elif kind=="anchor": m.stun=3
			else:
				if m not in s.get("hits",[]):
					credit(s)
					hit_unit(m,s.damage,s.form)
					payload.collide(self,s,m.p,m)
					if s.get("giant",false): support.split_wave(self,s,m.p,m)
					contact_spark(m.p,s.v,Color("78eaff") if kind=="tide" else frame_tint(s.form),39,"round")
					if not s.has("hits"): s.hits=[]
					s.hits.append(m)
			if kind not in ["wave","laser","fire"]:
				s.age=10
				break
		if s.age>6 or not boss_targetable() or s.get("skip",1)==null or (s.get("shard",false) and s.origin_unit==null): continue
		var contact=Geometry2D.get_closest_point_to_segment(boss,start,s.p)
		var hit=absf(contact.x-boss.x)<95+r and absf(contact.y-boss.y)<HULL_HALF_HEIGHT+r
		if arena in [Arena.ZEKE,Arena.AZALEA,Arena.ACE]: hit=contact.distance_to(boss)<=fighter_radius()+r
		if hit:
			# Include reflected fire, card projectiles and missiles in ranged immunity.
			if rejects("gun"):
				strike(0.,0.,false,null,false,"gun",s.form)
				s.age=10.
				continue
			var poise={"scarlet":12,"tide":9,"anchor":90 if s.form==4 else 56,"shark":490,"return":340 if s.form==3 else 250,"wave":155,"bolt":16,"laser":64,"fire":22}.get(kind,3)
			if kind=="shark" and s.boost: timers.fragile=6.0
			var hit_y=null if kind in ["wave","return"] else contact.y
			if kind=="anchor":
				latch(boss)
				timers.snare=1.35
				timers.tether=2.4
				if s.boost: timers.commandeer=4
			credit(s)
			var source="gun" if s.has("reward") or kind in ["shot","seek","bolt","laser","scarlet","tide","breaker","ripple","chip","umbra","heatwave","gauntlet","fire","flare"] else "spell"
			if s.get("giant",false): support.split_wave(self,s,contact)
			var before=summary[source]
			strike(s.damage,poise,kind=="return",hit_y,kind=="fire",source,s.form)
			payload.collide(self,s,boss,null)
			if kind in ["laser","return","shark","wave"]:
				audio.cue("impact")
				shake=4
				timers.recoil=0.13
			if summary[source]>before:
				var light=kind in ["shot","seek","chip","ripple"]
				contact_spark(contact,s.v,frame_tint(s.form),32 if light else 61,"round")
				if kind in ["laser","return","shark","wave"]: camera_impulse(s.v,3.)
			if kind=="laser":
				fx("beam_trail",s.p,frame_tint(s.form),1,0.17)
				effects.back().trail=s.trail
				effects.back().form=s.form
			s.age=10
	shots=shots.filter(func(s):
		if s.kind=="tide" and s.distance>=TIDE_RANGE-.01: return false
		return s.age<6 and Rect2(-90,-90,1650,1000).has_point(s.p))
