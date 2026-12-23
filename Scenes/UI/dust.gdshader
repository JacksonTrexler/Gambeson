shader_type canvas_item;

// The Library's look (LibraryTuning): whatever is under it, faded toward old paper, dimmed, edges darker, a speckle of dust.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.86, 0.74, 0.52);
uniform float fade : hint_range(0.0, 1.0) = 0.55;
uniform float dim : hint_range(0.0, 1.0) = 0.74;
uniform float grain : hint_range(0.0, 0.3) = 0.05;
uniform vec2 cells = vec2(480.0, 270.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 old = mix(c, vec3(l) * tint * 1.25, fade);
	float edge = 1.0 - smoothstep(0.35, 0.95, distance(UV, vec2(0.5))) * 0.45;
	float speck = hash(floor(UV * cells));
	old *= dim * edge;
	old += (speck - 0.5) * grain;
	COLOR = vec4(old, 1.0);
}
