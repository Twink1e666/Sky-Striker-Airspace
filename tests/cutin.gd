extends SceneTree

class Preview extends "res://flight.gd":
	func progress_path(): return "res://.godot/cutin-test.cfg"

func _initialize():
	run.call_deferred()

func run():
	var g=Preview.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	assert(g.Kit.FORMS==["零衣","飒天","燎里","雫空","魁奈"])
	assert(g.DEPLOY_RIG.get_size()==Vector2(3456,2880))
	var visual=DisplayServer.get_name()!="headless"
	var samples=[0,3,6,9,14,19,26,30,33,35]
	for form in [2,3]:
		var grid=Image.create(1152,1620,false,Image.FORMAT_RGB8) if visual else null
		g.preview_form=form
		for i in 36:
			g.cutin_left=g.INTRO_LENGTH-.07-(i+.5)/27.
			g.queue_redraw()
			if visual: await RenderingServer.frame_post_draw
			else:
				await process_frame
				await process_frame
			assert(g.material.get_shader_parameter("deploy_frame")==i)
			if visual and i in samples:
				var current=root.get_texture().get_image()
				current.convert(Image.FORMAT_RGB8)
				current.resize(576,324,Image.INTERPOLATE_LANCZOS)
				var j=samples.find(i)
				grid.blit_rect(current,Rect2i(0,0,576,324),Vector2i(j%2*576,floori(j/2.)*324))
		if visual: grid.save_png("res://build/cutin-qa-%d.png"%form)
	print("Cut-ins checked: 72 cells")
	g.free()
	quit()
