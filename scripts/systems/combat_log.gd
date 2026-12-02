class_name CombatLog
## Who hurt and who crowd-controlled whom, with what: the arena's post-fight report.
## Records only while `active` (Arena vs Bot), and only hits on players.
##
## Attribution: code that resolves a skill sets `source` (the skill's name) and `who` (the player
## using it) for the time it runs (Skills.execute / Skills.hit, basic attacks, ultimates, thrown
## skills). Damage and statuses a player takes meanwhile are filed under that. Summons are filed
## under "Summon: <name>"; poison / bleed / burn under the skill that applied it, "(over time)".

const CC := ["stun", "root", "slow", "frozen", "blind", "weaken", "sunder", "inked"]
const CC_NAMES := {"stun": "stun", "root": "root", "slow": "slow", "frozen": "freeze", "blind": "blind",
	"weaken": "weaken", "sunder": "armor break", "inked": "ink"}

static var active := false
static var source := ""          # the skill being resolved right now
static var who: Player = null    # the player using it
static var events: Array = []    # {target, by, src, kind ("dmg" or a status), amount (hp or seconds)}


static func begin() -> void:
	events.clear()
	source = ""
	who = null
	active = true


static func push(src: String, p: Player) -> Array:
	var prev := [source, who]
	source = src
	who = p
	return prev


static func pop(prev: Array) -> void:
	source = String(prev[0])
	who = prev[1]


static func owner_of(c: Creature) -> Player:
	if c is Player:
		return c
	if c is Ally and is_instance_valid(c):
		return c._owner()
	return null


static func damage(target: Player, attacker: Creature, amount: float, dot_src: String = "", dot_by: Player = null) -> void:
	if not active or amount <= 0.0:
		return
	var by: Player = who if who != null and is_instance_valid(who) else owner_of(attacker)
	var src := source
	if src == "" and attacker is Ally:
		src = "Summon: " + String(attacker.display_name)
	if src == "" and attacker == null and dot_src != "":
		src = dot_src + " (over time)"
		by = dot_by
	if src == "":
		src = "Other"
	if by == target:
		return   # self-inflicted (Blood Price, Bloodletting...): not part of the fight
	events.append({"target": target, "by": by, "src": src, "kind": "dmg", "amount": amount})


static func status(target: Player, n: String, t: float) -> void:
	if not active or t <= 0.0 or not n in CC or who == target:
		return
	events.append({"target": target, "by": who, "src": source if source != "" else "Other", "kind": n, "amount": t})


static func table(target: Player) -> Array:
	## What `target` took, per source: [{src, dmg, hits, biggest, cc: {status: seconds}}], biggest damage first.
	var rows := {}
	for e in events:
		if e.target != target:
			continue
		var r: Dictionary = rows.get(e.src, {"src": e.src, "dmg": 0.0, "hits": 0, "biggest": 0.0, "cc": {}})
		if e.kind == "dmg":
			r.dmg += float(e.amount)
			r.hits += 1
			r.biggest = maxf(r.biggest, float(e.amount))
		else:
			r.cc[e.kind] = float(r.cc.get(e.kind, 0.0)) + float(e.amount)
		rows[e.src] = r
	var out := rows.values()
	out.sort_custom(func(a, b): return a.dmg > b.dmg or (a.dmg == b.dmg and a.src < b.src))
	return out
