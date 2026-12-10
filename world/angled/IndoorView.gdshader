shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scenery : source_color, filter_linear, repeat_disable;
uniform vec4 paper : source_color = vec4(0.90, 0.87, 0.73, 1.0);
uniform vec4 shade : source_color = vec4(0.65, 0.75, 0.65, 1.0);

void fragment() {
	vec2 size = vec2(textureSize(scenery, 0));
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float relative = aspect / (size.x / size.y);
	vec2 uv = (SCREEN_UV - 0.5) * vec2(min(1.0, relative), min(1.0, 1.0 / relative)) + 0.5;
	vec2 d = 2.5 / size;
	vec3 paint = texture(scenery, uv).rgb * 0.40;
	paint += 0.15 * (texture(scenery, uv + vec2(d.x, d.y)).rgb + texture(scenery, uv - d).rgb
		+ texture(scenery, uv + vec2(d.x, -d.y)).rgb + texture(scenery, uv + vec2(-d.x, d.y)).rgb);
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	vec3 wash = mix(paper.rgb, shade.rgb, smoothstep(0.08, 1.04, SCREEN_UV.y) * 0.76);
	COLOR = vec4(mix(wash, mix(vec3(light), paint, 0.65), 0.28), 1.0);
}
