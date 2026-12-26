extends SceneTree
class Pilot extends "res://flight.gd":
	var stick=Vector2.ZERO
	var block=false
	func progress_path(): return "res://.godot/academy-test.cfg"
	func direction():
		return stick if lesson not in [3,5,6,7,8,10] else super()
	func guard_pressed(): return block and lesson==6

var g=Pilot.new()
var errors=0
var images=false

func _initialize(): call_deferred("run")
func check(value,what):
	if not value:
		push_error(what+"  lesson="+str(g.lesson)+"  screen="+g.screen)
		errors+=1

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func button(which,on):
	var e=InputEventMouseButton.new()
	e.button_index=which
	e.pressed=on
	g._input(e)

func step(n):
	for i in n: g._process(1.0/60)

func snap(name):
	if not images: return
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/lesson_"+name+".png")

func run():
	images=DisplayServer.get_name()!="headless"
	seed(99)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.audio.muted=true
	g.checkpoint=0
	await process_frame
	await snap("start")
	press(KEY_ENTER)
	press(KEY_2)
	check(g.kit.form==0,"early form locked")
	await snap("00")
	press(KEY_TAB)
	step(8)
	check(g.screen=="pause" and g.elapsed==0,"pause")
	press(KEY_TAB)
	for i in g.LESSONS.size():
		check(g.lesson==i,"start step "+str(i))
		if errors: break
		match i:
			0:
				for point in g.GATES:
					for j in 150:
						if g.pos.distance_to(point)<49: break
						g.stick=(point-g.pos).normalized()
						step(1)
				g.stick=Vector2.ZERO
			1:
				g.stick=Vector2.UP
				step(18)
				g.stick=Vector2.ZERO
				for j in 3:
					button(1,true)
					step(16)
				step(50)
			2:
				press(KEY_X)
				button(2,true)
				step(38)
				button(2,false)
				step(50)
			3:
				press(KEY_Q)
				press(KEY_2)
				check(g.kit.form==0,"incorrect wheel choice")
				press(KEY_1)
				step(60)
			4:
				step(188)
				check(g.successes==0 and g.screen=="fight","standing still cannot pass")
				for j in 2:
					for k in 200:
						if g.locked_y: break
						step(1)
					g.stick=Vector2.DOWN if j==0 else Vector2.UP
					step(18)
					g.stick=Vector2.ZERO
					step(146)
			5:
				step(170)
				check(g.screen=="fight","missed dash")
				for j in 250:
					if g.shots and g.shots[0].p.x<473: break
					step(1)
				await snap("05")
				press(KEY_SPACE)
				step(40)
			6:
				step(181)
				g.block=true
				step(28)
				g.block=false
			7:
				press(KEY_1)
				step(11)
				await snap("07")
				press(KEY_4)
				step(64)
			8:
				step(320)
				press(KEY_1)
				step(12)
				check(g.menu=="search" and g.choices==[3],"correct search")
				if errors: break
				g.select_item(3)
				step(12)
				await snap("08")
				press(KEY_1)
				step(3)
			9:
				press(KEY_Q)
				press(KEY_2)
				press(KEY_4)
				step(65)
				button(1,true)
				step(26)
			10:
				press(KEY_G)
				step(3)
				check(g.menu=="recover_form" and g.choices==[1],"recover")
				g.select_item(1)
				step(2)
				button(1,true)
				step(63)
				check(g.successes==2,"blue mark")
				press(KEY_Q)
				press(KEY_4)
				step(24)
				button(1,true)
				step(65)
			11:
				press(KEY_Q)
				press(KEY_1)
				step(16)
				press(KEY_3)
				step(12)
				await snap("11")
				for j in 18:
					if g.screen=="reward": break
					button(1,true)
					step(22)
		check(g.screen=="reward" and g.checkpoint==i+1,"reward "+str(i))
		if errors: break
		if i==3:
			press(KEY_ESCAPE)
			press(KEY_B)
			await snap("collection")
			press(KEY_B)
		if i==11: await snap("reward")
		press(KEY_ENTER)
	check(g.screen=="fight" and g.lesson==-1 and g.arena==g.Arena.SWARM and g.mobs.size()==g.WAVES[0] and g.kit.valid(g.counts),"real deck and first wave")
	var other=Pilot.new()
	root.add_child(other)
	check(other.checkpoint==12 and other.unlocked(12).size()==13,"persisted")
	other.free()
	g.prepare()
	press(KEY_T)
	step(1)
	check(g.lesson==0 and g.checkpoint==12,"replay")
	print("TRAINING failures: ",errors)
	quit(int(errors>0))

