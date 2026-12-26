extends "res://front.gd"

# A two-life aerial encounter. The first bar has a hard floor, including for mark detonations.
const AZ_HP=30000.
const AZ_LIMIT=AZ_HP*.3
const TEMPERANCE_HP=84000.
const AZ_EQUIP_TIME=1.12
const AZ_OUTER=295.
const AZ_INNER=102.
const AZ_CUT=218.
const AZ_HALF=1.22
const AZ_LANE=48.
const AZ_BEAM=14.
const AZ_BOUNDS=Rect2(118,184,1204,455)
const AZ_MOVES={
	"cut":"紫刃横斩", "fan":"散华", "rush":"一闪", "chain":"三连折返",
	"orbit":"回旋月镰", "shield":"盾突", "prism":"双瞳齐射",
	"lotus":"绯莲双流", "gate":"移隙弹墙", "echo":"镜影追斩"
}

const AZ_SIGNAL=.85
const AZ_CLONE_HALF=32.
const AZ_CLONE_TIME=.22
const AZ_CLONE_DELAY=.43
const AZ_ROSTERS=[
	[["fan","bloom"],["spiral","fan"],["ram","bloom"]],
	[["spiral","fan","ram","bloom"],["bloom","sniper","fan","spiral"],["ram","spiral","bloom","fan"]]
]
var az_inbound=[]
var az_wave=0
var az_support=0.
var az_followed=false
var az_follow_cooldown=0.
var az_volley=0
var az_sparse=false
var az_practice=false

var az_state=""
var az_move=""
var az_left=0.
var az_length=0.
var az_origin=Vector2.ZERO
var az_end=Vector2.ZERO
var az_aim=Vector2.LEFT
var az_hits=0
var az_connected=false
var az_paths=[]
var az_echoes=[]
var az_deck=[]
var az_previous=""
var az_side=1
var az_last_step=0.

func launch_azalea():
	begin()
	arena=Arena.AZALEA
	kit.sortie=true
	mode=0
	plating=0
	epilogue=0.
	capture=0.
	z_intro=0.
	read_damage=0.
	read_form=-1
	boss=Vector2(1100,401)
	boss_hp=AZ_HP
	old_health=AZ_HP
	az_aim=Vector2.LEFT
	az_side=1
	az_last_step=0.
	az_previous=""
	az_deck.clear()
	az_echoes.clear()
	az_paths.clear()
	az_move=""
	az_hits=0
	az_end=boss
	az_origin=Vector2(1350,265)
	boss=az_origin
	az_reset_wing()
	az_set("arrival",.78)
	timers.note=0
	audio.cue("alert")

func _input(event):
	if screen in ["win","lose"] and finale<=0 and (arena==Arena.AZALEA or (arena==Arena.HAMP and screen=="win")):
		var confirm=event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]
		var click=event is InputEventMouseButton and event.pressed and event.button_index==1 and Rect2(521,587,398,65).has_point(event.position)
		if confirm or click:
			launch_azalea()
			return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			prepare()
			return
	super(event)

func az_set(state,duration):
	az_state=state
	az_left=duration
	az_length=duration

func az_progress():
	return clampf(1.-az_left/maxf(.001,az_length),0.,1.)

func az_transform():
	if arena!=Arena.AZALEA or phase!=1: return
	phase=2
	boss_hp=TEMPERANCE_HP
	old_health=boss_hp
	az_reset_wing()
	mobs=mobs.filter(func(m):return m.ally>0 and m.hp>0)
	az_set("equip",AZ_EQUIP_TIME)
	az_move=""
	az_previous=""
	az_hits=0
	az_deck.clear()
	az_paths.clear()
	az_echoes.clear()
	boss_mark.clear()
	burns.clear()
	# A projectile may cause the transition inside update_shots' iteration snapshot.
	for s in shots:
		if s.hostile: s.age=10.
	clear_hostile()
	read_form=-1
	read_damage=0.
	stagger=0.
	burst_damage=0.
	streak=0.
	for id in ["broken","flash","damage_window","big_hit","armor","glance","fragile","snare","memory","tether","immune","silenced","commandeer","readout"]:
		timers[id]=0.
	audio.cue("shift")

func az_reset_wing():
	az_wave=0
	az_practice=false
	az_inbound.clear()
	az_support=.95 if phase==1 else 1.3
	az_follow_cooldown=0.
	az_followed=false
	az_volley=0

