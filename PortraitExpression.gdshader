shader_type canvas_item;
uniform vec2 mouth;
uniform float warmth;
float soft_spot(vec2 p, vec2 center, vec2 radius) {
	vec2 d = (p-center)/radius;
	return exp(-dot(d,d)*1.6);
}
void fragment() {
	vec2 p=UV;
	vec2 d=p-mouth;
	float corners=soft_spot(d,vec2(-.048,.003),vec2(.034,.019))+soft_spot(d,vec2(.048,-.005),vec2(.034,.019));
	p.y+=.014*warmth*corners;
	p.x-=sign(d.x)*.008*warmth*corners;
	vec4 ink=texture(TEXTURE,p);
	float cheeks=soft_spot(d,vec2(-.081,-.037),vec2(.039,.019))+soft_spot(d,vec2(.083,-.044),vec2(.039,.019));
	ink.rgb=mix(ink.rgb,vec3(.94,.42,.39),cheeks*.31*warmth);
	COLOR=ink;
}
