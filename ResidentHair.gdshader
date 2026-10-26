shader_type canvas_item;
uniform vec4 hair_color : source_color = vec4(0.3,0.5,0.7,1.0);
uniform vec4 frame_rect;
void fragment() {
 vec4 c = texture(TEXTURE, UV);
 vec2 local = (UV - frame_rect.xy) / frame_rect.zw;
 bool brown = c.r > c.g * 1.18 && c.g > c.b * 1.12 && c.r < 0.68 && c.b < 0.32;
 bool dark_hair = max(c.r,max(c.g,c.b)) < 0.30 && max(c.r,max(c.g,c.b)) > 0.07;
 bool hair_zone = local.y < 0.29 || (local.y < 0.43 && abs(local.x - 0.5) > 0.29);
 if (hair_zone && (brown || dark_hair)) c.rgb = hair_color.rgb * (0.60 + c.r);
 COLOR = c;
}
