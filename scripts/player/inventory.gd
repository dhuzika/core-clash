class_name Inventory
extends RefCounted
## Slots are null or {"id": String, "count": int}.
## Layout: [fixed bag 0..bag_size-1][special slots (equipment)][extra bag slots...]
## The bag is unlimited: when it's full, more slots are added after the special ones,
## so special slot indices never move.

signal changed

var slots: Array = []
var bag_size := 0
var _extra_start := 0


func _init(size: int = 30, bag: int = -1) -> void:
	slots.resize(size)
	bag_size = size if bag < 0 else bag
	_extra_start = size


func bag_indices() -> Array:
	var out: Array = range(bag_size)
	out.append_array(range(_extra_start, slots.size()))
	return out


func add(id: String, count: int) -> int:
	## Adds items. The bag grows as needed, so everything always fits (returns 0).
	var max_s := Items.max_stack(id)
	for i in bag_indices():
		var s = slots[i]
		if count > 0 and s != null and s["id"] == id and s["count"] < max_s:
			var mv: int = mini(count, max_s - s["count"])
			s["count"] += mv
			count -= mv
	for i in bag_indices():
		if count > 0 and slots[i] == null:
			var mv := mini(count, max_s)
			slots[i] = {"id": id, "count": mv}
			count -= mv
	while count > 0:
		var mv := mini(count, max_s)
		slots.append({"id": id, "count": mv})
		count -= mv
	_grow_spare()
	changed.emit()
	return 0


func _grow_spare() -> void:
	## Keep a few empty slots at the end so there's always room to drop things.
	var empty := 0
	for i in bag_indices():
		if slots[i] == null:
			empty += 1
	while empty < 5:
		slots.append(null)
		empty += 1


func can_add(_id: String) -> bool:
	return true


func count_of(id: String) -> int:
	var n := 0
	for i in bag_indices():
		var s = slots[i]
		if s != null and s["id"] == id:
			n += s["count"]
	return n


func has_all(ingredients: Dictionary) -> bool:
	for k in ingredients:
		if count_of(k) < int(ingredients[k]):
			return false
	return true


func remove(id: String, count: int) -> bool:
	if count_of(id) < count:
		return false
	var idx := bag_indices()
	idx.reverse()
	for i in idx:
		var s = slots[i]
		if count > 0 and s != null and s["id"] == id:
			var mv: int = mini(count, s["count"])
			s["count"] -= mv
			count -= mv
			if s["count"] <= 0:
				slots[i] = null
	changed.emit()
	return true


func take_from_slot(i: int, n: int = 1) -> void:
	var s = slots[i]
	if s == null:
		return
	s["count"] -= n
	if s["count"] <= 0:
		slots[i] = null
	changed.emit()
