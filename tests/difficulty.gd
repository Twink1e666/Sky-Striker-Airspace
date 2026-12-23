extends "res://tests/campaign.gd"

class LevelPilot extends StoryPilot:
	func progress_path(): return "res://.godot/levels.cfg"

func reload_game():
	g.free()
	g=LevelPilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.checkpoint=12
	g.show_intros=false

func migration():
	var old=ConfigFile.new()
	old.set_value("records","clears",1)
	old.set_value("records","wins",3)
	old.set_value("records","best",{"0":13.4})
	check(old.save("res://.godot/levels_story.cfg")==OK,"legacy fixture")
	reload_game()
	check(not g.easy_mode and g.logbook.wins==3 and g.trophy_count()==1,"existing saves default to hard")
	g.start_route(2,"duel")
	g.gate_time=0.
	check(g.enemy_damage(g.LOW)==308 and g.boss_tempo()==1.,"original boss damage and tempo")
	g.strike(100,0,true)
	check(g.boss_hp==g.BOSS_HP-85,"hard keeps Raye's 0.85 matchup")
	g.prepare()
	click(g.DIFFICULTY_BUTTON.get_center())
	check(g.easy_mode and g.unlocked_stage==1 and not g.logbook.wins and not g.logbook.best,"separate medals, shared chapters")
	click(g.MISSION.get_center())
	check(g.screen=="records" and g.view_easy,"starts on active record")
	click(g.RECORD_TABS[0].get_center())
	check(not g.view_easy and g.easy_mode and g.trophy_count(g.records[0])==1,"viewing another record does not switch difficulty")
	key(KEY_RIGHT)
	check(g.view_easy,"keyboard tabs")
	key(KEY_ESCAPE)
	g.start_route(1,"story")
	check(not g.easy_boss() and g.enemy_damage(g.LOW)==250,"story drones use standard balance")
	g.start_target()
	check(g.easy_boss(),"story boss uses selected difficulty")
	kill()
	reload_game()
	check(g.easy_mode and g.unlocked_stage==2,"reload keeps option and combines unlocks")
	check(g.logbook.clears==2 and g.logbook.flawless==2 and g.logbook.wins==1 and g.trophy_count()==2,"easy victory persisted")
	check(g.records[0].best=={"0":13.4} and g.records[0].wins==3 and g.records[0].clears==1,"hard record untouched")
	check(g.logbook.best.has("1") and not g.logbook.best.has("0"),"independent times")

func encounters():
	for i in 7:
		g.start_route(i,"duel")
		g.gate_time=0.
		check(g.boss_tempo()==(1. if i==0 else .85),"cadence %d"%i)
		check(g.enemy_damage(g.HIGH)==(570 if i==0 else 399),"damage %d"%i)
		check(g.incoming_multiplier()==(1. if i==0 else 1.2),"defense %d"%i)
		check(g.enemy_damage(g.LOW,{"role":"fan"})==250,"escort %d"%i)
		if i==5:
			g.hit_unit(g.partner,100)
			check(g.partner.hp==g.WING_HP-120 and g.enemy_damage(g.LOW,g.partner)==175,"second pilot")
		if i==6:
			var node=g.core_seals[0]
			g.strike(5000,10,true)
			g.hit_unit(node,100)
			check(node.hp==node.max_hp-120 and g.boss_hp==g.ACE_HP[6],"protected reactor and destructible energy drone")
	g.start_route(2,"rush")
	g.gate_time=0.
	g.strike(100,0,true)
	check(g.boss_hp==g.BOSS_HP-102 and g.enemy_damage(g.MID)==289,"rush uses selected difficulty")
	g.next_attack=5.
	g.pos=Vector2(942,318)
	g.stick=Vector2.RIGHT
	step(92)
	check(g.pos.x==1389. and is_equal_approx(g.next_attack,5.-92.*.85/60.),"HAMP right edge and slower attack clock")
	g.start_columns()
	check(g.columns[0].locked and g.columns[0].x==g.pos.x,"column can lock the right edge")
	g.prepare()
	g.start_lab(2)
	check(not g.easy_boss() and g.enemy_damage(g.HIGH)==570,"training independent of difficulty")

func ballistics():
	for kind in ["shot","laser","bolt","gauntlet","scarlet","wave","tide","flare","heatwave","return","fire","shark","cluster","seek","anchor"]:
		for enhanced in [true,false]:
			g.ranged_shot(kind,g.pos,Vector2.RIGHT*800.,100.,enhanced)
			var tracked=kind in ["seek","anchor"] or (enhanced and kind in ["bolt","laser"])
			check(g.shots.back().damage==(100 if tracked else 200),"projectile "+kind+" "+str(enhanced))
			if kind=="cluster": check(g.shots.back().fragment==17.,"split keeps homing damage")
	g.prepare()
	click(g.DIFFICULTY_BUTTON.get_center())
	reload_game()
	check(not g.easy_mode and g.logbook.wins==3 and g.records[1].wins==1,"switch back and reload")

func run():
	seed(732)
	migration()
	encounters()
	ballistics()
	g.free()
	print("DIFFICULTY ",checks," failures ",failures)
	quit(int(failures>0))
