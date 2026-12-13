extends CanvasLayer
var game
var font=SystemFont.new()
var bold=SystemFont.new()
var control=Control.new()
var compass=Control.new()
var rt_control:CheckButton
var panel=PanelContainer.new()
var title=Label.new()
var sector=Label.new()
var fps=Label.new()
var perf=Label.new()
var tour=Button.new()
var speaker=Button.new()
var toast=Label.new()
const ICE=Color("#62f4ff")
const INK=Color("#071123")

func box(bg,border,r=5):
	var style=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(r)
	return style

func pin(c,parent,anchor,x,y,w,h):
	parent.add_child(c)
	c.set_anchors_preset(anchor)
	c.position=Vector2(c.anchor_left*parent.size.x+x,c.anchor_top*parent.size.y+y)
	c.size=Vector2(w,h)

func decorate(label,text,pt,color,strong=false):
	label.text=text
	label.add_theme_font_override("font",bold if strong else font)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color("#000918"))
	label.add_theme_constant_override("shadow_offset_y",2)

func button(b,text,anchor,x,y,w,h,callback,main=false):
	pin(b,control,anchor,x,y,w,h)
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",INK if main else Color.WHITE)
	b.add_theme_color_override("font_hover_color",INK if main else ICE)
	b.add_theme_stylebox_override("normal",box(ICE if main else Color("#060c20ce"),ICE if main else Color("#b5eaff70")))
	b.add_theme_stylebox_override("hover",box(Color("#affaff") if main else INK,ICE))
	b.pressed.connect(callback)

func setup(world):
	game=world
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	bold.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	bold.font_weight=700
	add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	control.draw.connect(draw_overlay)
	pin(compass,control,Control.PRESET_CENTER_TOP,-174,28,348,52)
	compass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	compass.draw.connect(bearing)
	pin(sector,control,Control.PRESET_BOTTOM_LEFT,50,-115,210,28)
	pin(title,control,Control.PRESET_BOTTOM_LEFT,48,-86,175,49)
	button(Button.new(),"‹",Control.PRESET_BOTTOM_LEFT,221,-79,38,38,func():game.goto_spot(game.index-1))
	button(Button.new(),"›",Control.PRESET_BOTTOM_LEFT,268,-79,38,38,func():game.goto_spot(game.index+1))
	button(tour,"自动巡航",Control.PRESET_BOTTOM_RIGHT,-224,-43-56,176,56,game.cruise,true)
	button(speaker,"环境音",Control.PRESET_TOP_RIGHT,-413,35,92,43,game.audio)
	button(Button.new(),"拍照",Control.PRESET_TOP_RIGHT,-309,35,76,43,game.photo)
	button(Button.new(),"设置",Control.PRESET_TOP_RIGHT,-221,35,76,43,func():panel.visible=not panel.visible)
	button(Button.new(),"全屏",Control.PRESET_TOP_RIGHT,-133,35,85,43,game.fullscreen)
	pin(fps,control,Control.PRESET_TOP_LEFT,49,100,176,28)
	decorate(fps,"",16,ICE,true)
	fps.hide()
	pin(toast,control,Control.PRESET_CENTER_TOP,-200,112,400,40)
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	decorate(toast,"",21,ICE,true)
	pin(panel,control,Control.PRESET_TOP_RIGHT,-399,93,351,355)
	var style=box(Color("#060e21f7"),Color("#5af6ff80"))
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel",style)
	var col=VBoxContainer.new()
	panel.add_child(col)
	col.add_theme_constant_override("separation",16)
	var heading=Label.new()
	col.add_child(heading)
	decorate(heading,"漫游设置",23,Color.WHITE,true)
	var opts=OptionButton.new()
	for t in ["自动 · 120 帧" if game.rt_requested else "自动 · 180+ 帧","高清","流畅"]:opts.add_item(t)
	if game.rt_requested:
		rt_control=CheckButton.new()
		rt_control.button_pressed=true
		rt_control.toggled.connect(game.request_trace)
		row(col,"硬件光追  T",rt_control)
	opts.item_selected.connect(func(i):game.quality=i;game.fit())
	row(col,"画面精度",opts)
	var showfps=CheckButton.new()
	showfps.toggled.connect(func(on):fps.visible=on)
	row(col,"显示帧率",showfps)
	col.add_child(perf)
	decorate(perf,"",15,ICE)
	var rain=CheckButton.new()
	rain.button_pressed=true
	rain.toggled.connect(weather)
	row(col,"雨夜效果",rain)
	var speed=HSlider.new()
	speed.max_value=28
	speed.min_value=3
	speed.value=10
	speed.value_changed.connect(func(v):game.speed=v)
	row(col,"飞行速度",speed)
	var power=HSlider.new()
	power.min_value=30
	power.max_value=145
	power.value=100
	power.value_changed.connect(func(v):game.post.set_shader_parameter("power",v/100.))
	row(col,"辉光强度",power)
	var help=Label.new()
	col.add_child(help)
	decorate(help,"1–4 切换视角     R 重置     P 拍照     F2 逃亡\n空格 巡航     H 隐藏界面     Esc 返回或退出",14,Color("#bed8e7"))
	panel.hide()

