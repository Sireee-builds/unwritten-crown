class_name ShotSetups
extends RefCounted
## Scene states for documentation screenshots (tests/screenshot.gd --setup=...).


func creation_appearance(scene: Node) -> void:
	scene._name_edit.text = "Elara"
	scene.appearance = {"presentation": "feminine", "hairstyle": "long", "hair_color": "auburn",
		"skin_tone": "fair", "face": "gentle", "outfit": "traveler"}
	scene._on_name_changed("Elara")


func creation_class(scene: Node) -> void:
	await creation_appearance(scene)
	scene._show_step(1)
	scene._search.text = "ranged"
	scene._on_search_changed("ranged")
	scene._select_class("archer")


func creation_traits(scene: Node) -> void:
	await creation_class(scene)
	scene._show_step(2)
	scene._trait_buttons["agile"].button_pressed = true
	scene._trait_buttons["resourceful"].button_pressed = true
	scene._show_trait("resourceful")


func creation_confirm(scene: Node) -> void:
	await creation_traits(scene)
	scene._show_step(3)


func before_hometown_new() -> void:
	GameManager.reset_state()
	GameManager.character = CharacterFactory.create("Elara", {"presentation": "feminine", "hairstyle": "long",
		"hair_color": "auburn", "skin_tone": "fair", "face": "gentle", "outfit": "traveler"}, "archer", ["agile", "resourceful"])
	CharacterFactory.grant_starting_kit()


func hometown_new(_scene: Node) -> void:
	pass


func before_hometown_menu() -> void:
	before_hometown_new()


func hometown_menu(scene: Node) -> void:
	scene._narration.visible = false
	scene._toggle_menu()


func creation_paladin(scene: Node) -> void:
	await creation_appearance(scene)
	scene._show_step(1)
	scene._select_class("paladin")
