extends SceneTree
class Pilot extends "res://flight.gd":
	var stick=Vector2.ZERO
	var hold=false
	func guard_pressed(): return hold
	func direction(): return stick

var g=Pilot.new()
var failures=0
func _initialize():
	call_deferred("run")

func duel(style,seed_id,hz=60):
	seed(seed_id)
	g.launch_hamp()
	g.change_form(1)
	g.hold=style=="guard"
	var relay=style=="relay"
	var skill=g.hold or relay or style=="solo"
	var dt=1.0/hz
	var wait=0.0
	var card=1.2
	var swap=1.0
	var duration=180 if style!="relay" else 240
	g.stick=Vector2.ZERO
	for frame in duration*hz:
		if g.screen!="fight": break
		g.cursor_at=g.boss
		while g.menu:
			if g.menu=="recover_form" and g.choices.has(g.mode+1): g.select_item(g.mode+1)
			elif g.menu=="search" and g.choices.has(4): g.select_item(4)
			else: g.select_item(g.choices[0])
		if frame%30==0 and not g.kit.valid(g.counts): failures+=1; break
		if wait<=0:
			wait=0.15
			if relay and g.t>=swap:
				var target=g.mode+1
				if g.cd("broken")>0.9 or g.stagger>g.BREAK_LIMIT-100: target=2
				if g.hp<630 and g.kit.form!=4 and not g.cd("broken") and g.mode!=1: target=4
				if g.kit.blocked(target)!="":
					for f in [2,4,3,1]:
						if g.kit.blocked(f)=="": target=f; break
				if g.kit.blocked(target)=="":
					g.change_form(target)
					swap=g.t+8
			if skill and not g.menu:
				if (g.supply>=100 or g.kit.grave.size()>=12) and g.cd("restock")==0: g.resupply()
				elif g.t>=card:
					var slot=g.kit.hand.find_custom(func(id):return id>=0 and (id!=7 or g.shield==0) and (id!=6 or g.kit.used.max() or g.unique_list(g.kit.grave,6)) and (id!=0 or g.unique_list(g.kit.deck,0)) and (id<10 or not g.cd(["base","work","field"][id-10])) and (id!=3 or g.cd("windup")>0))
					if slot<0: slot=g.kit.hand.find(3)
					if slot>=0:
						g.cast(slot)
						card=g.t+(2.1 if g.link<3 else 6.2)
				if not g.menu and (g.kit.form!=3 or g.cd("windup")): g.cast(3)
			if style not in ["guard","hold"]:
				var y=g.boss.y
				var x=375
				g.melee=relay and (g.kit.form!=1 or g.cd("broken")>0 or g.mode==1)
				if g.close_combat(): x=951
				if g.cd("pulse")>0:
					x=565
					if g.cd("pulse")<0.5 and g.pos.distance_to(g.boss)<354: g.evade(Vector2.LEFT)
				if g.cd("windup") or g.cd("beam"): y=g.aim_y+(-110 if g.aim_y>410 else 110)
				elif g.cd("rush_warn") or g.cd("rush"): y=g.rush_y+(-128 if g.rush_y>410 else 128)
				else:
					for s in g.shots:
						if not s.hostile: continue
						var delta=g.pos-s.p
						var soon=delta.dot(s.v)/maxf(s.v.length_squared(),1)
						if soon>0 and soon<0.36 and (delta-s.v*soon).length()<46:
							y=g.pos.y+(-108 if g.pos.y>g.boss.y else 108)
							if soon<0.135: g.evade(Vector2.UP if g.pos.y>410 else Vector2.DOWN)
							break
				g.stick=Vector2(signf(x-g.pos.x) if absf(x-g.pos.x)>38 else 0,signf(y-g.pos.y) if absf(y-g.pos.y)>34 else 0).normalized()
		wait-=dt
		if not g.hold: g.attack(false,false)
		g.simulate(dt)
	print("%s-%d %s %.1fs hp%d revived%d boss%.1f%% swaps%d hands%d recycle%d/%d breaks%d peak%d damage %d/%d/%d/%d"%[style,seed_id,g.screen,g.t,g.hp,int(g.revived),100*g.boss_hp/g.BOSS_HP,g.summary.swaps,g.summary.hands,g.summary.recover,g.summary.arms,g.summary.breaks,g.summary.peak,g.summary.gun,g.summary.melee,g.summary.spell,g.summary.switch])
	return g.screen=="win"

func run():
	root.add_child(g)
	g.set_process(false)
	g.show_intros=false
	g.audio.muted=true
	var victories=0
	for style in ["hold","guard","gun","solo","relay"]:
		for n in ([37,53,71,99] if style in ["solo","relay"] else [37]):
			if duel(style,n):
				if style=="relay": victories+=1
				elif style!="solo": failures+=1
	if victories<2: failures+=1
	print("BALANCE failures: ",failures)
	quit(int(failures>0))
