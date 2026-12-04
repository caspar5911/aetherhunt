shader_type spatial;
render_mode diffuse_burley,  cull_disabled;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 glow_color : source_color = vec4(0.0);
uniform float roughness_value = 0.88;
uniform float cutaway : hint_range(0.0,1.0) = 0.0;
uniform float cut_height = 1.1;
uniform float specular_value=0.12;
uniform bool use_surface=false;
uniform bool use_normal=false;
uniform sampler2D surface_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_strength=0.55;
varying float world_height;
void vertex(){world_height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;}
void fragment() {
 // Stable screen-space dithering stays in the opaque depth pipeline on Mobile and Compatibility.
 float threshold=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
 if(threshold<cutaway*smoothstep(cut_height-.1,cut_height+.35,world_height))discard;
 vec4 surface=use_surface ? texture(surface_map,UV) : vec4(1.0);
 ALBEDO=base_color.rgb*surface.rgb;
 if(use_normal){NORMAL_MAP=texture(normal_map,UV).rgb;NORMAL_MAP_DEPTH=normal_strength;}
 SPECULAR=specular_value;
 EMISSION=glow_color.rgb;
 ROUGHNESS=roughness_value*surface.a;
}
