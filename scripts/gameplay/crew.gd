extends RefCounted
## Dobrowolna grupa ze wspólną kasą. Członkowie to identyfikatory graczy.
## Wpłacać nie trzeba, a wypłacić może każdy członek, więc warto wiedzieć, z kim się pije.

signal changed

const ZulState := preload("res://scripts/gameplay/zul_state.gd")

var fund := 0
var members: Array[int] = []


func join(player_id: int) -> void:
	if not members.has(player_id):
		members.append(player_id)
		changed.emit()


## Wpłacone pieniądze zostają w grupie.
func leave(player_id: int) -> void:
	if members.has(player_id):
		members.erase(player_id)
		changed.emit()


func pay_in(player_id: int, zul: ZulState, amount: int) -> bool:
	if not members.has(player_id) or amount <= 0 or zul.money < amount:
		return false
	zul.add_money(-amount)
	fund += amount
	changed.emit()
	return true


func take_out(player_id: int, zul: ZulState, amount: int) -> bool:
	if not members.has(player_id) or amount <= 0 or fund < amount:
		return false
	fund -= amount
	zul.add_money(amount)
	changed.emit()
	return true
