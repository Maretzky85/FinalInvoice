class_name Flight
extends RefCounted
## What kind of flight a mission definition is and which rules come with that (GLOSSARY.md: story mission, job, ambush, rift). Ask Flight.of(def), never the kind itself.
## A new kind: a row in KINDS, naming only what differs from its type. What happens during a job belongs to play/jobs.
enum Type {STORY, JOB, AMBUSH, RIFT, TRAINING}
const TYPES := {
	Type.STORY: {"takes_small_print": true, "allows_surprises": true},
	Type.JOB: {"counts_as_job": true, "for_a_company": true, "takes_small_print": true, "allows_surprises": true},
	Type.AMBUSH: {},
	Type.RIFT: {"sets_own_strength": true},
	Type.TRAINING: {}}
const KINDS := {
	"patrol": [Type.JOB], "hunt": [Type.JOB], "raze": [Type.JOB], "courier": [Type.JOB], "smuggle": [Type.JOB], "salvage": [Type.JOB], "duel": [Type.JOB],
	"chase": [Type.JOB, {"allows_surprises": false}],
	"escort": [Type.JOB, {"allows_surprises": false}],
	"founder": [Type.JOB, {"for_a_company": false, "takes_small_print": false, "allows_surprises": false, "sets_own_strength": true}],
	"endless": [Type.JOB, {"counts_as_job": false, "for_a_company": false, "takes_small_print": false, "allows_surprises": false, "sets_own_strength": true, "keeps_all_on_death": true}],
	"ambush": [Type.AMBUSH],
	"rift": [Type.RIFT]}
var type := Type.TRAINING
var counts_as_job := false          ## one more job flown, towards the Founder's invitation
var for_a_company := false          ## a company is the client, unless the definition names another or none
var takes_small_print := false      ## the pilot may add riders of their own
var sets_own_strength := false      ## scaled to the pilot when it is made: Challenge and New Game+ leave it alone
var allows_surprises := false       ## surprises and customs patrols may interrupt it; the others have enough trouble of their own
var keeps_all_on_death := false     ## ends in death by design: nothing is lost

static func of(def: Dictionary) -> Flight:
	var f := Flight.new()
	if def.get("story", false): f._take(Type.STORY)
	elif def.has("kind"):
		if not KINDS.has(def.kind): push_error("Flight: unknown kind '%s'" % def.kind)
		var row: Array = KINDS.get(def.kind, [Type.JOB])
		f._take(row[0], row[1] if row.size() > 1 else {})
	return f

func _take(t: Type, own := {}) -> void:
	type = t
	for rules in [TYPES[t], own]: for k in rules: set(k, rules[k])
