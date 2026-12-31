extends "res://battle.gd"

# Pair names are shared with the radial menu. Row = departing frame.
const ROUTES=[
	["","疾风展开","点火","展开水盾","重装展开"],
	["解甲拔刀","","瞬身拔刀","涡流护盾","高速重锤"],
	["解甲拔刀","烈焰龙卷","","蒸汽护盾","熔甲重拳"],
	["解甲拔刀","冰晶追击","蒸汽爆破","","重装壁垒"],
	["解甲拔刀","牵引追击","拘束处决","反射壁垒",""]
]
var reservoir=0
var route_name=""
var route_chain=0
var style_gun=0.
var style_guard=0.
var style_drift=Vector2.ZERO

func begin(use_preview=false):
	super(use_preview)
	reservoir=0
	route_name=""
	route_chain=0
	style_gun=0
	style_guard=0
	style_drift=Vector2.ZERO

func _input(event):
	if arena!=Arena.LEGACY and screen=="fight" and event is InputEventKey and event.pressed and not event.echo and cutin_left<=0:
		if fusion and menu in ["","wheel"] and event.keycode in [KEY_5,KEY_KP_5]:
			request_zero()
			return
		if support and menu in ["","wheel"] and event.keycode in [KEY_0,KEY_KP_0,KEY_5,KEY_KP_5]:
			request_support(event.keycode in [KEY_5,KEY_KP_5])
			return
		if event.keycode in [KEY_0,KEY_KP_0] and menu=="wheel":
			release_frame()
			return
		if event.keycode==KEY_B and menu=="":
			if kit.grave.size()<12:
				say("联合轰击   /   墓地魔法 %d / 12"%kit.grave.size())
				return
			for j in 6: recycle(kit.grave.back())
			clear_hostile()
			for j in range(-2,3): ranged_shot("wave",pos,aim().rotated(j*.25)*1060,680,true)
			fx("nova",pos,Color("83ffe4"),400,.65)
			audio.cue("boom")
			say("联合轰击   /   6 张魔法回到牌库")
			return
	super(event)

func request_support(zeke=false,automatic=false):
	super(zeke,automatic)
	if roze: reservoir=0

func release_frame():
	if arena==Arena.LEGACY: return
	if not kit.form or kit.swap_cd>0 or cd("stun"): return
	close_select()
	if support or fusion: return
	if kit.form==3: payload.leave_water(self)
	kit.equip(0)
	reservoir=0
	lunge=0
	ignition=0
	queued_cut.clear()
	pending_attack.clear()
	chain=""
	guarding=false
	for id in ["attack","swing","volley","kick","block_glow","skill"]: timers[id]=0
	timers.inv=maxf(cd("inv"),.24)
	timers.swap_fx=.4
	summary.swaps+=1
	reset_weapon()
	attack(true,false)
	announce_route("解甲拔刀")

func announce_route(title):
	route_name=title
	route_chain=route_chain+1 if cd("route") else 1
	timers.route=2.8
	fx("nova",pos,Color(Kit.TINT[kit.form]),168,.35)
	audio.cue("chain")

func local_blast(at,radius,damage,poise,color):
	for m in mobs:
		if m.ally<=0 and m.p.distance_to(at)<=radius: hit_unit(m,damage)
	if arena in [Arena.ZEKE,Arena.HAMP,Arena.AZALEA,Arena.ACE] and boss.distance_to(at)<radius+fighter_radius():
		strike(damage,poise,true,null,false,"switch")
	fx("detonation",at,color,radius,.38)

