extends Control
var position_2d := Vector2.ZERO
var facing := Vector2(0,-1)
var destination := Vector2.ZERO
var target_visible := true
var traffic_points: Array[Vector2] = []
const SCALE := 0.52

func refresh(player_pos: Vector3,world_forward: Vector3,target: Vector3,visible_target: bool,vehicles: Array) -> void:
	position_2d=Vector2(player_pos.x,player_pos.z)
	facing=Vector2(world_forward.x,world_forward.z).normalized()
	destination=Vector2(target.x,target.z)
	target_visible=visible_target
	traffic_points.clear()
	for entry in vehicles:
		var p: Vector3=entry.node.global_position
		traffic_points.append(Vector2(p.x,p.z))
	queue_redraw()

func _draw() -> void:
	var c:=size*0.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("#12212b"))
	for road in [-80.0,0.0,80.0]:
		draw_line(c+Vector2(road,-164)*SCALE,c+Vector2(road,164)*SCALE,Color("#64717b"),7)
		draw_line(c+Vector2(-164,road)*SCALE,c+Vector2(164,road)*SCALE,Color("#64717b"),7)
	draw_rect(Rect2(c-Vector2(164,164)*SCALE,Vector2(328,328)*SCALE),Color("#7e969f"),false,1)
	for p in traffic_points:
		draw_circle(c+p*SCALE,1.8,Color("#9ea8b1"))
	if target_visible:
		var target:=c+destination*SCALE
		draw_dashed_line(c+position_2d*SCALE,target,Color("#e8bd61"),1,4)
		draw_circle(target,5,Color("#efc268"),false,2)
	var center:=c+position_2d*SCALE
	var side:=Vector2(-facing.y,facing.x)
	draw_colored_polygon(PackedVector2Array([center+facing*7,center-facing*4+side*4,center-facing*4-side*4]),Color("#7de0df"))
	draw_string(ThemeDB.fallback_font,Vector2(6,15),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
