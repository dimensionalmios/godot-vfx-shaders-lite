shader_type canvas_item;

// A stylised 2D waterfall. Put it on a tall ColorRect: broad sheets of water in two shades,
// white streaks racing down, foam at the top and at the bottom. The sides swell and thin as the water
// runs down, so the fall never looks like a cut-out rectangle. The ColorRect colour tints or fades it.
// MIT. Dimension Almios. The full version (crisp or soft shades, a fall that plunges under
// a water surface, lakes, sea, rain, lava and ice to go with it) is in Water and Liquids FX.

uniform float speed : hint_range(0.0, 8.0) = 4.5;
uniform float sheets : hint_range(2.0, 12.0) = 5.0;       // broad sheets across the fall
uniform float streaks : hint_range(0.0, 1.0) = 0.6;       // amount of white falling streaks
uniform vec4 water : source_color = vec4(0.45, 0.72, 0.95, 0.9);
uniform vec4 water_dark : source_color = vec4(0.18, 0.42, 0.70, 0.95);
uniform vec4 foam : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float foam_top : hint_range(0.0, 1.0) = 0.6;
uniform float foam_bottom : hint_range(0.0, 1.0) = 0.7;
uniform float edge_wobble : hint_range(0.0, 0.3) = 0.1;  // how much the sides waver
uniform float edge_foam : hint_range(0.0, 1.0) = 0.0;     // a band of lighter water and a foam line along the sides (0: none)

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

// a hard step, anti-aliased over one pixel
float edge(float v) {
	float aa = min(fwidth(v), 0.25) + 1e-4;
	return smoothstep(-aa, aa, v);
}

