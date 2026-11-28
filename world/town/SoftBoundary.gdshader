shader_type canvas_item;
uniform float season = 0.0;
varying vec2 local_point; void vertex(){local_point=VERTEX-vec2(120.0,1050.0);}
void fragment() {
	// Fragment COLOR already contains the texture and canvas tint.
	vec4 original = COLOR;
	vec3 c = original.rgb;
	float green = smoothstep(0.015,0.12,c.g-c.r) * smoothstep(0.015,0.12,c.g-c.b);
	float brightness = dot(c,vec3(0.299,0.587,0.114));
	float water = smoothstep(0.05,0.18,c.b-c.r);
	if (season < 0.5) c = c;
	else if (season < 1.5) c = mix(c,c*vec3(0.96,1.01,0.93),green*0.65);
	else if (season < 2.5) {
		vec3 autumn = vec3(brightness*1.3,brightness*0.84,brightness*0.46);
		c = mix(c,autumn,green*0.78);
	} else {
		float exposed = smoothstep(0.22,0.55,brightness);
		float snow = max(green*0.86,exposed*0.28)*(1.0-water);
		c = mix(c,vec3(0.90,0.94,0.94),snow);
	}
	vec2 raw=vec2((local_point.x*.48-local_point.y*.58)/.5984,(local_point.y*.86+local_point.x*.32)/.5984);
 float edge=min(min(raw.x-165.0,1900.0-raw.x),min(raw.y-275.0,1585.0-raw.y));
 float wear=sin(raw.x*.071+sin(raw.y*.045))*12.0+sin(raw.y*.093)*9.0;
 COLOR = vec4(c,original.a*smoothstep(0.0,250.0,edge+wear));
}
