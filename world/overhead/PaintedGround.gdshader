shader_type canvas_item;
uniform sampler2D grass:repeat_enable,filter_linear_mipmap;
uniform sampler2D earth:repeat_enable,filter_linear_mipmap;
uniform vec4 routes[16];
uniform float widths[16];
uniform int count=0;
uniform float season=0.0;
uniform vec4 meadow_tone : source_color;
varying vec2 local_position;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){local_position=VERTEX;}
void fragment(){
 vec2 p=local_position;
 float distance_to_path=10000.0;
 for(int i=0;i<16;i++){
  if(i>=count)break;
  vec2 a=routes[i].xy,b=routes[i].zw;
  float t=clamp(dot(p-a,b-a)/max(dot(b-a,b-a),1.0),0.0,1.0);
  distance_to_path=min(distance_to_path,length(p-mix(a,b,t))-widths[i]);
 }
 float irregular=(noise(p*.012)-.5)*62.0+(noise(p*.055)-.5)*32.0+(noise(p*.19)-.5)*9.0;
 float worn=1.0-smoothstep(-8.0,12.0,distance_to_path+irregular);
 vec3 g=mix(texture(grass,p/400.0).rgb,meadow_tone.rgb,meadow_tone.a);
 vec3 e=texture(earth,p/500.0).rgb;
 // Grass and earth interlock in small clumps rather than dissolving in a band.
 vec3 color=mix(g,e,worn);
 float green=smoothstep(.015,.12,color.g-color.r)*smoothstep(.015,.12,color.g-color.b);
 float brightness=dot(color,vec3(.299,.587,.114));
 if(season>=.5 && season<1.5)color=mix(color,color*vec3(.96,1.01,.93),green*.65);
 else if(season>=1.5 && season<2.5)color=mix(color,vec3(brightness*1.3,brightness*.84,brightness*.46),green*.78);
 else if(season>=2.5)color=mix(color,vec3(.90,.94,.94),max(green*.86,smoothstep(.22,.55,brightness)*.28));
 float edge=min(min(p.x,1600.0-p.x),min(p.y,1200.0-p.y));
 COLOR=vec4(color,smoothstep(0.0,85.0,edge));
}