void fragment() {
	vec4 node_tint = COLOR;
	float t = TIME * speed;
	float aspect = fwidth(UV.y) / max(fwidth(UV.x), 1e-5);   // rect width / height

	// the sides: lobes of water that travel down with the fall and widen toward the bottom.
	// The rect keeps a margin on each side for them, so nothing is cut by the rect itself.
	float amount = min(edge_wobble / max(aspect, 0.2), 0.14);   // never more than a seventh of the width
	float px = fwidth(UV.x);
	float spread = mix(0.45, 1.0, smoothstep(0.0, 0.8, UV.y)) * smoothstep(0.0, 0.06, UV.y);
	// (they move down at the speed of the sheets: sides that waver on their own read as jelly)
	float fall = t * 0.35 / 0.6;
	float wl = vnoise(vec2((UV.y - fall) * 2.5, 1.3)) * 0.65 + vnoise(vec2((UV.y - fall) * 7.0, 4.1)) * 0.35;
	float wr = vnoise(vec2((UV.y - fall) * 2.5, 7.9)) * 0.65 + vnoise(vec2((UV.y - fall) * 7.0, 9.6)) * 0.35;
	float margin = amount * 0.55 + 1.5 * px;
	float left = margin - (wl - 0.5) * amount * spread;
	float right = 1.0 - margin + (wr - 0.5) * amount * spread;
	// the top pours over a curved lip: lower at the sides than in the middle
	float across = UV.x * 2.0 - 1.0;
	float top_y = 0.035 * across * across * across * across;
	float inside = edge(UV.x - left) * edge(right - UV.x) * edge(UV.y - top_y);
	// the sheets and the streaks fall straight; near a side they hand over to a band of
	// lighter water that follows the side, so nothing inside is cut by it
	float u = UV.x;
	float side = min(UV.x - left, right - UV.x);         // distance to the nearer side

	// broad sheets: each column has its own shade and drifts slowly
	float sway = (vnoise(vec2(UV.y * 1.5 - t * 0.15, 2.0)) - 0.5) * 0.6;
	float sheet = vnoise(vec2(u * sheets + sway, UV.y * 0.6 - t * 0.35));
	vec3 col = mix(water_dark.rgb, water.rgb, edge(sheet - 0.5));
	col = mix(col, mix(water.rgb, foam.rgb, 0.35), edge(sheet - 0.72));

	// streaks: threads of white water in lanes, each lane with its own width, speed and length.
	// The lanes sway a little as they fall, and each thread thins and fades at both ends.
	float meander = (vnoise(vec2(u * aspect * 3.0, UV.y * 2.5 - t * 0.6)) - 0.5) * 0.7;
	vec2 sp = vec2(u * aspect * 30.0 + meander, UV.y);
	float cell = floor(sp.x);
	float lane = fract(sp.x) - 0.5;
	float width = mix(0.08, 0.24, hash(vec2(cell, 4.0)));
	float dash = vnoise(vec2(cell * 3.7, sp.y * mix(1.5, 3.5, hash(vec2(cell, 2.0)))
			- t * 1.4 * mix(1.0, 1.8, hash(vec2(cell, 8.0))) + hash(vec2(cell, 1.0)) * 10.0));
	float taper = clamp((dash - (0.68 - 0.2 * streaks)) / 0.16, 0.0, 1.0);
	float on = step(hash(vec2(cell, 6.0)), 0.4 + 0.5 * streaks) * step(0.01, streaks);
	// no streak in the outer band: half a streak against a side reads as a cut
	float keep = smoothstep(0.015, 0.05, side);
	float thread = edge(width * sqrt(taper) - abs(lane));
	col = mix(col, foam.rgb, thread * sqrt(taper) * on * keep * 0.85);

	// the side bands: lighter water of uneven width, with a thin foam line on the outside
	float rim_n = vnoise(vec2((UV.y - fall) * 6.0, 11.0 + step(0.5, u) * 5.0));
	// (narrow, and close to the water's own colour: a wide pale band washes the fall out)
	float band = edge((0.02 + 0.035 * rim_n) - side) * edge_foam;
	col = mix(col, mix(water.rgb, foam.rgb, 0.12), band);
	float rim = edge((0.006 + 0.02 * rim_n) - side) * edge_foam;
	col = mix(col, mix(water.rgb, foam.rgb, 0.75), rim);

	// foam: a bumpy lip at the top, a churning line and a little mist at the bottom
	float lip = 0.035 + 0.03 * vnoise(vec2(UV.x * aspect * 8.0 + t * 0.2, 3.0));
	col = mix(col, foam.rgb, edge(lip + top_y - UV.y) * foam_top);
	float up = 1.0 - UV.y;
	float bubbles = vnoise(vec2(UV.x * aspect * 10.0, t * 0.8)) * 0.07 + vnoise(vec2(UV.x * aspect * 25.0 - t, 5.0)) * 0.04;
	float churn = edge(0.06 + bubbles - up) * foam_bottom;
	float mist = smoothstep(0.25, 0.0, up) * 0.45 * foam_bottom;
	// spray: round drops thrown up from the landing, each on its own arc
	vec2 dp = vec2(UV.x * aspect * 14.0, 0.0);
	float dc = floor(dp.x);
	float life = fract(t * 0.22 * mix(0.7, 1.3, hash(vec2(dc, 3.0))) + hash(vec2(dc, 5.0)));
	float dy = mix(0.05, 0.16, hash(vec2(dc, 9.0))) * 4.0 * life * (1.0 - life);
	vec2 dd = vec2((fract(dp.x) - 0.5) / 14.0, up - 0.03 - dy);
	float drop = edge(0.011 * (1.0 - life) - length(dd)) * foam_bottom * step(0.3, hash(vec2(dc, 7.0)));
	col = mix(col, foam.rgb, max(max(churn, mist), drop));

	float alpha = mix(water_dark.a, water.a, edge(sheet - 0.5));
	// the foot melts into what is under it, unevenly, instead of ending on the straight bottom of the rect
	float foot = smoothstep(0.0, 0.03, up - 0.012 * vnoise(vec2(UV.x * aspect * 9.0, t * 0.6)));
	alpha = max(max(max(alpha, churn), max(rim, band * water.a)), drop) * inside * foot;
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0)) * node_tint;
}