func az_enraged():
	return phase==2 and boss_hp<TEMPERANCE_HP*.4

func az_capacity():
	return 3 if phase==1 else (6 if az_enraged() else 5)

# Signal entry points before deploying. Refill lost units, never stack full waves.
func az_reinforce(dt):
	if az_state=="equip" or cd("broken") or az_practice: return
	az_support=maxf(0.,az_support-dt)
	if az_support>0: return
	if az_inbound.is_empty():
		var slots=az_capacity()-escort_count()
		var group=AZ_ROSTERS[phase-1][az_wave%3]
		var count=mini(slots,2 if phase==1 else (4 if az_enraged() else 3))
		if count<=0: return
		for i in count:
			var side=1 if (az_wave+i)%2==0 else -1
			var lane=203.+((az_wave*2+i*3)%5)*101.
			var goal=Vector2(720+side*(420-64*floori(i/2.)),lane)
			az_inbound.append({"side":side,"goal":goal,"role":group[i]})
		az_support=AZ_SIGNAL
		audio.cue("alert")
		return
	for i in az_inbound.size():
		var unit=az_inbound[i]
		var start=Vector2(720+unit.side*760,unit.goal.y)
		spawn_drone(start,unit.goal,unit.role,340 if phase==1 else 445,az_wave*4+i,1.2+i*.36)
	az_wave+=1
	az_inbound.clear()
	az_support=7.4 if phase==1 else (5.1 if az_enraged() else 6.8)
	audio.cue("rush")

func az_wing_step(dt):
	az_reinforce(dt)
	if mobs.is_empty(): return
	squad_step(dt)
	for m in mobs:
		if m.hp<=0:
			wreck(m,Color("ffa852"),76,.29)
			gain_supply(4)
	mobs=mobs.filter(func(m):return m.hp>0)

func vulnerable_hp():
	if arena==Arena.AZALEA and phase==1: return maxf(0.,boss_hp-AZ_LIMIT)
	return super()

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	if arena!=Arena.AZALEA:
		super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
		return
	if az_state=="equip" or screen!="fight": return
	if az_guarding() and not ignore and source=="gun":
		dmg*=.28
		if not cd("az_clang"):
			timers.az_clang=.15
			fx("impact",boss+az_aim*73,Color("ff84db"),37,.21)
			audio.cue("clang")
	super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
	if phase==1 and boss_hp<=AZ_LIMIT: az_transform()

func az_guarding():
	return az_move=="shield" and az_state=="wind" and boss.direction_to(pos).dot(az_aim)>.22

func mode_multiplier(f,source):
	if arena!=Arena.AZALEA: return super(f,source)
	# The shield is committed to a direction, leaving a punish window after the bash.
	if az_state=="recover" and source=="melee": return 1.38
	if az_state=="wind" and az_move=="shield" and source=="melee": return 1.2
	return 1.

func laser_charging():
	if arena==Arena.AZALEA: return az_state=="wind" and az_move=="prism"
	return super()

func disrupt():
	if arena!=Arena.AZALEA:
		super()
		return
	if az_state=="equip": return
	az_paths.clear()
	az_move=""
	az_set("recover",1.24)

func apply_stagger(amount):
	if arena==Arena.AZALEA and az_state=="equip": return
	super(amount)

func az_direction():
	var axis=boss.direction_to(pos)
	if axis.is_zero_approx(): return Vector2.LEFT if boss.x>720 else Vector2.RIGHT
	return axis

# Shuffle small decks. Once a suit is read, bring its counter to the front,
# without replacing the other moves or repeating a move back to back.
func az_pick():
	var gap=boss.distance_to(pos)
	var learned=counter_form()>=0
	if az_deck.is_empty():
		az_deck=["cut","fan","rush","lotus"] if phase==1 else ["chain","shield","prism","orbit","fan","rush","lotus","gate","echo"]
		az_deck.shuffle()
	var choice=""
	if phase==2:
		if gap<265 and "orbit" in az_deck: choice="orbit"
		elif learned and style_gun>.55 and "shield" in az_deck: choice="shield"
		elif learned and style_guard>.35 and "chain" in az_deck: choice="chain"
		elif gap>510 and "gate" in az_deck: choice="gate"
		elif gap>425 and "prism" in az_deck and not cd("silenced"): choice="prism"
		elif style_drift.length()>.5 and "echo" in az_deck: choice="echo"
	elif gap>420 and "lotus" in az_deck: choice="lotus"
	elif gap<200 and "cut" in az_deck: choice="cut"
	if choice=="" or choice==az_previous:
		choice=az_deck[0]
		for item in az_deck:
			if item!=az_previous:
				choice=item
				break
	az_deck.erase(choice)
	if choice=="prism" and cd("silenced"): choice="fan"
	if choice==az_previous: choice="cut" if gap<210 and choice!="cut" else ("rush" if choice!="rush" else "fan")
	return choice

