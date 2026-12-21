extends SceneTree
# A deterministic visual regression reel. Does not write to training progress.
class Demo extends "res://flight.gd":
	var block=false
	func guard_pressed(): return block
	func direction(): return Vector2.ZERO
	func pause_flight(): pass
	func progress_path(): return "res://.godot/demo.cfg"

var g=Demo.new()
var movie=false

func _initialize(): run.call_deferred()

func frames(n):
	for i in n:
		g._process(1./60)
		if movie: await RenderingServer.frame_post_draw

func snap(id):
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+id+".png")

func button(index,pressed=true):
	var e=InputEventMouseButton.new()
	e.pressed=pressed
	e.button_index=index
	g._input(e)

func run():
	movie=OS.get_cmdline_user_args().has("movie")
	seed(247)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.checkpoint=7
	await process_frame
	await frames(72)
	await snap("home")
	g.drawer=true
	g.audio.cue("select")
	await frames(65)
	await snap("settings")
	g.drawer=false
	await frames(18)
	for f in [1,4]:
		if not movie:
			g.preview_deploy(f)
			await frames(37)
			await snap("armor"+str(f))
			await frames(60)
	g.begin()
	g.next_attack=12
	g.pos=Vector2(721,410)
	g.mode=1
	g.mode_time=15
	g.timers.note=0
	g.change_form(3)
	await frames(14)
	await snap("water-in")
	await frames(28)
	await snap("water")
	await frames(52)
	await frames(22)
	g.block=true
	g.timers.parry=.22
	g.guarding=true
	g.hurt(90)
	await frames(11)
	g.block=false
	await frames(12)
	await snap("counter")
	button(1)
	await frames(24)
	g.evade(Vector2.RIGHT)
	await frames(12)
	button(1)
	await frames(7)
	await snap("slip")
	await frames(24)
	g.kit.unlock()
	g.change_form(2)
	await frames(23)
	await snap("fire-in")
	await frames(20)
	await snap("fire")
	await frames(25)
	await snap("fire-out")
	await frames(28)
	while g.menu: g.cancel_menu()
	await frames(16)
	button(1)
	await frames(18)
	button(1)
	await frames(19)
	await snap("ll")
	button(2)
	button(2,false)
	await frames(34)
	await snap("llr")
	await frames(44)
	g.audio.reset_score()
	g.audio.muted=true
	g.free()
	await create_timer(.15).timeout
	quit()
