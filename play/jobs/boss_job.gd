class_name BossJob
extends Job
## A contract on one big target: the full fee when it is gone, and the Founder drops a briefcase.
func boss_dead(b: Boss) -> void: if duty.kind == "founder": m.pickups.add("case", b.pos)
func close(r: Dictionary) -> void: r.fee = 1.0
