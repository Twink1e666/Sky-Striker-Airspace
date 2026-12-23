extends "res://academy.gd"
const INK = Color("0a192c")
const NAVY = Color("112842")
const ICE = Color("c6edff")
const MINT = Color("56f4cd")
const GOLD = Color("ffcf63")
const RED = Color("ff5263")
const WHITE = Color("f3fdff")
const SKY=preload("res://art/sky.png")
const PARTS=preload("res://art/payloads.png")
const FORMS=preload("res://art/modes.png")
const CORE=[Vector2(296,244),Vector2(890,254),Vector2(327,874),Vector2(895,874)]
var font=SystemFont.new()

func _ready():
	super()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","WenQuanYi Micro Hei","sans-serif"])
	font.font_weight=600
	material=ShaderMaterial.new()
	material.shader=preload("res://energy.gdshader")

# All four corners have distinct UVs so the shader follows the physical mesh.
func quad(points,id,c,left=0.0,right=1.0):
	var x=id*2.0
	var uv=PackedVector2Array([Vector2(x+left,0),Vector2(x+right,0),Vector2(x+right,1),Vector2(x+left,1)])
	draw_polygon(PackedVector2Array(points),PackedColorArray([c]),uv)

func plasma(id,at,w,h,c):
	if w<2 or h<2: return
	var a=Vector2(w*0.5,0)
	var b=Vector2(0,h*0.5)
	quad([at-a-b,at+a-b,at+a+b,at-a+b],id,c)

func part(id,p,w,tint=Color.WHITE):
	var size=Vector2.ONE*w
	var rect=Rect2(Vector2(id%4,floori(id/4.0))*362+Vector2(2,2),Vector2(358,358))
	if id==4: rect.size.x+=10
	if id==5: rect.position.x+=17; rect.size.x-=17
	if id==6: rect.position.x-=6; rect.size.x+=6
	draw_texture_rect_region(PARTS,Rect2(p-size*0.5,size),rect,tint)

func poly(coords,c):
	var points=PackedVector2Array()
	for i in range(0,coords.size(),2): points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,c)

func ln(x,y,x2,y2,c,w=1.0):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func box(x,y,w,h,c):
	if w>0 and h>0: draw_rect(Rect2(x,y,w,h),c)

func disc(p,r,c):
	draw_circle(p,r,c,true,-1,true)

func ring(p,r,c,w=1.0,start=0.0,end=TAU):
	draw_arc(p,r,start,end,64,c,w,true)

func halo(p,r,c):
	for i in range(5,0,-1):
		disc(p,r*i/5.0,Color(c,0.038+(5-i)*0.015))

func reset_view():
	draw_set_transform(Vector2.ZERO)

func landscape(now):
	draw_texture_rect(SKY,Rect2(-100-85*sin(now*0.043),-55,1650,927),false)
	box(-15,-15,1470,840,Color("05163830"))
	for i in 58:
		var x=fposmod(911*i-now*(82+(i%7)*131),1750)-150
		var y=fposmod(853.7*i,860)
		ln(x,y,x+19+i%6*14,y-1,Color("def5ff48"),1.0)
	for i in 6:
		var x=fposmod(i*493-now*95,2958)-810
		var y=744+sin(i*23)*53
		ln(x,y,x+342,y-14,Color("fffddd22"),3)
		ln(x-20,y+17,x+420,y+8,Color("fffddd1c"),7)

const ACE_SHEET=preload("res://art/ace_sheet.png")
const MOVES=preload("res://art/actions.png")
const HAMP=preload("res://art/hamp_unit.png")
# Hand-aligned atlas cells leave the original transparent gutters outside the draw region.
const FLIGHT_CELLS=[
	Rect2(4,4,509,497),Rect2(518,4,499,497),Rect2(1021,4,512,497),
	Rect2(4,516,516,498),Rect2(523,516,490,498),Rect2(1018,516,514,498)]
const ATTACK_CELLS=[
	Rect2(3,4,502,497),Rect2(511,4,508,497),Rect2(1024,4,512,497),
	Rect2(3,516,479,498),Rect2(490,516,527,498),Rect2(1056,638,466,237)]
const FLIGHT_PIVOTS=[Vector2(224,215),Vector2(699,225),Vector2(1251,237),Vector2(273,745),Vector2(782,731),Vector2(1230,733)]
const ATTACK_PIVOTS=[Vector2(283,245),Vector2(686,237),Vector2(1250,226),Vector2(246,741),Vector2(750,717)]

# The red chest plate is the pivot used by the combat hit box.
const HAMP_CORE=Vector2(496,378)

