extends SceneTree

class Pilot extends "res://flight.gd":
	var stick=Vector2.ZERO
	var block=false
	func direction(): return stick
	func guard_pressed(): return block
	var fixed_opening=true
	func choose_move(gap):
		if fixed_opening: return "cut" if mode else "burst"
		return super(gap)
	func progress_path(): return "res://.godot/front-test.cfg"

var g=Pilot.new()
var checks=0
var failures=0

func _initialize(): run.call_deferred()

func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func point(at):
	var e=InputEventMouseMotion.new()
	e.position=at
	g._input(e)

func step(n):
	for j in n:
		if g.screen=="fight": g.simulate(1./60)

func near_zeke():
	g.launch()
	g.enter_zeke()
	g.z_intro=0
	g.boss=Vector2(688,395)
	g.pos=g.boss+Vector2(182,-54)
	g.z_move=30
	g.next_attack=10

func imminent():
	# The sniper beam has no projectile. React to the aiming line and charging drones.
	for m in g.mobs:
		if m.ally>0 or m.hp<=0 or m.stun>0: continue
		if m.role=="sniper" and m.warn and m.fire<=.1 and absf((g.pos-m.p).cross(m.vector))<26: return true
		if m.role=="ram" and m.rush>0 and Geometry2D.get_closest_point_to_segment(g.pos,m.p,m.p+m.vector*100).distance_to(g.pos)<32: return true
	for s in g.shots:
		if not s.hostile: continue
		var near=Geometry2D.get_closest_point_to_segment(g.pos,s.p,s.p+s.v*.09)
		if near.distance_to(g.pos)<s.get("radius",34 if s.kind=="crescent" else 12): return true
	return false

func defend(threat):
	if threat and not g.cd("inv") and not g.cd("hurt") and g.energy>=g.dash_price():
		g.evade(g.pos.direction_to(g.boss))
		threat=not g.cd("inv")
	var block=threat and not g.cd("inv") and not g.cd("hurt")
	if block and not g.block: key(KEY_E)
	g.block=block

func equip(f):
	if not g.kit.blocked(f):
		key(KEY_Q)
		key(g.MODES[f-1])

