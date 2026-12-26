class_name BossJob
extends Job
## A contract on one big target: the full fee when it is gone, and the Founder drops a briefcase.
func boss_dead(b: Boss) -> void: if duty.kind == "founder": m.pickups.drop(b.pos, 1.0)
func close(r: Dictionary) -> void: r.fee = 1.0
