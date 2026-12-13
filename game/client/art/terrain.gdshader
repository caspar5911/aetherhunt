shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform vec4 moss_dark : source_color = vec4(0.10,0.22,0.18,1.0);
uniform vec4 moss_light : source_color = vec4(0.27,0.40,0.27,1.0);
uniform vec4 earth_color : source_color = vec4(0.43,0.37,0.26,1.0);
// (a world may pull its area colours toward one tone: rgb, and alpha as the strength; 0 keeps the forest greens)
uniform vec4 region_override : source_color = vec4(0.0,0.0,0.0,0.0);
uniform sampler2D surface_detail : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float surface_metres = 8.0;
uniform float relief_strength : hint_range(0.0,1.0) = 0.6;
uniform int route_count = 0;
uniform vec4 routes_a[8];
uniform vec4 routes_b[8];
uniform int area_count = 0;
uniform vec4 areas[8];
uniform vec2 camp_center = vec2(0.0);
uniform float camp_size = 0.0;
uniform float pool_size = 0.0;
uniform vec2 pool_center = vec2(-9.0,-6.0);
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float segment_distance(vec2 p,vec2 a,vec2 b) {
 vec2 d=b-a; return length(p-a-d*clamp(dot(p-a,d)/max(dot(d,d),0.001),0.0,1.0));
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=world_pos.xz;
 float broad=noise(p*0.16)*0.65+noise(p*0.47)*0.24+noise(p*1.7)*0.11;
 vec3 grass=mix(moss_dark.rgb,moss_light.rgb,smoothstep(0.15,0.85,broad));
 float walk_margin=-10000.0;
 float nest_mask=0.0;
 vec3 regional=grass;
 float nearest=10000.0;
 for(int i=0;i<8;i++){if(i>=area_count)break;
  float dist=length(p-areas[i].xy);
  walk_margin=max(walk_margin,areas[i].z-dist);
  float weight=1.0-smoothstep(areas[i].z*.45,areas[i].z+2.0,dist+noise(p*.35)*1.4);
  vec3 tint=vec3(.24,.34,.24);
  if(areas[i].w>0.5 && areas[i].w<1.5)tint=vec3(.36,.43,.23);
  if(areas[i].w>1.5 && areas[i].w<2.5)tint=vec3(.14,.28,.24);
  if(areas[i].w>2.5 && areas[i].w<3.5)tint=vec3(.20,.37,.28);
  if(areas[i].w>3.5){tint=vec3(.31,.28,.18);nest_mask=weight;}
  tint=pow(tint,vec3(2.2));
  tint=mix(tint,region_override.rgb,region_override.a);
  if(dist-areas[i].z<nearest){nearest=dist-areas[i].z;regional=mix(grass,tint*(.65+broad*.8),weight*.65);}
 }
 grass=regional;
 float path=0.0;
 for(int i=0;i<8;i++) {if(i>=route_count)break;
  float dist=segment_distance(p,routes_a[i].xy,routes_b[i].xy);
  if(area_count>0)walk_margin=max(walk_margin,routes_a[i].w-dist);
  float width=routes_a[i].z+noise(p*0.4)*0.7;
  path=max(path,1.0-smoothstep(width-0.65,width+1.15,dist));
 }
 if(camp_size>0.0)path=max(path,1.0-smoothstep(camp_size-1.3,camp_size+1.5,length(p-camp_center)+noise(p*0.5)*0.8));
 vec3 dirt=earth_color.rgb*(0.86+noise(p*1.8)*0.22);
 float pebble=smoothstep(0.91,0.97,noise(p*5.5));
 dirt=mix(dirt,vec3(0.45,0.46,0.38),pebble*0.28);
 path=max(path,nest_mask*.7);
 ALBEDO=mix(grass,dirt,path);
 float verge=0.0;
 if(area_count>0){
  verge=1.0-smoothstep(-1.0,1.8,walk_margin);
  vec3 leaf_bed=pow(vec3(.13,.21,.17),vec3(2.2))*(.8+broad*.4);
  float leaf=smoothstep(.77,.9,noise(p*vec2(3.5,8.0)));
  leaf_bed=mix(leaf_bed,pow(vec3(.31,.32,.19),vec3(2.2)),leaf*.3);
  ALBEDO=mix(ALBEDO,leaf_bed,verge*.85);
 }
 if(pool_size>0.0){float mud=1.0-smoothstep(pool_size-.8,pool_size+.8,length(p-pool_center)+noise(p*1.1)*.5);ALBEDO=mix(ALBEDO,vec3(.15,.20,.16)*(0.9+noise(p*2.0)*.2),mud);}
 // Linear data samples: no source_color conversion on packed controls or encoded world normals.
 vec2 surface_uv=p/surface_metres;
 vec4 detail=texture(surface_detail,surface_uv);
 ALBEDO*=mix(.45+1.0*detail.r,.50+.94*detail.g,path);
 float litter=detail.b*(.32+.28*path+.40*verge);
 vec3 leaf_colour=pow(vec3(.47,.37,.19),vec3(2.2))*(.8+.3*detail.g);
 ALBEDO=mix(ALBEDO,leaf_colour,litter*.85);
 ROUGHNESS=mix(.85+.10*detail.a,.79+.14*detail.a,path);
 vec3 authored_normal=texture(surface_relief,surface_uv).rgb*2.0-1.0;
 vec3 world_normal=normalize(mix(vec3(0,1,0),authored_normal,relief_strength));
 NORMAL=normalize((VIEW_MATRIX*vec4(world_normal,0.0)).xyz);
}
