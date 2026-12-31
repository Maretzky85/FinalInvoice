class_name Job
extends RefCounted
## The objective of one kind of job, as seen by Duty. The kinds differ only in what they override; one without an objective of its own is a plain Job.
## A new kind: a class here, a line in make(), its rules in core/flight.gd, and its events in core/jobs.gd.
const GREEN := Color("7dffb0")
const AMBER := Color("ffb35a")
const GOLD := Color("ffd23a")
const RED := Color("ff5a6a")
var duty: Duty
var m: Mission
var got := 0                    ## crates, marked targets, wagons
var quota := 0

static func make(of: Duty) -> Job:
	var j: Job
	match of.kind:
		"escort": j = EscortJob.new()
		"salvage": j = SalvageJob.new()
		"raze": j = RazeJob.new()
		"chase": j = ChaseJob.new()
		"endless": j = EndlessJob.new()
		"duel": j = DuelJob.new()
		"hunt", "founder": j = BossJob.new()
		_: j = Job.new()
	j.duty = of
	j.m = of.m
	j.quota = int(of.m.def.get("quota", 0))
	return j

## Before the landscape is built: the mission's definition may still change.
func start() -> void: pass
## Everything is there, the flight begins.
func begin() -> void: pass
func step(_dt: float, _playing: bool) -> void: pass
## An event of the timeline: {"duty": name, ...}
func event(_e: Dictionary) -> void: pass
func spawned(_e: Enemy, _ev: Dictionary) -> void: pass
func killed(_e: Enemy) -> void: pass
func boss_dead(_b: Boss) -> void: pass
## true = the pickup was ours.
func take(_c: Dictionary) -> bool: return false
## true = the mission may not end yet.
func hold() -> bool: return false
## Where enemies that hunt the client aim.
func bait() -> Vector2: return m.player.pos
## Adds to the result: fee = share of the job fee, job = [what, how much], cuts = extra invoice lines as fractions of the fee.
func close(_r: Dictionary) -> void: pass
## [title, big text, colour, bar 0..1 or -1], or []
func objective() -> Array: return []
## Top centre: [text, urgent, small line below], or []
func clock() -> Array: return []
## Marks in the world. Draws on the duty's layer.
func paint(_W: float, _blink: bool) -> void: pass

func share(n := quota) -> float: return float(got) / maxf(1.0, n)
