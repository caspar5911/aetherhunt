shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 glow_color : source_color = vec4(0.0);
uniform float roughness_value = 0.88;
uniform float cutaway : hint_range(0.0,1.0) = 0.0;
uniform float cut_height = 1.1;
varying float world_height;
void vertex(){world_height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;}
void fragment() {
 // Stable screen-space dithering stays in the opaque depth pipeline on Mobile and Compatibility.
 float threshold=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
 if(threshold<cutaway*smoothstep(cut_height-.1,cut_height+.35,world_height))discard;
 ALBEDO=base_color.rgb;
 EMISSION=glow_color.rgb;
 ROUGHNESS=roughness_value;
}