func draw_hamp(at,angle,zoom,tint):
	draw_set_transform(at,angle,Vector2.ONE*zoom)
	draw_texture(HAMP,-HAMP_CORE,tint)
	reset_view()

func thrust_wake(at,velocity,hue,width,factor):
	var amount=smoothstep(90.,930.,velocity.length())*factor
	if amount<.03: return
	draw_set_transform(at,velocity.angle()+PI)
	for side in [-1,1]:
		var tip=Vector2(97.,width*side)
		var ext=amount*(245.+19.*sin(t*32.+side))
		plasma(2,tip+Vector2(ext*.39,0),ext*1.58,62.,Color(hue,amount*.8))
		for i in 3:
			var root=tip+Vector2(0,10.*(i-1))
			draw_line(root,root+Vector2(ext*(1.-i*.18),side*(i-1)*9.),Color(hue,amount*.46),3.-i,true)
		plasma(4,tip,119,34,Color(WHITE,amount*.72))
	reset_view()

func chassis(id,angle,scale_factor,tint):
	if arena==Arena.HAMP:
		var zoom=scale_factor*.585
		if not cd("rush") and not cd("broken"):
			thrust_wake(boss,hamp_velocity,Color(MODE_COLOR[id]),79.,.9)
			if hamp_velocity.length()>500:
				draw_hamp(boss-hamp_velocity.limit_length(1000)*.047,angle,zoom,Color(1.,.4,.48,.165))
		if cd("rush"):
			for i in range(3,0,-1):
				var offset=Vector2(39*i*cos((1.-cd("rush")/.72)*PI),0)
				draw_hamp(boss+offset,angle,zoom,Color(1.,.35,.42,.22/i))
		draw_hamp(boss,angle,zoom,tint)
		var color=Color(MODE_COLOR[id])
		if not cd("broken"):
			for side in [-1,1]:
				var arc=t*1.7+side*PI*.5
				ring(boss,38+sin(t*4.)*3,color,2,arc,arc+1.36)
			if cd("windup"):
				var lock=1.-clampf(cd("windup")/1.35,0.,1.)
				for side in [-1,1]:
					var gun=boss+Vector2(-72.,side*54.).rotated(angle)
					draw_line(gun,boss,Color(color,.7),3.)
					plasma(4,gun,50+lock*112,51,color)
				ring(boss,111-89*lock,WHITE,2)
		return
	var src=Rect2(Vector2(id%2,floori(id/2.0))*627+Vector2(2,2),Vector2(623,623))
	draw_set_transform(boss,angle,Vector2.ONE*scale_factor)
	draw_texture_rect_region(FORMS,Rect2(src.position-CORE[id],src.size),src,tint)
	reset_view()

func collapse():
	var u=1-finale/1.24
	var p=boss+Vector2(0,128*u*u)
	if u<.73 and arena==Arena.HAMP:
		draw_hamp(p,-.45*u,.37-.08*u*u,Color(1.,.62,.48,1.-smoothstep(.45,.73,u)))
	elif u<0.73:
		var scale_factor=0.62-0.15*u*u
		var src=Rect2(Vector2(mode%2,floori(mode/2.0))*627+Vector2(2,2),Vector2(623,623))
		draw_set_transform(p+Vector2(4*sin(u*151),5*cos(u*163)),-0.45*u,Vector2.ONE*scale_factor)
		draw_texture_rect_region(FORMS,Rect2(src.position-CORE[mode],src.size),src,Color(1,0.7+sin(u*139)*0.27,0.52,1-smoothstep(0.45,0.73,u)))
		reset_view()
	for i in 17:
		var k=clampf((u-i*0.031)*3.7,0,1)
		if k>0 and k<1:
			var q=p+Vector2(131*sin(24.3*i),164*cos(i*6.74))
			plasma(5,q,270*k,269*k,Color("ff842f",1-k))
			plasma(4,q,188,190,Color("fff5ad",1-k))
	var phase_u=smoothstep(0.44,1.0,u)
	if phase_u>0:
		for i in 28:
			var d=Vector2.RIGHT.rotated(i*2.399)
			draw_set_transform(p+d*phase_u*(180+i*11),i+phase_u*7)
			part(4+mode,Vector2.ZERO,31+i%4*14,Color(1,0.57,0.26,1-phase_u))
		reset_view()
		plasma(5,p,1090*phase_u,980*phase_u,Color("ff5c15",1-phase_u))
		plasma(4,p,1120,790,Color("fff2cb",1-phase_u))
		box(0,0,1440,810,Color("ffdab0",0.24*(1-phase_u)))

