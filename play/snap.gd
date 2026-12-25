class_name Snap
extends RefCounted
## Takes the photo for the invoice: a second small camera renders one frame of the best moment, without the display. Nothing is read back before the flight ends.
const SIZE := Vector2i(720, 480)
var best := 0.0
var burst := 0.0
var rest := 0.0
var due := {}                 ## {t, p, score}
var film: SubViewport

func _blind(m: Mission) -> bool: return m.preview or DisplayServer.get_name() == "headless"

## Many or large wrecks in a short time make a good picture.
func wreck(m: Mission, e: Enemy) -> void:
	burst += e.size_n()
	if burst > 5.0 and burst > best * 1.25 and rest <= 0.0: take(m, e.pos, burst, 0.08)

func take(m: Mission, p: Vector2, score: float, wait: float) -> void:
	if _blind(m) or score < best or (not due.is_empty() and due.score > score): return
	due = {"t": wait, "p": p, "score": score}

func step(m: Mission, dt: float) -> void:
	burst = maxf(0.0, burst - dt * (2.0 + burst))
	rest -= dt
	if due.is_empty(): return
	due.t -= dt
	if due.t > 0.0: return
	best = due.score
	rest = 6.0
	if film: film.queue_free()
	film = SubViewport.new()
	film.size = SIZE
	film.msaa_3d = Viewport.MSAA_2X
	film.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Camera3D.new()
	c.fov = 38.0
	c.near = 1.0
	c.far = 150.0
	film.add_child(c)
	m.add_child(film)
	c.current = true
	var at := m.v3(due.p)
	c.look_at_from_position(at + Vector3(5.0 if at.x < 0.0 else -5.0, 19.0, 15.0), at + Vector3(0, -1, 0))
	due = {}

func develop() -> Texture2D:
	if film == null: return null
	var i := film.get_texture().get_image()
	return ImageTexture.create_from_image(i) if i and not i.is_empty() else null
