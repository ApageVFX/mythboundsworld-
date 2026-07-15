extends Node3D

const MeadowBuilder = preload("res://scripts/biomes/purrian_meadow_builder.gd")

@export var biome_seed := 70421
@export var biome_size := Vector2i(24, 24)

func _ready() -> void:
	MeadowBuilder.build(self, biome_seed, biome_size)