func az_clamp(point):
	return point.clamp(AZ_BOUNDS.position,AZ_BOUNDS.end)

func az_approach(move):
	az_followed=false
	az_move=move
	az_previous=move
	az_hits=0
	az_side*=-1
	var gap=boss.distance_to(pos)
	var distance={"cut":148.,"orbit":185.,"shield":336.,"prism":488.,"fan":356.,"chain":410.,"rush":330.,"lotus":480.,"gate":398.,"echo":378.}[move]
	var side=pos.direction_to(boss)
	if side.is_zero_approx(): side=Vector2.RIGHT
	var pivot=side.rotated(az_side*(1.18 if phase==2 else .54))
	if gap<185 and move=="cut": pivot=side
	az_origin=boss
	az_end=az_clamp(pos+pivot*distance)
	if az_end.distance_to(pos)<distance*.56:
		az_end=az_clamp(pos-pivot*distance)
	if cd("snare") or cd("tether"): az_end=boss
	var travel=boss.distance_to(az_end)
	var speed=1740. if phase==2 else 810.
	az_set("step",maxf(.18,travel/speed))
	if travel>195.: audio.cue("rush")

func az_warn(move):
	az_move=move
	az_aim=az_direction()
	az_origin=boss
	az_end=boss
	az_connected=false
	az_sparse=close_combat()
	az_volley=0
	az_paths.clear()
	var duration={"cut":.68,"fan":.68,"rush":.78,"chain":.64,"shield":.94,"prism":1.06,"orbit":.87,"lotus":.8,"gate":.93,"echo":.85}[move]
	if move=="chain" and az_hits>0: duration=.45
	if move in ["rush","chain","shield"]:
		var reach=466. if move=="shield" else (795. if move=="chain" else 675.)
		# Stop along the announced ray, even if it first meets a horizontal boundary.
		var far=AZ_BOUNDS.end
		var near=AZ_BOUNDS.position
		for i in 2:
			if absf(az_aim[i])>.0001:
				var edge=far[i] if az_aim[i]>0. else near[i]
				reach=minf(reach,maxf(0.,(edge-boss[i])/az_aim[i]))
		az_end=boss+az_aim*reach
		# End the hit capsule just past the nose even at the edge of the play area.
		az_paths.append([boss,az_end+az_aim*58.])
	elif move=="prism":
		var focus_point=pos
		if boss.distance_to(pos)<195: focus_point=boss+az_aim*195.
		for side in [-1,1]:
			var start=boss+az_aim*45+az_aim.orthogonal()*78*side
			az_paths.append([start,start+start.direction_to(focus_point)*1710.])
	elif move=="lotus":
		for side in [-1,1]:
			var start=boss+az_aim.orthogonal()*side*90.
			az_paths.append([start,start+az_aim*195.])
	elif move=="gate":
		# Fire from the far edge. Each row moves the opening by just one lane.
		var az_origin_y=clampf(roundf((pos.y-128.)/32.)*32.+128.,256.,576.)
		var x=1419. if pos.x<720 else 21.
		var sign_y=1 if az_origin_y<=416 else -1
		for i in (4 if az_enraged() else 3):
			var start=Vector2(x,az_origin_y+sign_y*32.*i)
			az_paths.append([start,start+Vector2.LEFT*(180 if x>720 else -180)])
	elif move=="echo":
		for side in [-1,1]:
			var diagonal=Vector2(az_side,side*.68).normalized()
			var start=pos-diagonal*374.
			var end=pos+diagonal*374.
			az_paths.append([start,end])
	elif move=="fan":
		var n=1 if phase==1 else (2 if az_sparse else 3)
		for i in range(-n,n+1):
			var axis=az_aim.rotated(i*(.38 if phase==1 else .24))
			az_paths.append([boss,boss+axis*304.])
	az_set("wind",duration)
	audio.cue("lock" if move!="shield" else "equip")