func row(parent,text,c):
	var line=HBoxContainer.new()
	var label=Label.new()
	parent.add_child(line)
	line.add_child(label)
	decorate(label,text,17,Color.WHITE)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(c)
	c.focus_mode=Control.FOCUS_NONE
	c.custom_minimum_size=Vector2(174,32)
	c.add_theme_font_override("font",font)

func weather(on):
	game.rain.visible=on
	game.road.set_shader_parameter("wet",1. if on else 0.)

func readout(value):
	if game.tracer:
		rt_control.disabled=game.tracer.failed
		rt_control.set_pressed_no_signal(game.rt_on)
	fps.text=str(int(value))+" FPS"+("  ·  RT" if game.rt_on else "")
	perf.text=fps.text+"   /   渲染比例 "+str(roundi(game.get_viewport().scaling_3d_scale*100))+"%"

func refresh():
	decorate(title,game.data.spots[game.index][0],35,Color.WHITE,true)
	decorate(sector,"///   S E C T O R    0"+str(game.index+1),15,ICE,true)
	tour.text="Ⅱ   停止巡航" if game.touring else "▶   自动巡航"
	refresh_sound()

func refresh_sound():
	speaker.text="取消静音" if game.muted else "静音"

func message(t):
	toast.text=t
	await get_tree().create_timer(1.8).timeout
	toast.text=""

func draw_overlay():
	var w=control.size.x
	var h=control.size.y
	for top in [true,false]:
		var y=0. if top else h
		var other=148. if top else h-148.
		var c=Color(.01,.02,.07,.66 if top else .82)
		var t=Color(.01,.02,.07,.0)
		control.draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(w,y),Vector2(w,other),Vector2(0,other)]),PackedColorArray([c,c,t,t]))
	for k in 3:
		var x=48+k*14
		control.draw_colored_polygon(PackedVector2Array([Vector2(x,81),Vector2(x+16,37),Vector2(x+25,37),Vector2(x+9,81)]),ICE)
	control.draw_string(bold,Vector2(114,57),"NEON CITY",HORIZONTAL_ALIGNMENT_LEFT,-1,28)
	control.draw_string(bold,Vector2(115,81),"霓 虹 之 城    //    2 0 8 9",HORIZONTAL_ALIGNMENT_LEFT,-1,14,ICE)
	control.draw_string(font,Vector2(0,h-51),"W A S D   移动       /       Q E   升降       /       拖动视角       /       Shift   加速",HORIZONTAL_ALIGNMENT_CENTER,w,16)

func bearing():
	var a=rad_to_deg(-game.cam.rotation.y)/5.
	for j in range(floori(a)-13,floori(a)+14):
		var x=174.+(j-a)*12
		var col=Color(1,1,1,1.-abs(x-174.)/175.)
		compass.draw_line(Vector2(x,4),Vector2(x,15 if j%3==0 else 10),col)
		if j%9==0:compass.draw_string(bold,Vector2(x-18,34),["N","NE","E","SE","S","SW","W","NW"][posmod(j/9,8)],HORIZONTAL_ALIGNMENT_CENTER,36,13,ICE if j%72==0 else col)
	compass.draw_colored_polygon(PackedVector2Array([Vector2(169,49),Vector2(174,42),Vector2(179,49)]),ICE)
