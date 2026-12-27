class_name HudPart
extends Control
## One layer of the in-flight display: fonts, colours and the shapes they all share. Override paint().
const F := preload("res://fonts/Bangers-Regular.ttf")
const T := preload("res://fonts/ComicNeue-Bold.ttf")
const CY := Color("28e6ff")
const INK := Color("07060e")
const EDGE := 60.0                           ## room for the two edge bars
const SIZES := {"normal": 1.0, "large": 1.3, "huge": 1.5}      ## Game.settings.hud
var m: Mission

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	if m and m.player: paint(m.player, size.x, size.y, fmod(m.clock, 0.4) < 0.2)

## For the parts that are not inside another one: the chosen size, filling the screen.
func fit() -> void:
	var k: float = SIZES.get(Game.settings.get("hud", "large"), 1.0)
	var room := get_viewport_rect().size / k
	if is_equal_approx(scale.x, k) and size.is_equal_approx(room): return
	set_anchors_preset(PRESET_TOP_LEFT)
	scale = Vector2(k, k)
	size = room

## Override. W and H are the size of the screen; blink is true for half of every 0.4 seconds.
func paint(_p: Player, _W: float, _H: float, _blink: bool) -> void: pass

## Where a point of the battlefield is on the screen.
func at(p: Vector2, h := 0.0) -> Vector2:
	return m.stage.cam.unproject_position(m.v3(p, h)) * size / Vector2(get_viewport().get_visible_rect().size)

func txt(p: Vector2, s: String, size: int, col: Color, font: Font = F, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, ink := 10) -> void:
	if ink > 0: draw_string_outline(font, p, s, align, w, size, ink, INK)
	draw_string(font, p, s, align, w, size, col)

func panel(r: Rect2, col := CY, skew := 10.0) -> void:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array([Vector2(a.x + skew, a.y), Vector2(b.x, a.y), Vector2(b.x - skew, b.y), Vector2(a.x, b.y)])
	draw_colored_polygon(pts, Color(0.03, 0.03, 0.08, 0.72))
	pts.append(pts[0])
	draw_polyline(pts, INK, 7.0, true)
	draw_polyline(pts, Color(col, 0.25), 9.0, true)
	draw_polyline(pts, col, 2.5, true)

func bar(r: Rect2, u: float, col: Color, segs := 0, lag := -1.0) -> void:
	draw_rect(r.grow(4), INK)
	draw_rect(r, Color(col, 0.13))
	u = clampf(u, 0.0, 1.0)
	if lag > u: draw_rect(Rect2(r.position, Vector2(r.size.x * minf(1.0, lag), r.size.y)), Color(1, 1, 1, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * u, r.size.y)), col)
	draw_rect(Rect2(r.position, Vector2(r.size.x * u, r.size.y * 0.35)), Color(1, 1, 1, 0.3))
	for i in range(1, segs): draw_line(r.position + Vector2(r.size.x * i / segs, 0), r.position + Vector2(r.size.x * i / segs, r.size.y), INK, 2.0)