func change_form(f,immediate=false):
	var old=0 if roze else kit.form
	var stored=reservoir
	super(f,immediate)
	if arena==Arena.LEGACY or roze or kit.form==old: return
	reservoir=0
	if cd("cascade"): kit.start_swap_cooldown(1.24)
	if not old: return
	var scale_by=1.35 if kit.grave.size()>=9 else 1.
	var axis=aim()
	var target=closest_enemy(pos,axis)
	var at=pos+axis*minf(310.,pos.distance_to(target) if target!=null else 200.)
	var color=Color(Kit.TINT[f])
	announce_route(ROUTES[old][f])
	match old*10+f:
		12,14:
			lunge_dir=axis
			lunge=minf(235.,pos.distance_to(at))
			local_blast(at,173,(535 if f==2 else 405)*scale_by,290 if f==4 else 95,color)
			if f==2: ranged_shot("flare",pos,axis*975,430*scale_by)
		13,23,43:
			clear_hostile(230)
			shield=2 if old==4 else maxi(1,shield)
			if old==1:
				timers.reflect=1.2
				timers.eagle=1.2
		21:
			timers.vortex=2.1
			timers.vortex_tick=0
		24:
			local_blast(at,215,455*scale_by,340,color)
			timers.fragile=4
		31,41:
			for j in 4+stored:
				projectile("seek",pos,axis.rotated((j-2.-stored*.5)*.23)*1100,145*scale_by)
			if old==4: timers.snare=1.4
		32:
			local_blast(at,195+stored*22,(420+stored*230)*scale_by,173,color)
			clear_hostile(190+stored*22)
		34:
			shield=2
		42:
			timers.snare=1.85
			timers.blaze=maxf(cd("blaze"),3.)
			for m in mobs:
				if m.ally<=0 and m.p.distance_to(at)<248: m.stun=1.85
			local_blast(at,208,560*scale_by,220,color)

func block_damage(dmg,bearing):
	if arena!=Arena.LEGACY:
		if kit.form==3: reservoir=mini(4,reservoir+1)
		if cd("parry") and not kit.sealed:
			for f in range(1,5): kit.lock[f]=maxf(0,kit.lock[f]-.9)
	super(dmg,bearing)

func emergency_eject():
	reservoir=0
	super()

func attack(heavy,charged):
	var ready=not cd("attack")
	super(heavy,charged)
	if arena==Arena.LEGACY or not ready or not cd("attack"): return
	if heavy and kit.form==3 and reservoir and not close_combat():
		ranged_shot("wave",pos,volley_axis*1180,230*reservoir)
		reservoir=0
	if kit.form==1 and not melee and not heavy and not charged and cd("slip") and not close_combat():
		projectile("seek",pos,volley_axis.rotated(.18)*975,78)

func cut_contact():
	var before=summary.melee
	var damaged=false
	for m in mobs:
		if m.ally<=0 and pos.distance_to(m.p)<swing_reach+24 and (queued_cut.spin or pos.direction_to(m.p).dot(queued_cut.axis)>.27):
			damaged=true
			if kit.form==4: m.stun=maxf(m.stun,.75)
	super()
	if damaged or summary.melee>before:
		if kit.form==4: apply_stagger(75)

func cast(i):
	if i==3 and special_mount():
		super(i)
		return
	var id=kit.mounts[kit.form] if i==3 else kit.hand[i]
	var uses=summary.mounts+summary.hands
	var boosted=kit.grave.size()>=3 or extra_charge
	super(i)
	if arena==Arena.LEGACY or uses==summary.mounts+summary.hands: return
	match id:
		1: timers.cascade=3.5 if boosted else 2.5
		2:
			if kit.form==4: apply_stagger(120)
		3:
			if kit.form==3:
				reservoir=mini(4,reservoir+1)
			if kit.form==1: timers.slip=maxf(cd("slip"),1.1)
		4:
			if kit.form==1: timers.free_dash=3
		5:
			if flame_frame(): timers.blaze=maxf(cd("blaze"),2.)
			if kit.form==1: timers.free_dash=3
		8:
			if kit.form==1: timers.slip=2.2
		9:
			if kit.form==4: apply_stagger(110)

func tactics_step(dt):
	# Read observable movement and stance over the last second, never raw inputs.
	var k=1.-exp(-dt*1.3)
	style_drift=style_drift.lerp(move_dir,k)
	style_guard=lerpf(style_guard,1. if guarding else 0.,k)
	style_gun=lerpf(style_gun,0. if close_combat() else 1.,k)
	if cd("vortex") and not cd("vortex_tick"):
		timers.vortex_tick=.36
		clear_hostile(155)
		local_blast(pos,165,133,32,Color("ff913f"))