func heavy_unit(now):
	if screen=="win":
		if finale>0: collapse()
		return
	var broken=cd("broken")>0
	var tint=Color(MODE_COLOR[mode])
	var morph=cd("transforming")/0.82
	var fold=sin(PI*morph)
	var dive=sin(PI*cd("rush")/0.72)
	var bank=0.035*sin(now*1.65)+0.46*dive-0.46*cd("recoil")-0.18*cd("beam")
	if arena==Arena.HAMP:
		if not dive and not broken: bank-=clampf(hamp_velocity.y/3900.,-.23,.23)
		bank+=.085*clampf((pos.y-boss.y)/225.,-1.,1.)-.12*cd("rush_warn")+.08*cd("salvo")
		if cd("battery") and not broken:
			bank+=.15*sin(cd("battery")*5.)-.19*cd("kickback")/.16
			for mark in shell_marks:
				var k=1.-minf(1.,mark.left/.94)
				var p=mark.at
				disc(p,96,Color(RED,.08+.22*k))
				ring(p,96,RED,2.)
				ring(p,96*(1.-k)+1,GOLD,3.)
				draw_dashed_line(p-Vector2(0,340),p,Color(GOLD,.45),2.,12.)
				if mark.left<.32:
					var tip=p-Vector2(0,mark.left*980)
					plasma(4,tip,63,120,GOLD)
					draw_line(tip,tip-Vector2(0,100),WHITE,4)
	if broken: bank=-0.19+sin(now*52)*0.009
	var zoom=[0.63,0.63,0.61,0.65][mode]*(1-0.28*fold)
	if not broken:
		for side in [-1,1]:
			draw_set_transform(boss+Vector2(135,side*62),PI+side*0.21)
			plasma(1,Vector2(-28,0),258+34*sin(now*32+side)+dive*245,52,tint)
		reset_view()
	if morph>0.5:
		chassis(prior_mode,bank+fold*0.3,zoom,Color.WHITE)
	else:
		chassis(mode,bank-fold*0.3,zoom,Color("aaa2b6") if broken else Color.WHITE)
	if fold>0: plasma(4,boss,825,680,Color(tint,fold))
	if not broken:
		if arena==Arena.HAMP and cd("battery"):
			var lift=sin(PI*cd("battery")/1.86)
			for side in [-1,1]:
				draw_set_transform(boss+Vector2(-30,side*(79+41*lift)),-.48*lift)
				part(4,Vector2(-82,0),216)
				plasma(4,Vector2(-163,0),95+cd("kickback")*580,74,GOLD)
			reset_view()
		var fire=cd("salvo")/0.40
		match mode:
			0:
				var phase_angle=1.0-minf(1,cd("rush_warn")/1.28)
				if cd("rush_warn") or cd("rush"):
					var swing=1.7*phase_angle-3.9*smoothstep(0,0.65,dive)
					draw_set_transform(boss+Vector2(-25,52),swing)
					part(4,Vector2(-103,0),264)
					plasma(4,Vector2(-191,62),198,135,tint)
			1:
				if plating>0:
					var off=sin(now*2.2)*12
					draw_set_transform(boss+Vector2(-115+off,18),0.06*sin(now*3))
					plasma(6,Vector2.ZERO,121,335,tint)
					for side in [-1,1]: part(5,Vector2(0,side*(76+off*0.4)),134)
			2:
				for side in [-1,1]:
					var at=boss+Vector2(-9+fire*31,side*130)
					draw_set_transform(at,(at-pos).angle())
					part(6,Vector2(-68,0),135)
					plasma(4,Vector2(-129,0),71+fire*106,55+fire*66,Color(tint,0.31+fire*0.68))
			3:
				for j in 3:
					var theta=now*1.34+j*TAU/3
					draw_set_transform(boss+Vector2(187*cos(theta),144*sin(theta)),0.35*sin(theta))
					part(7,Vector2.ZERO,75)
		reset_view()
	else:
		for j in 7:
			var u=fposmod(now*2.6+j*0.146,1.0)
			plasma(4,boss+Vector2(sin(j*62)*89,113*u),36,38,Color(GOLD,1-u))
	var charge=maxf(cd("windup"),cd("pulse"))
	plasma(4,boss,114+charge*125,96+charge*97,GOLD if broken else tint)
	if cd("flash")>0: plasma(4,boss,172,145,WHITE)

func drone(at,hostile=false):
	draw_set_transform(at,0,Vector2(-1 if hostile else 1,1))
	draw_texture_rect_region(MOVES,Rect2(-39,-14,56,28),ATTACK_CELLS[5],Color("ff9787") if hostile else WHITE)
	reset_view()
