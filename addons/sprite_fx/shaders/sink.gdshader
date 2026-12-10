shader_type canvas_item;

// The sprite sinks into the ground at its bottom edge, fading a little as it goes. progress 0..1.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 rect_pos = vec2(-16.0);
uniform vec2 rect_size = vec2(32.0);
uniform float fade : hint_range(0.0, 1.0) = 0.5;  // how much of the sprite's opacity is gone by the end
varying float depth;  // how far below the ground this pixel would be

void vertex() {
	depth = (VERTEX.y - (rect_pos.y + rect_size.y)) + progress * rect_size.y;
	VERTEX.y += progress * rect_size.y;
}

void fragment() {
	if (depth > 0.0) {
		discard;
	}
	COLOR.a *= 1.0 - fade * progress;
}
