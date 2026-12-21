extends SceneTree
# Vector holdout for the animated cut-ins. No footage is sampled here.
# Coordinates are in a 576 x 240 cell, one cell per source frame.
const SIZE=Vector2i(576,240)
var sheet=Image.create(3456,2880,false,Image.FORMAT_L8)
var offset=Vector2i.ZERO
var frame=0

func _initialize():
	for form in 2:
		for index in 36:
			frame=index
			offset=Vector2i(index%6,form*6+floori(index/6.))*SIZE
			if form==0: kagari()
			else: shizuku()
	var result=sheet.save_png("res://art/deploy/rig.png")
	quit(result)

# Scan-convert the union of the moving parts. Linear sampling softens the edge in game.
func polygon(points):
	var top=240
	var bottom=0
	for p in points:
		top=mini(top,floori(p.y))
		bottom=maxi(bottom,ceili(p.y))
	for y in range(maxi(top,0),mini(bottom,SIZE.y)):
		var spans=[]
		var a=points[-1]
		for b in points:
			if (a.y>y+.5)!=(b.y>y+.5):
				spans.append(roundi(lerpf(a.x,b.x,(y+.5-a.y)/(b.y-a.y))))
			a=b
		spans.sort()
		for j in range(0,spans.size(),2):
			if spans[j+1]>spans[j]:
				sheet.fill_rect(Rect2i(offset+Vector2i(spans[j],y),Vector2i(spans[j+1]-spans[j],1)),Color.WHITE)

func track(keys):
	var times=keys.keys()
	for i in range(1,times.size()):
		var t=times[i]
		if t<frame: continue
		var prev=times[i-1]
		var u=inverse_lerp(prev,t,frame)
		var result=[]
		var a=keys[prev]
		var b=keys[t]
		assert(a.size()==b.size())
		for j in range(0,a.size(),2):
			result.append(Vector2(a[j],a[j+1]).lerp(Vector2(b[j],b[j+1]),u))
		return result
	return []

func blade(origin,tip,width):
	var axis=tip-origin
	var n=axis.normalized().orthogonal()
	polygon([origin-n*4,origin+axis*.37-n*6,origin+axis*.47-n*width,
		origin+axis*.8-n*width,tip,origin+axis*.82+n*width,origin+axis*.43+n*width,
		origin+axis*.31+n*6,origin+n*4])

func kagari():
	# Chest, hand, waist and the roots of the wing blades.
	var pose=track({
		0:[230,136, 195,135, 166,236, 259,139, 322,178, 304,237],
		3:[232,135, 198,133, 165,236, 262,138, 324,174, 305,237],
		6:[251,132, 227,119, 160,232, 276,130, 348,164, 323,215],
		9:[265,136, 232,119, 158,231, 291,131, 366,177, 340,224],
		17:[264,131, 226,116, 146,230, 293,125, 364,171, 337,217],
		24:[260,126, 219,111, 137,226, 289,122, 360,168, 330,214],
		31:[255,126, 212,109, 126,223, 287,120, 355,164, 326,209],
		35:[254,126, 211,109, 122,224, 286,120, 355,164, 326,209]})
	var head=pose[0]
	var hand=pose[1]
	var tip=pose[2]
	var hub=pose[3]
	var hip=pose[4]
	var palm=pose[5]
	polygon([hand+Vector2(-8,-4),hand+Vector2(4,-9),head+Vector2(4,-20),hub+Vector2(17,-6),
		hub+Vector2(13,10),hip+Vector2(-19,4),hip+Vector2(6,38),hip+Vector2(-1,93),
		hip+Vector2(-97,93),palm+Vector2(-9,-11),head+Vector2(25,41),
		head+Vector2(-7,30),head+Vector2(-20,9),hand+Vector2(-5,9)])
	# The saber sweeps left while the hand moves right.
	var v=tip-hand
	var n=-v.normalized().orthogonal()
	var bow=lerpf(24.,30.,clampf((hand.x-tip.x-30.)/55.,0.,1.))
	polygon([hand+n*4,hand+v*.32+n*bow*.81,hand+v*.49+n*bow,
		hand+v*.64+n*bow*.87,tip+n*2,tip-n*2,
		hand+v*.6+n*1,hand+v*.29-n*3,hand-n*5])
	var tips=track({
		0:[178,68,216,20,321,16,409,58,420,159,383,244,178,203,153,153],
		3:[172,70,210,14,319,4,409,42,431,143,404,241,180,214,153,158],
		6:[179,70,206,8,328,-5,433,26,464,127,438,230,207,214,177,166],
		9:[195,79,221,22,332,-9,441,5,479,111,462,213,230,226,192,175],
		17:[192,74,218,4,332,-22,440,3,483,110,464,219,225,225,186,173],
		25:[186,68,215,-8,332,-28,442,-2,485,110,465,221,217,226,179,171],
		35:[176,60,212,-17,332,-32,448,-6,491,110,469,226,209,226,168,171]})
	for i in 8:
		blade(hub if i in [2,3,4,5] else head,tips[i],[5,7,9,11,11,10,5,5][i])

func shizuku():
	# The two floating shield plates move independently of the pilot.
	polygon(track({
		0:[94,119,110,94,163,43,172,31,214,32,234,45,219,70,224,91,200,119,151,123,127,140,105,132],
		4:[89,110,104,82,154,33,170,15,208,10,238,26,226,52,231,74,201,107,150,111,120,129,99,121],
		9:[96,105,111,78,164,22,181,3,222,0,251,14,238,40,241,64,207,96,159,103,126,121,105,114],
		17:[99,93,114,66,164,17,185,-6,232,-10,259,6,245,32,249,53,215,85,161,93,132,116,111,106],
		25:[96,89,111,63,162,13,185,-11,235,-15,262,2,248,28,252,46,217,80,160,89,130,111,106,101],
		35:[92,81,106,58,157,5,183,-19,236,-24,265,-6,248,22,252,39,219,74,158,83,129,106,103,96]}))
	polygon(track({
		0:[310,88,341,79,356,101,368,106,388,144,388,167,388,200,365,201,339,177,313,147],
		5:[310,75,346,67,360,87,374,92,398,131,398,157,398,192,371,197,349,172,319,143],
		10:[320,63,356,56,373,79,386,84,412,122,410,150,411,187,384,191,353,161,324,142],
		17:[330,58,363,50,383,77,396,81,419,119,420,145,419,184,394,188,368,164,331,141],
		35:[330,44,370,35,389,61,406,67,431,108,435,131,434,174,410,180,379,154,330,134]}))
	polygon(track({
		0:[133,242,154,192,171,168,194,165,209,139,222,68,231,67,247,125,257,106,270,102,283,110,303,81,311,81,309,126,323,143,355,133,386,159,333,194,356,204,383,243],
		5:[117,242,139,188,161,157,189,148,216,128,236,53,247,53,250,119,260,98,272,94,287,101,305,73,315,73,317,121,330,143,363,131,397,151,340,190,362,201,389,243],
		10:[102,242,130,187,155,145,179,142,218,115,264,45,276,45,271,96,276,89,287,89,299,94,315,75,328,70,324,122,341,143,374,129,414,141,345,188,369,205,391,243],
		17:[98,242,126,181,152,140,181,135,218,105,278,43,288,44,277,91,282,87,295,86,309,89,326,70,333,65,331,120,349,140,382,129,420,135,353,187,375,205,391,243],
		35:[72,242,108,191,134,150,178,121,217,107,277,28,286,29,276,81,282,74,298,77,311,85,325,66,334,54,337,110,353,140,384,128,432,113,355,187,376,211,398,243]}))
