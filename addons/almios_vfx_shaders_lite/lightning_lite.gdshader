shader_type canvas_item;
render_mode blend_add;

// A lightning bolt drawn by the shader alone. Put it on a ColorRect: the bolt runs from the
// middle of the top edge to the middle of the bottom edge (rotate or stretch the rect to aim
// it), jagged, with two thinner branches and a glow. It re-rolls its shape `flicker` times a
// second. Additive, and it fades out before the sides of the rect.
// MIT. Dimension Almios. The full version (bolts between two nodes, chains that jump from
// target to target, storms with thunder, 3D) is in Lightning FX.

uniform vec4 color : source_color = vec4(0.65, 0.8, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;     // tween it from 1 to 0 for a strike
uniform float width : hint_range(0.002, 0.03) = 0.008;
uniform float jag : hint_range(0.0, 0.5) = 0.22;         // how far the bolt wanders sideways
uniform float flicker : hint_range(1.0, 30.0) = 14.0;    // new shapes a second
uniform float glow : hint_range(0.0, 3.0) = 1.2;
uniform float seed = 0.0;

float hash(vec2 p) {
	p = fract(p * 0.3183099 + vec2(0.1, 0.113));
	p *= 17.0;
	return fract(p.x * p.y * (p.x + p.y));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// sideways offset of a bolt at height y: three octaves, zero at both ends
float path(float y, float roll) {
	float n = (vnoise(vec2(y * 4.0, roll)) - 0.5)
			+ (vnoise(vec2(y * 11.0, roll + 7.0)) - 0.5) * 0.5
			+ (vnoise(vec2(y * 29.0, roll + 13.0)) - 0.5) * 0.22;
	return n * jag * sin(y * PI);
}

// light of a line at distance d: a hard core and a soft halo
float line_light(float d, float w) {
	float aa = fwidth(d) + 1e-4;
	return (1.0 - smoothstep(w - aa, w + aa, d)) + glow * 0.5 * w / (d + w * 0.6) * exp(-d * 9.0);
}

void fragment() {
	vec4 node_tint = COLOR;
	float roll = floor(TIME * flicker) * 3.17 + seed;
	float x = UV.x - 0.5;
	float main_x = path(UV.y, roll);
	float v = line_light(abs(x - main_x), width);

	// two branches that leave the bolt and die out
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float start = 0.25 + 0.3 * hash(vec2(roll, fi + 1.0));
		float side = hash(vec2(roll, fi + 5.0)) < 0.5 ? -1.0 : 1.0;
		float along = (UV.y - start) / 0.35;
		if (along > 0.0 && along < 1.0) {
			// it leaves the bolt where the bolt is, then leans away from it
			float bx = mix(main_x, path(start, roll), smoothstep(0.0, 0.25, along)) + side * along * 0.26
					+ (vnoise(vec2(UV.y * 23.0, roll + 31.0 + fi)) - 0.5) * 0.06 * along;
			// and its light comes in over a short length: a glow that starts on a line shows as a seam
			v += line_light(abs(x - bx), width * 0.55 * (1.0 - along)) * (1.0 - along) * 0.8 * smoothstep(0.0, 0.12, along);
		}
	}

	// nothing reaches the sides of the rect, and each new shape starts a little brighter
	v *= smoothstep(0.5, 0.36, abs(x));
	// and the glow thins out at the two ends instead of stopping on a flat line
	v *= smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.97, UV.y);
	v *= 0.75 + 0.25 * fract(-TIME * flicker);
	vec3 col = mix(color.rgb, vec3(1.0, 1.0, 1.0), clamp(v - 0.9, 0.0, 0.75));
	// the light goes in the alpha too: over a transparent viewport nothing but the bolt is drawn
	vec3 light = col * min(v, 1.8) * strength * node_tint.rgb;
	float a_out = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	COLOR = vec4(light / max(a_out, 1e-4), a_out * color.a * node_tint.a);
}
