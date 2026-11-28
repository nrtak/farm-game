shader_type canvas_item;
uniform int person_count = 0;
uniform vec4 people[8];
uniform float season = 0.0;
varying vec2 ground_position;
void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy * 0.5;
}
void fragment() {
	vec4 original = COLOR;
	vec3 c = original.rgb;
	float green = smoothstep(0.015,0.12,c.g-c.r) * smoothstep(0.015,0.12,c.g-c.b);
	float brightness = dot(c,vec3(0.299,0.587,0.114));
	float water = smoothstep(0.05,0.18,c.b-c.r);
	if (season >= 0.5 && season < 1.5) c = mix(c,c*vec3(0.96,1.01,0.93),green*0.65);
	else if (season >= 1.5 && season < 2.5) c = mix(c,vec3(brightness*1.3,brightness*0.84,brightness*0.46),green*0.78);
	else if (season >= 2.5) {
		float snow = max(green*0.86,smoothstep(0.22,0.55,brightness)*0.28)*(1.0-water);
		c = mix(c,vec3(0.90,0.94,0.94),snow);
	}
	float visibility = 1.0;
	for (int i=0; i<8; i++) {
		if (i>=person_count) break;
		vec2 distance_to_body=abs(ground_position-people[i].xy)/max(people[i].zw,vec2(1.0));
		float edge=max(distance_to_body.x,distance_to_body.y);
		visibility=min(visibility,mix(0.18,1.0,smoothstep(0.72,1.0,edge)));
	}
	COLOR=vec4(c,original.a*visibility);
}
