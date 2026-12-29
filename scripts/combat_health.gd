extends RefCounted

signal hp_changed(current: int, maximum: int)
signal hit(damage: int)
signal died

var max_hp: int
var hp: int

func _init(maximum: int) -> void:
	max_hp = maxi(1, maximum)
	hp = max_hp

func is_alive() -> bool:
	return hp > 0

func apply_damage(damage: int) -> int:
	if not is_alive() or damage <= 0:
		return 0
	var lost := mini(hp, damage)
	hp -= lost
	var lethal := hp == 0
	hp_changed.emit(hp, max_hp)
	hit.emit(lost)
	if lethal:
		died.emit()
	return lost

func restore() -> void:
	hp = max_hp
	hp_changed.emit(hp, max_hp)
