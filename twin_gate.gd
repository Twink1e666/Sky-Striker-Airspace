extends RefCounted

const ART=preload("res://art/twins/secret.png")
const SUBMIT=Rect2(445,501,550,82)
const EXIT=Rect2(15,14,66,57)
const CYAN=Color("52eeff")
const ROSE=Color("ff2595")
const WHITE=Color.WHITE
const LIMIT=18

var ui
var symbols
var field:LineEdit
var step=0.
var rejected=-1.
var panel=StyleBoxFlat.new()
var frame=StyleBoxFlat.new()
var button=StyleBoxFlat.new()

func _init(channel):
	ui=channel.ui
	symbols=channel.script_font
	panel.bg_color=Color("eae0e883")
	panel.set_corner_radius_all(42)
	panel.shadow_color=Color("020017c0")
	panel.shadow_size=12
	panel.shadow_offset=Vector2(3,8)
	frame.bg_color=WHITE
	frame.set_corner_radius_all(12)
	button.set_corner_radius_all(10)
	button.shadow_size=5
	button.shadow_color=Color("190218cc")
	button.shadow_offset=Vector2(0,5)

func enter():
	if field==null:
		# Native IME, keyboard selection and hit testing. Render the mask separately.
		field=LineEdit.new()
		field.name="TwinPassphrase"
		field.secret=true
		field.secret_character="*"
		field.max_length=LIMIT
		field.context_menu_enabled=false
		field.drag_and_drop_selection_enabled=false
		field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_PASSWORD
		field.alignment=HORIZONTAL_ALIGNMENT_CENTER
		var font=SystemFont.new()
		font.font_names=PackedStringArray(["Consolas","Courier New","monospace"])
		var size=roundi(26./font.get_string_size("*",HORIZONTAL_ALIGNMENT_LEFT,-1,48).x*48)
		step=font.get_string_size("*",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		field.add_theme_font_override("font",font)
		field.add_theme_font_size_override("font_size",size)
		for key in ["font_color","font_selected_color","selection_color","caret_color"]:
			field.add_theme_color_override(key,Color.TRANSPARENT)
		for key in ["normal","focus"]:
			field.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		field.position=Vector2(452,367)
		field.size=Vector2(536,74)
		ui.add_child(field)
		field.text_submitted.connect(func(_unused): submit())
	rejected=-1.
	field.show()
	field.grab_focus()

func leave():
	if field and field.visible:
		field.release_focus()
		field.clear()
		field.hide()

func target(p):
	if EXIT.has_point(p): return "previous"
	if SUBMIT.has_point(p): return "submit"
	return ""

func submit():
	if field==null or not field.visible: return
	var code=field.text.strip_edges().to_upper()
	if code in ["LABRYNTH","SILVER CASTLE","SILVER"] and ui.has_method("open_castle"):
		leave()
		ui.open_castle()
		return
	if code in ["TEARLAMENTS","TEAR","CRYME"] and ui.has_method("open_pearl"):
		leave()
		ui.open_pearl()
		return
	if code=="MALICE" and ui.has_method("open_malice"):
		leave()
		ui.open_malice()
		return
	rejected=ui.real_t
	field.clear()
	field.grab_focus()

func lock(at,c):
	ui.ring(at-Vector2(0,6),8,c,4,PI,TAU)
	ui.draw_rect(Rect2(at-Vector2(13,6),Vector2(26,18)),c)
	ui.disc(at+Vector2(0,2),3,Color("1e0a30"))
	ui.ln(at.x,at.y+2,at.x,at.y+8,Color("1e0a30"),2)

func mask(at,c):
	for i in 3:
		var axis=Vector2.UP.rotated(i*PI/3.+.2)
		var normal=axis.orthogonal()
		var a=at+axis*11
		var b=at-axis*11
		ui.draw_colored_polygon(PackedVector2Array([a-normal*3,a+normal*3,at+normal*1.3,b+normal*3,b-normal*3,at-normal*1.3]),c)

func draw(p):
	ui.draw_texture_rect(ART,Rect2(0,0,1440,810),false)
	var elapsed=ui.real_t-rejected
	var bad=elapsed<.84
	var shake=sin(elapsed*71.)*9.*maxf(0,1.-elapsed/.36)
	var hot=SUBMIT.has_point(p)
	ui.draw_style_box(panel,Rect2(388,264,664,366))
	symbols.write(720,326,"口令句",27,Color("150924"),true)
	var border=Color("ff80ae") if bad else WHITE
	frame.bg_color=border
	ui.draw_style_box(frame,Rect2(433+shake,345,574,116))
	ui.box(446+shake,360,548,88,Color("09031a"))
	for i in 14:
		ui.box(446+shake,363+6*i,548,2,Color("49199e",.23+.18*sin(i*.8+ui.real_t*3.)))
	var count=field.text.length()
	var left=720.-count*step*.5+shake
	if bad and not count:
		lock(Vector2(720+shake,404),ROSE)
	else:
		for i in count:
			var at=Vector2(left+(i+.5)*step,404)
			if field.has_selection() and i>=field.get_selection_from_column() and i<field.get_selection_to_column():
				ui.box(at.x-step*.5,379,step,50,Color("684da499"))
			mask(at,ROSE if i%2==0 else CYAN)
		if not count:
			for i in 14: mask(Vector2(514+31*i,404),Color(ROSE if i%2==0 else CYAN,.36))
		if field.has_focus() and sin(ui.real_t*5.)>-.3:
			var cx=left+step*field.caret_column if count else 951.
			ui.ln(cx,383,cx,424,CYAN,3)
			ui.ln(cx-6,425,cx+6,425,CYAN,2)
	var base=SUBMIT
	if elapsed<.13: base.position.y+=4
	button.bg_color=Color("ffb5cb") if hot else Color("ef9bb6")
	ui.draw_style_box(button,base)
	for j in 40:
		var col=button.bg_color.lerp(Color("d61654") if hot else Color("b91646"),j/22.) if j<=22 else Color("c51647").lerp(Color("6b122e"),(j-22.)/18.)
		ui.box(base.position.x+1,base.position.y+1+j*2,base.size.x-2,2,col)
	symbols.write(720,base.position.y+55,"进入频道",37,WHITE,true)
	ui.disc(EXIT.get_center(),23,Color("10071ad9"))
	ui.arrow(48,42,-1,CYAN if EXIT.has_point(p) else WHITE)
