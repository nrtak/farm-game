shader_type canvas_item;
uniform vec2 mouth;
uniform float warmth;
uniform vec4 eyes;
uniform float eye_width = 0.0;
uniform float blink = 0.0;
uniform float breath = 0.0;
uniform vec4 portrait_region = vec4(0.0,0.0,1.0,1.0);
float soft_spot(vec2 p, vec2 center, vec2 radius) {
	vec2 d = (p-center)/radius;
	return exp(-dot(d,d)*1.6);
}
void fragment() {
	vec2 p=(UV-portrait_region.xy)/portrait_region.zw;
	p.y+=breath*(1.0-smoothstep(.18,.58,p.y));
	if (eye_width>0.0 && blink>0.0) {
		vec2 center=p.x<(eyes.x+eyes.z)*.5 ? eyes.xy : eyes.zw;
		vec2 offset=p-center;
		float side=1.0-smoothstep(eye_width*.62,eye_width,abs(offset.x));
		float lid=1.0-smoothstep(.014,.036,abs(offset.y));
		float dy=offset.y-.003*cos(offset.x*3.14/eye_width);
		p.y+=sign(dy)*min(abs(dy)*6.0,.024)*blink*side*lid;
	}
	vec2 d=p-mouth;
	float corners=soft_spot(d,vec2(-.048,.003),vec2(.034,.019))+soft_spot(d,vec2(.048,-.005),vec2(.034,.019));
	p.y+=.014*warmth*corners;
	p.x-=sign(d.x)*.008*warmth*corners;
	vec4 ink=texture(TEXTURE,portrait_region.xy+p*portrait_region.zw);
	float cheeks=soft_spot(d,vec2(-.081,-.037),vec2(.039,.019))+soft_spot(d,vec2(.083,-.044),vec2(.039,.019));
	ink.rgb=mix(ink.rgb,vec3(.94,.42,.39),cheeks*.31*warmth);
	COLOR=ink;
}
