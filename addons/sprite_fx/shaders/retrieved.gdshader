shader_type canvas_item;

// The sprite is digitized: pixelates, turns light blue, deconstructs into blocks that blink out, and is warped upwards. progress 0..1.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 rect_pos = vec2(-16.0);
uniform vec2 rect_size = vec2(32.0);
uniform vec4 tint : source_color = vec4(0.55, 0.88, 1.0, 1.0);
uniform float block = 4.0;  // the biggest a block grows to, in texture pixels
uniform float lift = 40.0;  // how far it is drawn up, in local pixels
varying vec2 local;

void vertex() {
	local = VERTEX;
	VERTEX.y -= progress * progress * lift;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 n = (local - rect_pos) / rect_size;
	vec2 cell = TEXTURE_PIXEL_SIZE * mix(1.0, block, smoothstep(0.0, 0.5, progress));
	vec2 q = (floor(UV / cell) + 0.5) * cell;
	vec4 c = texture(TEXTURE, q);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 digital = tint.rgb * (0.45 + lum * 0.9);
	float rows = 0.85 + 0.15 * step(0.5, fract(n.y * rect_size.y / 2.0));
	c.rgb = mix(c.rgb, digital * rows, smoothstep(0.0, 0.35, progress));
	// blocks blink out at random, the upper ones first (the warp pulls them away)
	float h = hash(floor(UV / cell));
	float gone = progress * 1.35 - 0.05 + (1.0 - n.y) * 0.1 * progress;
	float flicker = step(h, gone) * step(0.5, hash(floor(UV / cell) + floor(TIME * 12.0)));
	c.a *= (1.0 - step(h, gone - 0.25)) * (1.0 - flicker * 0.7);
	COLOR = c;
}
