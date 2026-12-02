shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(.35,.82,.92,.8);
uniform float opacity = 1.0;
uniform vec2 center = vec2(0.0);
uniform float radius = 1.0;
varying vec2 ground;
void vertex(){ ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
 vec2 p=(ground-center)/max(radius,.01);
 float d=length(p);
 float edge=smoothstep(.91,.96,d)*(1.0-smoothstep(.985,1.0,d));
 float inner=smoothstep(.70,.72,d)*(1.0-smoothstep(.74,.76,d));
 float spokes=pow(abs(sin(atan(p.y,p.x)*6.0)),24.0)*smoothstep(.8,.82,d)*(1.0-smoothstep(.88,.9,d));
 float pulse=.9+.1*sin(TIME*2.5);
 ALBEDO=tint.rgb;
 ALPHA=tint.a*opacity*(.07+edge*.85+inner*.35+spokes*.5)*pulse;
}
