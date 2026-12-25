@tool
extends EditorPlugin


func _enter_tree():
	add_custom_type("DanmakuField", "Node2D", preload("field.gd"), null)


func _exit_tree():
	remove_custom_type("DanmakuField")
