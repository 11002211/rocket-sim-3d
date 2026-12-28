shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform float storm;
uniform float daylight;
uniform vec2 offset;
varying vec3 dir;
void vertex(){ dir=VERTEX; }
float density(vec2 p){
 float a=texture(grain,p).r*.53;
 a+=texture(grain,p*2.26).r*.25;
 a+=texture(grain,p*5.13).r*.13;
 a+=texture(grain,p*11.9).r*.06;
 return a+.15*storm;
}
void fragment(){
 vec3 d=normalize(dir);
 float h=max(d.y,0.);
 float s=max(dot(d,sun),0.);
 vec3 gold=vec3(1.,.68,.38);
 vec3 horizon=mix(vec3(.96,.68,.46),vec3(.84,.89,.91),daylight);
 vec3 zenith=mix(vec3(.082,.16,.30),vec3(.052,.246,.46),daylight);
 vec3 color=mix(horizon,zenith,1.-exp(-h*3.5));
 color+=gold*pow(s,12.)*.34+vec3(1.,.85,.65)*pow(s,180.)*.55+vec3(1.)*smoothstep(.99976,.9999,s);
 vec2 uv=d.xz/(.075+h)*.095+offset+TIME*vec2(.0008,.0003);
 float c=density(uv);
 float rim=clamp((c-density(uv+sun.xz*.008))*6.,-.15,.15);
 vec3 cloud=mix(vec3(1.,.986,.94),vec3(.39,.47,.58),smoothstep(.5,.74,c))*mix(vec3(.95,.71,.6),vec3(1.),daylight);
 cloud+=rim+gold*pow(s,7.)*.18;
 color=mix(color,cloud,smoothstep(.46,.605,c)*smoothstep(.002,.125,h));
 color=mix(color,vec3(.28,.35,.43),storm*.52);
 ALBEDO=color;
}
