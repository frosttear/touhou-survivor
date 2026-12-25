shader_type canvas_item;

void vertex() {
	UV.x = UV.x / 6.0 + INSTANCE_CUSTOM.x;
}
