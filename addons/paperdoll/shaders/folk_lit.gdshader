// Folk lighting on a dark map (docs/folk/demo.md, FolkLight): every pixel lit by the ambient colour plus each light within its
// radius, (1 - d / r) stepped up to whole bands (pools of light in rings), times power and colour; per game pixel (the world position
// floored), never smooth. rim > 0 (units): a pixel whose neighbour toward the light is empty (an edge facing it) takes rim more, one
// whose neighbour away from it is empty takes back less: light from the side reads as light from the side. glow: drawn full-bright,
// times glow_boost (a part that shines). f is squared (a bright core, a faint rim) and every power times gain. moon: units' edges
// facing moon_dir take its colour (silhouettes read in the dark). tint: each light's colour times its k, times tint, added over (a pool
// takes its light's colour, not only the ground's brightened). FolkLight.shade is the same maths on the CPU.
shader_type canvas_item;

const int MAX_LIGHTS = 32;
uniform vec4 ambient : source_color = vec4(0.165, 0.173, 0.282, 1.0);
uniform int light_count = 0;
uniform vec4 light_a[MAX_LIGHTS];  // x, y (world px), radius (px), power (1 = full; negative darkens)
uniform vec4 light_b[MAX_LIGHTS];  // r, g, b, owner (the unit giving it off; -1 a set piece)
uniform float self_id = -2.0;  // the unit this material draws: its own lights reach it at self_share (a glowing sword doesn't burn out the hand holding it)
uniform float self_share = 0.35;
uniform float most = 1.4;  // no pixel lit past this (lit, not blown out: only what shines is brighter)
uniform float bands = 4.0;
uniform float rim = 0.0;
uniform float back = 0.0;
uniform bool glow = false;
uniform float glow_boost = 1.25;
uniform float gain = 1.0;  // every light's power times this
uniform vec4 moon : source_color = vec4(0.0, 0.0, 0.0, 1.0);  // a faint light from far away (units only): their edges facing it
uniform vec2 moon_dir = vec2(-1.0, -1.0);  // whole-pixel step toward the moon
uniform float pallor = 0.0;  // a siphoned unit's pallor (FolkSpirit.pale, the same maths): its colours that far toward their own grey, lifted and cooled
uniform float tint = 0.0;  // a share of each light's own colour added over the lit pixel (light.pool_tint on the map, unit_tint on units): a pool reads as its light's colour, not the ground's

varying vec2 world;
varying float flip;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	flip = sign(MODEL_MATRIX[0][0]) == 0.0 ? 1.0 : sign(MODEL_MATRIX[0][0]);
}

void fragment() {
	vec4 c = COLOR;
	if (pallor > 0.0) {
		float g = dot(c.rgb, vec3(0.30, 0.59, 0.11));
		vec3 pl = min(vec3((g * 0.75 + 0.30) * 0.95, (g * 0.75 + 0.30) * 0.97, g * 0.75 + 0.30), vec3(1.0));
		c.rgb = mix(c.rgb, pl, pallor);
	}
	if (glow) {
		COLOR = vec4(min(c.rgb * glow_boost, vec3(1.0)), c.a);
	} else {
		vec2 q = floor(world) + vec2(0.5);
		vec3 L = ambient.rgb;
		vec3 T = vec3(0.0);
		for (int i = 0; i < MAX_LIGHTS; i++) {
			if (i >= light_count) {
				break;
			}
			vec2 dv = light_a[i].xy - q;
			float d = length(dv);
			float r = light_a[i].z;
			if (d >= r) {
				continue;
			}
			float f = ceil((1.0 - d / r) * bands - 1e-4) / bands;  // - 1e-4: a pixel exactly on a ring's edge rounds the same on every GPU and on the CPU (FolkLight._k)
			float k = f * f * light_a[i].w * gain;
			if (abs(light_b[i].w - self_id) < 0.5) {
				k *= self_share;
			}
			if (rim > 0.0 && d > 0.001) {
				vec2 n = dv / d;
				vec2 st = vec2(round(n.x) * flip, round(n.y));
				float toward = texture(TEXTURE, UV + st * TEXTURE_PIXEL_SIZE).a;
				float away = texture(TEXTURE, UV - st * TEXTURE_PIXEL_SIZE).a;
				vec2 tu = UV + st * TEXTURE_PIXEL_SIZE;
				bool outside = tu.x < 0.0 || tu.y < 0.0 || tu.x > 1.0 || tu.y > 1.0;
				vec2 au = UV - st * TEXTURE_PIXEL_SIZE;
				bool outside_a = au.x < 0.0 || au.y < 0.0 || au.x > 1.0 || au.y > 1.0;
				if (outside || toward < 0.01) {
					k *= 1.0 + rim;
				} else if (outside_a || away < 0.01) {
					k *= 1.0 - back;
				}
			}
			L += k < 0.0 ? vec3(k) : light_b[i].rgb * k;
			T += k > 0.0 ? light_b[i].rgb * k : vec3(0.0);
		}
		if (rim > 0.0) {
			vec2 mu = UV + vec2(moon_dir.x * flip, moon_dir.y) * TEXTURE_PIXEL_SIZE;
			bool mout = mu.x < 0.0 || mu.y < 0.0 || mu.x > 1.0 || mu.y > 1.0;
			if (mout || texture(TEXTURE, mu).a < 0.01) {
				L += moon.rgb;
			}
		}
		COLOR = vec4(min(c.rgb * clamp(L, vec3(0.0), vec3(most)) + T * tint, vec3(1.0)), c.a);
	}
}
