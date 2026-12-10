shader_type canvas_item;

// The sprite breaks into grains that blow off downwind and fade, upwind side first. progress 0..1.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 rect_pos = vec2(-16.0);
uniform vec2 rect_size = vec2(32.0);
uniform vec2 wind = vec2(1.0, -0.35);  // the way the grains blow
uniform float grain = 1.0;  // a grain's side, in texture pixels
uniform float drift = 28.0;  // how far a grain travels, in texture pixels
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 n = (local - rect_pos) / rect_size;
	vec2 w = normalize(wind);
	float r = hash(floor(UV / (TEXTURE_PIXEL_SIZE * grain)));
	float along = clamp(dot(n - 0.5, w) + 0.5, 0.0, 1.0);
	float start = (along * 0.5 + r * 0.5) * 0.72;
	float k = clamp((progress - start) / 0.28, 0.0, 1.0);
	vec2 off = w * k * drift * (0.5 + r) * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV - off);
	COLOR = vec4(c.rgb, c.a * (1.0 - k * k));
}
