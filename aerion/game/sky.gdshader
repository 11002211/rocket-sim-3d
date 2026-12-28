shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform vec3 horizon;
uniform vec3 zenith;
uniform vec3 overcast;
uniform float storm;
uniform float daylight;
uniform vec2 offset;
varying vec3 dir;
void vertex(){ dir=VERTEX; }
vec2 density(vec2 p){
 float a=texture(grain,p).r*.53;
 a+=texture(grain,p*2.26).r*.25;
 float base=a;
 a+=texture(grain,p*5.13).r*.13;
 a+=texture(grain,p*11.9).r*.06;
 return vec2(a+.15*storm,base);
}
void fragment(){
 vec3 d=normalize(dir);
 float h=max(d.y,0.);
 float s=max(dot(d,sun),0.);
 vec3 gold=vec3(1.,.68,.38);
 vec3 color=mix(horizon,zenith,1.-exp(-h*3.5));
 color+=gold*pow(s,12.)*.34+vec3(1.,.85,.65)*pow(s,180.)*.55+vec3(1.)*smoothstep(.99976,.9999,s);
 vec2 uv=d.xz/(.075+h)*.095+offset+TIME*vec2(.0008,.0003);
 vec2 layers=density(uv);
 float c=layers.x;
 vec2 edge=uv+sun.xz*.008;
 float rim=clamp((layers.y-texture(grain,edge).r*.53-texture(grain,edge*2.26).r*.25)*6.,-.15,.15);
 vec3 cloud=mix(vec3(1.,.986,.94),vec3(.39,.47,.58),smoothstep(.5,.74,c))*mix(vec3(.95,.71,.6),vec3(1.),daylight);
 cloud+=rim+gold*pow(s,7.)*.18;
 color=mix(color,cloud,smoothstep(.46,.605,c)*smoothstep(.002,.125,h));
 color=mix(color,overcast,storm*.52);
 ALBEDO=color;
}