func run():
	seed(925)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	g.checkpoint=g.LESSONS.size()
	key(KEY_ENTER)
	check(g.arena==g.Arena.SWARM and g.mobs.size()==g.WAVES[0],"main menu after graduation")
	for axis in [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(-3,2).normalized()]:
		g.launch()
		g.pos=Vector2(705,380)
		key(KEY_X)
		check(g.close_combat(),"base melee only")
		point(g.pos+axis*190)
		g.attack(false,false)
		point(g.pos-axis*190)
		step(11)
		check(g.shots.size()==1 and g.shots[0].kind=="scarlet" and g.shots[0].v.normalized().dot(axis)>.999,"one wave locked to swing")
		g.launch()
		g.pos=Vector2(705,380)
		g.kit.equip(3)
		point(g.pos+axis*190)
		g.attack(false,false)
		check(g.shots[0].v.normalized().dot(axis)>.999,"gun follows cursor")
	near_zeke()
	point(g.pos+(g.pos-g.boss))
	g.attack(false,false)
	step(12)
	check(g.boss_hp==g.ZEKE_HP,"no strike through back")
	near_zeke()
	point(g.boss)
	g.attack(false,false)
	step(16)
	check(g.summary.melee>0 and g.summary.gun>0,"diagonal close strike plus red wave")
	g.launch()
	g.kit.equip(2)
	g.attack(false,false)
	step(12)
	check(g.shots.is_empty(),"plain fire slash")
	step(13)
	g.timers.slip=1
	g.attack(false,false)
	step(14)
	check(g.shots.size()==1 and g.shots[0].kind=="flare","enhanced fire slash")
	step(36)
	check(g.shots.is_empty() and g.effects.any(func(e): return e.kind=="embers" and absf(e.p.distance_to(g.pos)-515)<.1),"fade on empty range")
	g.launch()
	g.kit.equip(2)
	for i in 3:
		g.mobs[i].p=g.pos+Vector2(366,[0,100,205][i])
		g.mobs[i].stun=4
		g.mobs[i].hp=1000
	g.timers.blaze=2
	g.attack(false,false)
	step(38)
	check(g.mobs[0].hp==190 and g.mobs[1].hp==190 and g.mobs[2].hp==1000,"one explosion, bounded AOE")
	check(g.effects.filter(func(e): return e.kind=="detonation").size()==1,"single detonation")
	near_zeke()
	g.strike(100,0,false,null,false,"melee")
	var cannon=g.ZEKE_HP-g.boss_hp
	step(33)
	check(g.mode==1,"close mode")
	var before=g.boss_hp
	g.strike(100,0,false,null,false,"melee")
	check(cannon>1.5*(before-g.boss_hp),"lower cannon defense")
	step(33)
	check(g.z_slash>0,"slash warning")
	step(27)
	check(g.hp==g.MAX_HP-570 and g.shots.any(func(s):return s.kind=="crescent"),"strike and fan")
	g.pos=Vector2(60,150)
	step(71)
	check(g.mode==0,"switch to cannons")
	near_zeke()
	g.pos=Vector2(63,155)
	g.next_attack=0
	step(28)
	check(g.shots.size()>=3,"rapid fire")
	g.z_move=0
	step(20)
	check(g.z_after.size()>0 and g.boss.x>900,"high speed cross")
	step(10)
	g.start_move("laser")
	check(g.z_lasers.size()==3 and g.cd("windup")>0,"three telegraphed beams")
	g.disrupt()
	step(61)
	check(not g.cd("beam"),"disrupted")
	g.boss_hp=5000
	step(1)
	g.start_move("laser")
	check(g.phase==3 and g.z_lasers.size()==5,"five final beams")
	step(47)
	check(g.cd("beam")>0,"beam window")
	g.launch()
	g.fixed_opening=false
	var waves=[]
	for frame in 10800:
		if g.screen!="fight" or g.arena!=g.Arena.SWARM: break
		if g.wave_index not in waves: waves.append(g.wave_index)
		var target=g.closest_enemy(g.pos)
		if target!=null:
			point(target)
			defend(imminent())
			if g.cd("attack")==0: g.attack(g.can_finish(),false)
			g.stick=g.pos.direction_to(target) if g.pos.distance_to(target)>192 else Vector2.ZERO
		else:
			g.stick=Vector2.ZERO
			g.block=false
		step(1)
	print("Defense: ",waves," t=",g.t," hp=",g.hp)
	check(waves==range(g.WAVES.size()) and g.arena==g.Arena.ZEKE and g.mobs.is_empty(),"complete both sectors with actual attacks")
	if g.arena==g.Arena.ZEKE:
		var time=g.t
		step(30)
		check(g.t==time and g.z_intro>0 and g.boss_hp==g.ZEKE_HP,"hold until entry finishes")
		key(KEY_ENTER)
		check(not g.z_intro,"skip cut-in")
		equip(3)
		key(KEY_X)
		for frame in 9000:
			if g.screen!="fight": break
			if g.capture:
				if frame%12==0: key(KEY_SPACE)
				step(1)
				continue
			g.cursor_at=g.boss
			if g.kit.form==3 and g.reservoir>=2 and not g.z_slash and not g.menu:
				equip(2)
			elif g.kit.form==2 and g.kit.swap_cd==0 and not g.cd("relay") and not g.menu:
				equip(4)
			elif g.kit.form==4 and not g.menu:
				if not g.kit.mount_cd[4]: key(KEY_4)
				if not g.kit.blocked(3): equip(3)
			while g.menu: g.cancel_menu()
			var gap=g.pos.distance_to(g.boss)
			g.stick=g.pos.direction_to(g.boss) if gap>142 else Vector2.ZERO
			var slash=g.z_slash>0 and g.z_slash<.12 and gap<245
			var beam=g.cd("windup")>0 and g.cd("windup")<.14
			if g.special in ["hook","claw","line","slice"]:
				g.stick=g.z_axis.orthogonal()
			defend(slash or beam or imminent() or g.special=="slice")
			if not g.cd("attack") and not g.block: g.attack(g.can_finish(),false)
			step(1)
		print("AI: ",g.z_deck," swaps=",g.summary.swaps," escorts=",g.support_wave," breaks=",g.summary.breaks)
		print("End: ",g.screen," t=",g.t," hp=",g.hp," boss=",g.boss_hp)
		check(g.screen=="win" and g.epilogue>0,"win and rescue")
		key(KEY_ENTER)
		key(KEY_ENTER)
		key(KEY_ENTER)
		check(g.arena==g.Arena.HAMP and g.screen=="fight" and g.hp==1500,"HAMP after rescue")
	print("FRONT: ",checks," failures: ",failures)
	g.free()
	quit(int(failures>0))
