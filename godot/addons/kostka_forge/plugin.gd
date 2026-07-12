@tool
extends EditorPlugin

const AUTOLOAD_NAME := "KostkaDB"
const AUTOLOAD_PATH := "res://addons/kostka_forge/kostka_database.gd"

func _enter_tree() -> void:
	if not ProjectSettings.has_setting("autoload/%s" % AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)
	print("Kostka Forge: most danych jest aktywny.")

func _exit_tree() -> void:
	# Celowo zachowujemy autoload po wyłączeniu pluginu, aby sceny nie traciły zależności.
	pass