func az_fire():
	var duration={"cut":.28,"fan":.28,"rush":.28,"chain":.198,"shield":.26,"prism":.25,"orbit":.36,"lotus":1.26 if phase==2 else .88,"gate":1.39 if az_paths.size()==4 else 1.04,"echo":.75}[az_move]
	az_set("active",duration)
	if az_move=="fan":
		for path in az_paths:
			var axis=path[0].direction_to(path[1])
			projectile("crescent",boss+axis*35.,axis*(334. if phase==1 else 420.),LOW)
		audio.cue("cut")
	elif az_move=="prism":
		audio.cue("impact")
		shake=3.
	elif az_move=="shield": audio.cue("punch")
	elif az_move in ["gate","lotus"]: audio.cue("scan")
	else: audio.cue("cleave")

# A tell fixes the firing axis. Crossing behind the pods works even against the last volley.
func az_barrage():
	var elapsed=az_length-az_left
	match az_move:
		"fan":
			# Needle rounds trail the crescents, turning into their gaps.
			if az_volley>=2 or elapsed<.09+az_volley*.15: return
			var count=(6 if az_sparse else 9) if phase==1 else (9 if az_sparse else 14)
			var angle=.215 if phase==1 else .157
			for i in count:
				var side=i-(count-1)*.5
				var axis=az_aim.rotated((side+.48*az_volley)*angle)
				pellet(boss,axis,262.+az_volley*36.,LOW,1 if az_volley==0 else 3)
		"lotus":
			var cycles=6 if phase==1 else 9
			if az_volley>=cycles or elapsed<az_volley*.14: return
			var strands=(2 if az_sparse else 3) if phase==1 else (3 if az_sparse else 5)
			var sweep=lerpf(-.69,.69,float(az_volley)/(cycles-1))
			if az_enraged(): sweep=.72*cos(az_volley*TAU/(cycles-1))
			for j in 2:
				var muzzle_at=az_paths[j][0]
				if muzzle_at.distance_to(pos)<76: continue
				for k in strands:
					var offset=(k-(strands-1)*.5)*.36
					var axis=az_aim.rotated((1 if j else -1)*sweep+offset)
					pellet(muzzle_at,axis,280.+j*27.,LOW,1 if j else 3)
		"gate":
			if az_volley>=az_paths.size() or elapsed<az_volley*.39: return
			var origin=az_paths[az_volley][0]
			var axis=origin.direction_to(az_paths[az_volley][1])
			for y in range(128,712,32):
				if absf(y-origin.y)<az_gap_half(): continue
				var start=Vector2(origin.x,y)
				if start.distance_to(pos)>78: pellet(start,axis,383.,LOW,1 if az_volley%2==0 else 3)
		_: return
	if az_volley%2==0: audio.cue("shot")
	az_volley+=1

func az_gap_half():
	return 96. if az_sparse else 64.

func az_clone_segment(j):
	var path=az_paths[j]
	var elapsed=az_length-az_left-j*AZ_CLONE_DELAY
	return path[0].lerp(path[1],clampf(elapsed/AZ_CLONE_TIME,0.,1.))

func az_contact():
	if az_connected: return
	az_connected=true
	hurt(HIGH if az_move in ["orbit","shield","prism"] else MID)

func az_active(dt):
	var u=az_progress()
	az_barrage()
	match az_move:
		"rush","chain","shield":
			var previous=boss
			boss=az_origin.lerp(az_end,smoothstep(0.,1.,u))
			var point=Geometry2D.get_closest_point_to_segment(pos,previous,boss+az_aim*58.)
			if point.distance_to(pos)<=AZ_LANE: az_contact()
		"echo":
			for j in 2:
				var elapsed=az_length-az_left-j*AZ_CLONE_DELAY
				if elapsed<0 or elapsed-dt>AZ_CLONE_TIME: continue
				if j and elapsed<dt: audio.cue("rush")
				var tip=az_clone_segment(j)
				var path=az_paths[j]
				var previous=path[0].lerp(path[1],clampf((elapsed-dt)/AZ_CLONE_TIME,0.,1.))
				if Geometry2D.get_closest_point_to_segment(pos,previous,tip).distance_to(pos)<=AZ_CLONE_HALF: az_contact()
		"cut":
			if u>=.25 and boss.distance_to(pos)<=AZ_CUT and (boss.distance_to(pos)<42 or az_direction().dot(az_aim)>=cos(AZ_HALF)): az_contact()
		"prism":
			for path in az_paths:
				if Geometry2D.get_closest_point_to_segment(pos,path[0],path[1]).distance_to(pos)<=AZ_BEAM:
					az_contact()
		"orbit":
			var d=boss.distance_to(pos)
			if d>=AZ_INNER and d<=AZ_OUTER: az_contact()

