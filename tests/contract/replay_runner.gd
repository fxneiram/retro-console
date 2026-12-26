class_name ReplayRunner
extends RefCounted
## Runs the entries of a game's replays.json on its rules alone
## (docs/testing/strategy.md#replays, TC-RUL-01), and records new entries from a
## driver. The scene runs of the same entries are in the replay tests.


## SHA-256 over var_to_bytes of each snapshot, in order.
static func digest(snapshots: Array[Dictionary]) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for snapshot in snapshots:
		hashing.update(var_to_bytes(snapshot))
	return hashing.finish().hex_encode()


## The actions of an entry by tick. JSON gives numbers as floats; they are exact.
static func actions_by_tick(entry: Dictionary) -> Dictionary[int, PackedInt32Array]:
	var by_tick: Dictionary[int, PackedInt32Array] = {}
	for pair: Array in entry["actions"]:
		var tick := int(pair[0])
		if not by_tick.has(tick):
			by_tick[tick] = PackedInt32Array()
		by_tick[tick].append(int(pair[1]))
	return by_tick


## Runs [param entry] on a new instance of [param rules_script]. Returns score, hash
## and whether the run was over.
static func run_rules(rules_script: GDScript, entry: Dictionary) -> Dictionary:
	var rules: RefCounted = rules_script.new(int(entry["seed"]))
	var by_tick := actions_by_tick(entry)
	var snapshots: Array[Dictionary] = []
	for tick in int(entry["ticks"]):
		rules.call(&"step", by_tick.get(tick, PackedInt32Array()))
		snapshots.append(rules.call(&"snapshot"))
	return {"score": rules.get(&"score"), "hash": digest(snapshots), "over": rules.get(&"is_over")}


## Records an entry from [param driver] for at most [param ticks] ticks: its touches
## pass through a GameTouch with the driver's gesture to the rules, as in the scene.
## It stops at the tick that ends the run, because the scene calls step no more.
static func record(rules_script: GDScript, driver: GameDriver, ticks: int) -> Dictionary:
	var rules: RefCounted = rules_script.new(driver.run_seed)
	var touch := GameTouch.new(driver.gesture, driver.report_release)
	var actions: Array[Array] = []
	var steps := 0
	for tick in ticks:
		for event in driver.touches(tick, rules.call(&"snapshot")):
			touch.handle(event)
		var taken := touch.take_actions()
		for action in taken:
			actions.append([tick, action])
		rules.call(&"step", taken)
		steps += 1
		if rules.get(&"is_over"):
			break
	var entry := {"seed": driver.run_seed, "actions": actions, "ticks": steps}
	var outcome := run_rules(rules_script, entry)
	entry["score"] = outcome["score"]
	entry["hash"] = outcome["hash"]
	return entry
