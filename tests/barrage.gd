extends SceneTree
class Pilot extends "res://flight.gd":
	func direction(): return Vector2.ZERO
	func guard_pressed(): return false
	func progress_path(): return "res://.godot/barrage-test.cfg"

var g=Pilot.new()
var failures=0
var checks=0
func _initialize(): run.call_deferred()
func expect(ok,desc):
	checks+=1
	if not ok:
		push_error(desc)
		failures+=1

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)

func start(f=0):
	g.launch()
	if f: g.change_form(f)
	g.timers.clear()

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.audio.muted=true
	seed(707)
	for f in 5:
		start(f)
		expect(g.hp==1500,"spawn")
		for damage in [150,250,400]:
			for state in 3:
				g.hp=1500
				g.guard_time=0.
				g.energy=100
				g.timers.clear()
				g.guarding=state>0
				g.timers.parry=.1 if state==2 else 0.
				g.hurt(damage)
				var loss=damage+100 if not state else 0
				expect(g.hp==1500-loss,"guard / form %d, hit %d, state %d"%[f,damage,state])
		g.guarding=false
		g.timers.clear()
		g.evade(Vector2.UP)
		var period=.9 if f==1 else 1.5
		expect(g.cd("dash_cd")==period,"dash time")
		g.simulate(.01)
		g.evade(Vector2.DOWN)
		expect(g.dash_dir==Vector2.UP,"cooldown enforced")
	start(1)
	g.evade(Vector2.UP)
	g.kit.tick(1.81)
	g.change_form(4)
	expect(g.cd("dash_cd")==.9,"swapping cannot reset dash")
	g.hp=800
	g.kit.hand=[8,7,1]
	g.cast(0)
	g.cast(1)
	expect(g.hp==1100,"consecutive spell heals")
	g.cast(3)
	g.cast(3)
	expect(g.hp==1250,"one mount heal despite repeated input")
	g.timers.tether=1
	g.cast(3)
	expect(g.hp==1250,"tether is not a second cast")
	g.hp=1490
	g.cast(2)
	expect(g.hp==1500,"health cap")
	start(4)
	g.hp=500
	g.energy=0
	g.cast(3)
	expect(g.hp==500,"rejected cast")
	start(3)
	g.guarding=true
	g.hurt(150)
	g.guarding=false
	expect(g.reservoir==1,"stored block")
	g.kit.tick(1.81)
	g.change_form(2)
	expect(g.route_name=="蒸汽爆破" and g.reservoir==0,"pair")
	while g.menu: g.cancel_menu()
	g.kit.tick(1.81)
	key(KEY_Q)
	key(KEY_0)
	expect(g.kit.form==0 and g.queued_cut.heavy,"manual release")
	g.kit.tick(17.)
	expect(g.kit.stock==g.Kit.STOCK and g.kit.valid(g.counts),"passive repair conserves stock")
	for old in range(1,5):
		for f in range(1,5):
			if f==old: continue
			start(old)
			g.kit.tick(1.81)
			g.change_form(f)
			expect(g.route_name==g.ROUTES[old][f] and g.kit.valid(g.counts),"pair %d to %d"%[old,f])
	start()
	for i in 12: g.kit.grave.append(g.kit.deck.pop_back())
	key(KEY_B)
	expect(g.kit.grave.size()==6 and g.shots.size()==5 and g.kit.valid(g.counts),"grave burst")
	start()
	g.energy=40
	g.pellet(g.pos+Vector2(-10,15),Vector2.RIGHT,300)
	for i in 8: g.update_shots(1./60)
	expect(g.graze==1 and g.energy==40 and g.hp==1500,"graze once")
	for w in g.WAVES.size():
		start()
		g.mobs.clear()
		g.wave_index=w
		g.spawn_wave()
		var peak=0
		for frame in 360:
			g.simulate(1./60)
			peak=maxi(peak,g.shots.size())
		print("wave ",w+1," peak=",peak," idle hp=",g.hp)
		expect(peak>35 and peak<300,"pattern density")
	start()
	g.enter_zeke()
	g.z_intro=0
	g.boss_hp=13000
	g.simulate(.02)
	expect(g.mobs.size()==2,"two separate targets")
	g.projectile("anchor",g.mobs[0].p,Vector2.LEFT*100,25,true)
	g.update_shots(.01)
	expect(g.mobs[0].ally==6,"commandeer")
	g.mobs[1].hp=0
	g.pods_step(.01)
	expect(g.mobs.size()==1 and g.stagger>0,"destroy turret")
	var actions={}
	for i in 90:
		var action=g.choose_move(610)
		actions[action]=true
		g.z_last=action
	expect(actions.size()>=4,"varied long-range behavior")
	g.timers.clear()
	g.pos=Vector2(502,378)
	g.boss=Vector2(937,378)
	g.z_lasers=[Vector2.LEFT]
	g.guarding=true
	g.guard_time=1.5
	g.hp=1500
	g.zeke_step(.01,true)
	g.timers.inv=0
	g.zeke_step(.01,false)
	expect(g.hp==1215,"one beam is one hit")
	print("BARRAGE: ",checks," failures: ",failures)
	g.free()
	quit(int(failures>0))