# Spend at most one branch per sequence. Every branch has a new locked telegraph.
func az_follow():
	if az_followed or az_practice or cd("snare") or cd("tether"): return false
	if az_follow_cooldown>0: return false
	var gap=boss.distance_to(pos)
	var follow=""
	if phase==1:
		if boss_hp>AZ_HP*.62 or az_move not in ["fan","rush"]: return false
		follow="rush" if az_move=="fan" else "lotus"
		az_followed=true
		az_follow_cooldown=4.
		az_previous=follow
		az_hits=0
		az_warn(follow)
		return true
	match az_move:
		"chain":
			if az_hits!=2: return false
			if gap<263: follow="orbit"
			elif gap>515: follow="echo"
		"shield":
			if gap<200: follow="cut"
			elif gap>380: follow="lotus"
		"orbit":
			if gap>AZ_OUTER+55. and not cd("silenced"): follow="prism"
		"prism":
			if gap<217: follow="cut"
			elif az_enraged(): follow="gate"
		"rush":
			if gap>300: follow="fan"
		"fan":
			if 225<gap and gap<450 and not az_sparse: follow="shield"
		"lotus":
			if 240<gap and gap<600 and (counter_form()>=0 or az_enraged()): follow="rush"
		"echo":
			if 124<gap and gap<245: follow="orbit"
			elif gap>400: follow="fan"
		"gate":
			if gap>362 and az_enraged(): follow="echo"
	if not follow: return false
	az_followed=true
	az_follow_cooldown=2.6 if az_enraged() else 4.3
	az_previous=follow
	az_hits=0
	az_warn(follow)
	return true

func az_step(dt):
	az_follow_cooldown=maxf(0.,az_follow_cooldown-dt)
	for e in az_echoes: e.life-=dt
	az_echoes=az_echoes.filter(func(e):return e.life>0)
	if not cd("memory"): read_damage=maxf(0.,read_damage-1200.*dt)
	if cd("broken"):
		az_move=""
		az_paths.clear()
		az_set("recover",.65)
		return
	az_left=maxf(0.,az_left-dt*(boss_tempo() if az_state in ["recover","rest"] else 1.))
	var u=az_progress()
	if az_state in ["step","rest","recover","arrival"]: az_aim=az_direction()
	if az_state=="arrival":
		boss=az_origin.lerp(az_end,1.-pow(1.-u,3.))
		boss.y+=sin(PI*u)*23.
	elif az_state=="step":
		boss=az_origin.lerp(az_end,smoothstep(0.,1.,u))
	elif az_state=="active": az_active(dt)
	elif az_state=="equip" and az_left<.30 and az_left+dt>=.30:
		audio.cue("equip")
		shake=3.
	if az_state in ["step","arrival"] or (az_state=="active" and az_move in ["rush","shield","chain"]):
		if t-az_last_step>.042 and az_end.distance_to(az_origin)>170:
			az_last_step=t
			az_echoes.append({"p":boss,"axis":az_origin.direction_to(az_end),"life":.19})
	if az_left>0: return
	match az_state:
		"arrival":
			az_previous="fan"
			az_warn("fan")
		"equip": az_approach("chain")
		"rest","recover":
			az_practice=false
			az_approach(az_pick())
		"step": az_warn(az_move)
		"wind":
			az_fire()
			az_active(dt)
		"active":
			az_hits+=1
			if az_follow(): return
			if az_move=="chain" and az_hits<3:
				az_warn("chain")
			else:
				az_set("recover",.78 if phase==1 else (.92 if az_followed or az_move in ["chain","shield","orbit","echo"] else .56))

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if arena!=Arena.AZALEA:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	if phase==1 and boss_hp<=AZ_LIMIT: az_transform()
	tactics_step(dt)
	if boss_hp>0:
		az_wing_step(dt)
		az_step(dt)
	if boss_hp>0: update_shots(dt)
	finish_battle()
