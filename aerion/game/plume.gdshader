shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform sampler2D noise_tex:repeat_enable,filter_linear_mipmap;
uniform vec3 tint=vec3(.26,.27,.30);
uniform float age;
uniform float power=1.;
uniform float seed;
uniform int mode=0; // 0 soot/dust, 1 flame, 2 steam/trail
uniform vec3 sun=vec3(.5,.7,-.5);
uniform vec3 sun_color=vec3(1.,.86,.64);
uniform float storm;
varying vec3 light_view;
void vertex(){
 light_view=mat3(VIEW_MATRIX)*sun;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 q=UV-.5;
 float r2=dot(q,q)*4.;
 if(r2>=1.){discard;}
 vec2 v=UV*.147+vec2(seed,age*.093);
 float a=texture(noise_tex,v).r;
 float b=texture(noise_tex,v*2.43+vec2(.04*age,a*.034)).r;
 float c=texture(noise_tex,v*6.17+vec2(b*.051,age*.09)).r;
 float billow=.58*a+.29*b+.13*c;
 float edge=smoothstep(0.,.48,1.-r2);
 float volume=clamp(1.-r2+(billow-.52)*1.32,0.,1.);
 float mask=edge*smoothstep(.01,.81,volume)*smoothstep(.17,.53,billow+.09*(1.-r2));
 vec3 normal=normalize(vec3(q.x*2.,-q.y*2.,sqrt(1.-r2))+vec3(a-b,b-c,0.)*.74);
 float facing=dot(normal,light_view);
 float light=smoothstep(-.54,.79,facing+.23*(.5-UV.y)-.39*(a-.5));
 float rim=pow(r2,2.)*smoothstep(-.18,.85,facing);
 vec3 shadow=tint*vec3(.43,.50,.67);
 vec3 warm=tint*(.77+.46*sun_color)+sun_color*.082;
 vec3 smoke=mix(shadow,warm,light*(1.-.42*storm));
 smoke+=sun_color*rim*.54*(1.-.7*storm);
 smoke*=.79+.43*b;
 if(mode==2){
  float feather=smoothstep(0.,.72,1.-r2);
  float mist=clamp(.70+.38*(billow-.5),0.,1.);
  mask=feather*mist*(1.-.46*r2);
  ALBEDO=mix(smoke,tint,.79);
 }else if(mode==1){
  float temp=clamp(1.02-age*.91-.54*r2+.44*(billow-.5)+.13*q.y,0.,1.);
  vec3 fire=mix(smoke*.57,vec3(.89,.145,.012),smoothstep(.13,.39,temp));
  fire=mix(fire,vec3(1.18,.48,.04),smoothstep(.37,.68,temp));
  fire=mix(fire,vec3(1.36,.92,.42),smoothstep(.65,.94,temp));
  ALBEDO=fire;
 }else{
  ALBEDO=smoke;
 }
 ALPHA=clamp(mask*power*(mode==2 ? .76 : 1.42),0.,1.);
}
