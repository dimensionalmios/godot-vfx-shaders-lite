shader_type canvas_item;
render_mode blend_add;

// A 2D magic circle drawn by the shader alone, no texture: two rings, a band of rune marks
// turning one way, a star turning the other, a small core. Put it on a square ColorRect
// (squash the rect to lay the circle on the ground). `appear` draws it in from 0 to 1.
// MIT. Dimension Almios. The full version (15 presets, a generator that makes a new seal
// from a seed, glyph rings, 3D and decal versions) is in Magic Circle FX.

uniform vec4 color : source_color = vec4(0.55, 0.8, 1.0, 1.0);
uniform float glow : hint_range(0.0, 3.0) = 1.2;
uniform float appear : hint_range(0.0, 1.0) = 1.0;
uniform float spin : hint_range(-2.0, 2.0) = 0.3;          // turns of the rune band, radians a second
uniform int star_points : hint_range(3, 8) = 3;            // 3 makes a six-pointed star
uniform float runes : hint_range(8.0, 48.0) = 24.0;        // marks around the band
uniform float line_width : hint_range(0.003, 0.03) = 0.009;

// no sin: its low bits differ from one GPU to another, and the runes with them
float hash(float n) {
	float p = fract(n * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

// a line of half width w around d = 0, anti-aliased, with a soft halo for the glow
float stroke(float d, float w) {
	float aa = fwidth(d) + 1e-4;
	float core = 1.0 - smoothstep(w - aa, w + aa, abs(d));
	return core + glow * 0.35 * exp(-abs(d) * 28.0);
}

// the same line without the halo, for the small rune marks
float mark(float d, float w, float aa) {
	// aa is the size of a pixel taken from the radius, which has no jump: the distance d
	// jumps from one rune cell to the next, and its own fwidth would draw a hairline there
	return 1.0 - smoothstep(w - aa, w + aa, abs(d));
}

// distance to the edge of a regular polygon of n sides and inner radius rad
float polygon(vec2 p, float n, float rad, float turn) {
	float a = atan(p.y, p.x) + turn;
	float seg = TAU / n;
	return cos(floor(0.5 + a / seg) * seg - a) * length(p) - rad;
}

void fragment() {
	vec4 node_tint = COLOR;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * spin;
	float v = 0.0;

	// the rings draw themselves around the circle as `appear` rises
	// (the front of the sweep is soft, or it cuts the glow on a straight line)
	float turn = fract(a / TAU + 0.25);
	float sweep = 1.0 - smoothstep(appear * 1.6 - 0.07, appear * 1.6, turn);
	// the start of the stroke is soft too, until the ring has closed
	sweep *= mix(smoothstep(0.0, 0.05, turn), 1.0, smoothstep(0.95, 1.05, appear * 1.6));
	v += stroke(r - 0.92, line_width * 1.4) * sweep;
	v += stroke(r - 0.72, line_width) * sweep;
	v += stroke(r - 0.30, line_width) * smoothstep(0.25, 0.42, appear);

	// rune marks between the two outer rings: each cell holds a bar, a dot or nothing
	float count = floor(runes + 0.5);   // a whole number of marks, or the last one is cut
	float ra = fract((a + t) / TAU) * count;
	float cell = floor(ra);
	vec2 q = vec2(fract(ra) - 0.5, (r - 0.82) / 0.1);
	float kind = hash(cell + 3.0);
	float px = max(fwidth(p.x), fwidth(p.y)) + 1e-4;
	float bar_end = 0.3 + 0.4 * hash(cell + 7.0);
	float bar = mark(q.x * TAU * r / count, line_width * 0.8, px) * (1.0 - smoothstep(bar_end * 0.1 - px, bar_end * 0.1 + px, abs(r - 0.82)));
	float dot = mark(length(vec2(q.x * TAU * r / count, r - 0.82)) - 0.012, line_width * 0.7, px);
	float show = step(cell / count, appear * 1.3 - 0.3);
	v += (kind < 0.55 ? bar : (kind < 0.8 ? dot : 0.0)) * show;

	// the star: two polygons half a step apart, turning the other way
	float n = float(star_points);
	float grow = smoothstep(0.35, 1.0, appear);
	float inside = step(r, 0.72);
	v += stroke(polygon(p, n, 0.36 * grow, -t * 0.6), line_width) * inside * grow;
	v += stroke(polygon(p, n, 0.36 * grow, -t * 0.6 + PI / n), line_width) * inside * grow;

	// the core, breathing slowly
	v += stroke(r - 0.08 - 0.01 * sin(TIME * 2.0), line_width) * grow;
	v += glow * 0.25 * exp(-r * 6.0) * grow;

	// nothing reaches the border of the rect
	v *= 1.0 - smoothstep(0.96, 1.0, r);
	vec3 col = mix(color.rgb, vec3(1.0, 1.0, 1.0), clamp(v - 1.0, 0.0, 0.6));
	// the light goes in the alpha too: over a transparent viewport nothing but the lines is drawn
	vec3 light = col * min(v, 1.6) * node_tint.rgb;
	float a_out = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	COLOR = vec4(light / max(a_out, 1e-4), a_out * color.a * node_tint.a);
}
