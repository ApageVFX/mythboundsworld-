extends Node

signal state_changed
signal player_class_changed(player_class: String, specialization_id: String)
signal item_added(item_id: String, count: int)

var level := 8
var gold := 30
var player_class := "warrior"
var specialization := "warrior_blademaster"
var inventory: Dictionary = {}
var profession_state: Dictionary = {}
var autosave_count := 0


func autosave() -> void:
	autosave_count += 1
