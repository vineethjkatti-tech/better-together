shader_type canvas_item;

uniform float wobble_strength = 1.2;
uniform float wobble_speed = 6.0;


void vertex() {
	float anchor = 1.0 - UV.y; // 0 at bottom and 1 at top
	VERTEX.x += sin(TIME * wobble_speed + UV.y * 6.28) * wobble_strength * anchor;
	VERTEX.y += cos(TIME * wobble_speed * 0.8 + UV.y * 6.28) * wobble_strength * 0.3 * anchor;
}
