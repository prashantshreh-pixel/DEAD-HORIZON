class_name StoryNote
extends Interactable
## Environmental storytelling pickup: notes, survivor logs, and radio transmissions.

@export var note_id: String = "note_01"
@export var note_title: String = "Torn Note"
@export_multiline var note_body: String = ""
@export var custom_texture: Texture2D

@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	super._ready()
	display_name = note_title
	if prompt_action == "Inspect":
		prompt_action = "Read"
	if sprite != null and custom_texture != null:
		sprite.texture = custom_texture


func _on_interact(_actor: Node) -> void:
	GameManager.collect_note(note_id, note_title, note_body)
	if sprite != null:
		sprite.modulate = Color(0.75, 0.75, 0.75, 1.0)


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.22, 1.15, 0.92, 1.0) if highlighted else Color.WHITE
