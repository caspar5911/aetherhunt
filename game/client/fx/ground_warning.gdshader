shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform vec4 field_colour : source_color = vec4(0.74,0.16,0.08,0.12);
uniform vec4 fill_colour : source_color = vec4(1.0,0.38,0.12,0.32);
uniform vec4 border_colour : source_color = vec4(1.0,0.57,0.25,0.90);
void fragment() {
 float filled = 1.0-smoothstep(progress-0.012,progress+0.012,UV.x);
 vec4 field = mix(field_colour,fill_colour,filled);
 vec4 colour = mix(field,border_colour,UV.y);
 ALBEDO=colour.rgb;
 ALPHA=colour.a;
}
