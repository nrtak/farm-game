shader_type canvas_item;
render_mode unshaded;

uniform sampler2D water_paint : source_color, repeat_enable, filter_linear;
uniform sampler2D limestone : source_color, repeat_enable, filter_linear;

float rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	// Distances are fractions of the visible pool height in either direction.
	float aspect = length(dFdy(UV)) / max(length(dFdx(UV)), 0.00001);
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	vec2 extent = vec2(aspect, 1.0) * 0.5;
	float deck = rounded_box(p, extent - 0.008, 0.055);
	float edge = rounded_box(p, extent - 0.071, 0.135);
	float aa = max(fwidth(edge), 0.001);
	vec3 grain = texture(limestone, p * 1.35).rgb;
	vec3 stone = vec3(0.83, 0.76, 0.62) + (grain - 0.5) * 0.12;
	stone *= mix(0.72, 1.0, smoothstep(0.004, 0.025, -deck));
	stone = mix(stone, vec3(0.98, 0.91, 0.74), 0.40 * (1.0 - smoothstep(0.0, 0.008, abs(deck + 0.027))));
	stone = mix(stone, vec3(0.45, 0.49, 0.40), 1.0 - smoothstep(0.0, 0.013, abs(edge)));

	float depth = smoothstep(0.0, 0.29, -edge);
	vec2 drift = vec2(sin(TIME * 0.31 + p.y * 9.0), cos(TIME * 0.25 + p.x * 6.0)) * 0.013;
	vec3 paint = texture(water_paint, p * 0.78 + drift).rgb;
	vec3 water = mix(vec3(0.60, 0.84, 0.74), vec3(0.19, 0.60, 0.59), depth);
	water += (dot(paint, vec3(0.24, 0.60, 0.16)) - 0.45) * 0.24;
	// Two broad submerged treads lead down from the promenade.
	float stair_x = max(abs(p.x - extent.x * 0.29) - extent.x * 0.20, 0.0);
	float stair_distance = length(vec2(stair_x, p.y - 0.44));
	water = mix(water, vec3(0.72, 0.85, 0.72), 0.48 * (1.0 - smoothstep(0.12, 0.125, stair_distance)));
	water = mix(water, vec3(0.82, 0.89, 0.75), 0.47 * (1.0 - smoothstep(0.065, 0.071, stair_distance)));
	vec2 inlet = (p - vec2(-0.52 * extent.x, -0.31)) * vec2(1.0, 1.7);
	float dist = length(inlet);
	float rings = pow(0.5 + 0.5 * cos(dist * 100.0 - TIME * 1.65), 9.0);
	water += vec3(0.16, 0.18, 0.14) * rings * (1.0 - smoothstep(0.025, 0.34, dist));
	water += 0.12 * (1.0 - smoothstep(0.003, 0.012, abs(edge + 0.019)));
	vec3 surface = mix(water, stone, smoothstep(-aa, aa, edge));
	COLOR = vec4(surface, 1.0 - smoothstep(-aa, aa, deck));
}
