extends SceneTree

class Pilot extends "res://training.gd":
	func progress_path(): return "res://.godot/armaments-test.cfg"
	func guard_pressed(): return false
	func direction(): return Vector2.ZERO

var g=Pilot.new()
var failures=0
var checks=0

func _initialize(): run.call_deferred()

func check(ok,detail):
	checks+=1
	if not ok:
		failures+=1
		push_error(detail)

func clear_lab(f=0):
	g.start_lab()
	g.fit(f)
	g.energy=g.MAX_EN
	g.kit.hand=[3,3,2]
	g.kit.grave.clear()
	g.cursor_at=g.pos+Vector2.RIGHT*500.
	g.mobs.clear()

func pellet(offset,v=Vector2.ZERO):
	g.projectile("orb",g.pos+offset,v,g.LOW)

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	g.immortal=false
	clear_lab()
	for x in [329,331,-120]: pellet(Vector2(x,0))
	g.projectile("heavy",g.pos+Vector2.RIGHT*50,Vector2.ZERO,250)
	g.projectile("shot",g.pos,Vector2.RIGHT,100)
	g.place(g.pos+Vector2(-215,0))
	g.place(g.pos+Vector2(90,0))
	g.mobs.back().ally=5.
	g.cast(0)
	check(g.shots.size()==4 and g.shots[0].p.x==g.pos.x+331,"front radius, rear and heavy shots")
	check(g.shots[-1].kind=="shot","friendly projectile preserved")
	check(g.mobs[0].stun==2 and not g.mobs[1].stun,"all-around EMP exempts allies")
	g.shots.clear()
	g.cursor_at=g.pos+Vector2.LEFT*150
	var origin=g.pos
	g.pos+=Vector2.UP*220
	g.projectile("orb",origin+Vector2.RIGHT*335,Vector2.LEFT*500,150)
	g.simulate(.03)
	check(not g.shots and g.jam_fields[0].p==origin,"fixed screen independent of aim and movement")
	g.screen="pause"
	var lifetime=g.jam_fields[0].life
	g._process(.04)
	check(g.jam_fields[0].life==lifetime,"pause freezes field")
	g.screen="fight"
	for i in 24: g.simulate(1./30.)
	check(not g.jam_fields,"normal screen expires")
	clear_lab(3)
	g.kit.grave=[1,2,4]
	g.place(g.pos+Vector2(425,0))
	g.projectile("rocket",g.pos-Vector2(200,0),Vector2.ZERO,250)
	g.cast(3)
	check(not g.shots and g.reservoir==1 and g.energy==1050,"water pulse and standard cost")
	check(g.mobs[0].stun==3 and g.jam_fields[0].r==440,"boosted reach and stun")
	g.cast(3)
	check(g.jam_fields.size()==1 and g.reservoir==1,"cooldown never replays the effect")
	for i in 60: g.simulate(1./60.)
	for x in [-240,-250,430]: pellet(Vector2(x,0))
	g.projectile("rocket",g.pos-Vector2(100,0),Vector2.ZERO,250)
	g.simulate(.01)
	check(g.shots.size()==2 and g.shots.back().kind=="rocket","sustained rear cover, heavy purge only once")
	for i in 16: g.simulate(1./60.)
	check(not g.jam_fields,"boosted screen expires")
	for hz in [30,60,144]:
		clear_lab()
		g.cast(0)
		pellet(Vector2.RIGHT*392,Vector2.LEFT*hz*500)
		g.simulate(1./hz)
		check(g.hp==1500 and not g.shots,"front crossing at %d Hz"%hz)
		pellet(Vector2.LEFT*24,Vector2.RIGHT*hz*60)
		g.simulate(1./hz)
		check(g.hp==1250,"rear impact precedes interception at %d Hz"%hz)
	clear_lab()
	g.cursor_at=g.pos+Vector2.UP*100
	g.cast(0)
	g.cursor_at=g.pos+Vector2.DOWN*100
	g.cast(1)
	pellet(Vector2.UP*230)
	pellet(Vector2.DOWN*230)
	g.simulate(.01)
	check(g.jam_fields.size()==2 and not g.shots,"overlapping fields keep independent headings")
	g.run_option(42)
	check(not g.jam_fields,"lab reset")
	for kind in [1,2]:
		g.start_lab(kind)
		g.kit.hand=[3,3,2]
		g.kit.grave=[1,2,4]
		g.timers.windup=.5
		g.cast(0)
		check(not g.cd("windup") and g.cd("immune")==12 and g.stagger==180,"boss interrupt %d"%kind)
		g.timers.windup=.7
		g.cast(1)
		check(g.cd("windup")==.7 and g.jam_fields.size()==2,"resistance applies only to the interrupt")
	clear_lab(1)
	g.cast(3)
	check(g.shots[0].get("vector_cast",false) and g.skill_id==4,"vector attack gets the diffuser")
	clear_lab(2)
	g.cast(3)
	g.cursor_at=g.pos+Vector2.LEFT*170
	for i in 39: g._process(1./60.)
	check(g.ignition_axis==Vector2.RIGHT and g.cd("blaze") and g.pierce,"windup keeps its heading and buff")
	check(g.effects.any(func(e):return e.kind=="ignition"),"release matches cleave cue")
	clear_lab(4)
	g.place(g.pos+Vector2(160,0))
	g.cast(3)
	for i in 10: g.simulate(.016)
	check(g.mobs[0].ally>0 and g.effects.any(func(e):return e.kind=="latch"),"grapple lock on takeover")
	g.start_lab(1)
	g.fit(4)
	g.pos=Vector2(160,380)
	g.boss=Vector2(1200,380)
	g.timers.tether=2.4
	g.anchor_slot=3
	var before=g.energy
	g.cast(3)
	check(g.cd("winch")>g.lunge/g.LUNGE_SPEED and g.energy==before,"reel follows full travel without second cost")
	for i in 16: g.simulate(1./60.)
	check(g.cd("winch") and g.lunge>0,"reel survives long pulls")
	for i in 22: g.simulate(1./60.)
	check(not g.cd("winch") and not g.lunge,"winch stows after arrival")
	clear_lab(1)
	g.cast(0)
	g.jam_fields[0].life=.005
	pellet(Vector2.RIGHT*395,Vector2.LEFT*4000)
	g.simulate(.025)
	check(g.shots.size()==1 and not g.jam_fields,"projectile entering after expiry in same frame survives")
	for frame in 6:
		var tip=(g.TIP[frame]-g.SABER_PIVOTS[frame])*.41
		check(g.ignition_tip(frame).is_equal_approx(tip),"blade trace anchored to frame %d"%frame)
	g.free()
	print("ARMAMENTS: ",checks," failures: ",failures)
	quit(1 if failures else 0)
