extends Node
## 全局谜题状态与背包

signal changed
signal message(text: String)

const ITEM_NAMES := {
	"log": "值班日志",
	"key": "2 号柜钥匙",
	"card": "门禁卡",
}

var power_on := false
var drawer_unlocked := false
var drawer_open := false
var locker2_open := false
var door_open := false
var won := false

var inventory: Array[String] = []
var selected := -1


func reset() -> void:
	power_on = false
	drawer_unlocked = false
	drawer_open = false
	locker2_open = false
	door_open = false
	won = false
	inventory.clear()
	selected = -1
	changed.emit()


func add_item(id: String) -> void:
	if id in inventory:
		return
	inventory.append(id)
	selected = inventory.size() - 1
	changed.emit()


func remove_item(id: String) -> void:
	var i := inventory.find(id)
	if i == -1:
		return
	inventory.remove_at(i)
	if inventory.is_empty():
		selected = -1
	else:
		selected = clampi(selected, 0, inventory.size() - 1)
	changed.emit()


func has_item(id: String) -> bool:
	return id in inventory


func selected_item() -> String:
	if selected < 0 or selected >= inventory.size():
		return ""
	return inventory[selected]


func select_slot(i: int) -> void:
	if i >= 0 and i < inventory.size():
		selected = i
		changed.emit()


func say(text: String) -> void:
	message.emit(text)
