shader_type canvas_item;

// A soft radiant aura with a ring above, drawn on a plain (white) sprite: a halo that breathes. It needs no progress; the SpriteFXShader that
// plays it only starts it. Colour, reach and breathing are uniforms (the player of it sets them: material.set_shader_parameter()).
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 1.0;  // brightness
uniform float breath : hint_range(0.0, 1.0) = 0.25;  // how much the glow swells and fades
uniform float rate = 2.0;  // breaths per 2 pi seconds
uniform float progress : hint_range(0.0, 1.0) = 0.0;  // unused: SpriteFXShader tweens it

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;  // -1..1 across the sprite
	float pulse = 1.0 + breath * sin(TIME * rate);
	float aura = smoothstep(1.0, 0.15, length(p * vec2(1.0, 0.85))) * 0.9;
	vec2 q = (p - vec2(0.0, -0.78)) * vec2(1.0, 3.2);  // a flat ring over the head
	float ring = smoothstep(0.16, 0.04, abs(length(q) - 0.5)) * 1.2;
	float a = clamp((aura + ring) * strength * pulse, 0.0, 1.0);
	COLOR = vec4(tint.rgb, a * tint.a);
}
