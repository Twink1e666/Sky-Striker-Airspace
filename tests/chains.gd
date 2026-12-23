extends SceneTree

class Pilot extends "res://flight.gd":
	var held=false
	func guard_pressed(): return held
	func direction(): return Vector2.ZERO
	func progress_path(): return "res://.godot/chains.cfg"

var g=Pilot.new()
var failures=0
var checks=0

func _initialize(): run.call_deferred()

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func tap(b,down=true):
	var e=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=down
	g._input(e)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func step(n,hz=60):
	for i in n: g.simulate(1./hz)

func start():
	g.begin()
	g.melee=true
	g.next_attack=99
	g.held=false

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.checkpoint=0
	var stock=g.kit.stock.duplicate()
	for f in range(1,5):
		key(g.MODES[f-1])
		check(g.preview_form==f and g.audio.intro.stream==g.audio.INTROS[f],"preview audio "+str(f))
		key(KEY_ENTER)
		check(g.preview_form==0 and g.screen=="ready" and not g.audio.intro.playing and g.kit.stock==stock,"preview skip")
	key(KEY_TAB)
	key(KEY_M)
	check(g.drawer and g.audio.muted,"settings mute")
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(g.screen=="collection","keyboard archive")
	key(KEY_B)
	key(KEY_ENTER)
	check(g.screen=="fight" and g.lesson==0,"default training")
	for hz in [30,60,144]:
		start()
		tap(1)
		tap(1)
		tap(2)
		tap(2,false)
		step(roundi(.84*hz),hz)
		check(g.queued_cut.get("charged",false) and g.queued_cut.finish and g.queued_cut.damage==558,"fast LLR at "+str(hz))
		check(g.hold_time<0 and g.pending_attack.is_empty() and g.swing_reach==276,"no duplicate R")
		g.projectile("heavy",g.pos+Vector2(160,0),Vector2.ZERO,130)
		step(roundi(.32*hz),hz)
		check(g.shots.all(func(s): return s.kind=="scarlet"),"clear heavy shell")
	start()
	tap(1)
	step(24)
	tap(1)
	step(27)
	tap(2)
	check(g.queued_cut.get("charged",false) and g.hold_time<0,"press triggers without release")
	tap(2,false)
	check(g.pending_attack.is_empty(),"release ignored")
	start()
	tap(1)
	step(24)
	tap(1)
	step(60)
	tap(2)
	check(g.hold_time==0,"expired LL requires hold")
	tap(2,false)
	check(not g.queued_cut.charged and g.queued_cut.damage==238,"ordinary R")
	start()
	g.kit.equip(3)
	tap(1)
	tap(1)
	tap(2)
	key(KEY_X)
	step(60)
	check(g.pending_attack.is_empty() and not g.chain and not g.shots,"toggle cancels buffer")
	start()
	g.kit.equip(3)
	g.melee=false
	tap(1)
	step(15)
	tap(1)
	step(15)
	tap(2)
	tap(2,false)
	check(g.shots.size()==5 and g.shots.back().kind=="bolt","ranged fan")
	start()
	g.held=true
	step(1)
	check(not g.cd("riposte"),"empty guard")
	g.hurt(40)
	check(g.cd("riposte")==g.COUNTER_TIME,"normal block")
	tap(1)
	g.held=false
	step(1)
	check(is_equal_approx(g.queued_cut.damage,132*1.4) and not g.cd("riposte"),"buffer after guard release")
	step(24)
	tap(1)
	check(g.queued_cut.damage==132,"single-use block")
	start()
	g.held=true
	key(KEY_E)
	step(1)
	g.hurt(55)
	g.held=false
	step(1)
	g.kit.equip(3)
	g.melee=false
	g.evade(Vector2.UP)
	tap(1)
	var base=174*g.Kit.GUN_DAMAGE[3]
	check(is_equal_approx(g.shots.back().damage,base*1.85),"parry plus slip")
	step(16)
	tap(1)
	check(is_equal_approx(g.shots.back().damage,base*1.2),"second boosted shot")
	step(63)
	tap(1)
	check(is_equal_approx(g.shots.back().damage,base),"expired slip")
	start()
	g.energy=0
	g.evade(Vector2.RIGHT)
	check(g.cd("slip") and g.energy==0,"zero energy evade")
	g.energy=90
	g.evade(Vector2.RIGHT)
	g.hurt(50)
	check(g.cd("slip")==g.PERFECT_SLIP and g.energy>90,"perfect pass")
	step(72)
	tap(1)
	check(is_equal_approx(g.queued_cut.damage,132*1.2),"extended melee benefit")
	start()
	g.guarding=true
	g.hurt(40)
	step(123)
	tap(1)
	check(g.queued_cut.damage==132,"counter expired")
	start()
	g.guarding=true
	g.guard_time=4.
	g.hurt(40)
	check(g.hp==g.MAX_HP-126 and g.cd("riposte"),"weakened guard")
	g.train(2)
	key(KEY_X)
	tap(1)
	tap(1)
	tap(2)
	tap(2,false)
	for i in 100: g._process(1./60)
	check(g.screen=="reward","LLR passes melee lesson")
	g.audio.reset_score()
	g.audio.muted=true
	await create_timer(.25).timeout
	g.free()
	await create_timer(.3).timeout
	print("CHAINS: ",checks," failures: ",failures)
	quit(int(failures>0))
