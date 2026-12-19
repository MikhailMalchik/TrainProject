extends StaticBody3D
class_name Interactable

@export var action_id: String = ""
@export var display_name: String = "Рычаг"
@export var hint_text: String = "[E / ЛКМ] Использовать"
@export var alt_hint_text: String = ""


func get_prompt() -> String:
	if alt_hint_text != "":
		return "%s\n%s | %s" % [display_name, hint_text, alt_hint_text]
	return "%s\n%s" % [display_name, hint_text]
