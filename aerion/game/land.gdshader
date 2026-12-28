shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform bool sea;
uniform int zone;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float g(vec2 v){return texture(grain,v).r;}
void fragment(){
 vec2 q=p.xz;
 float a=g(q*.0007);
 float n=g(q*.017);
 vec3 col;
 if(sea){
  float w=g(q*vec2(.013,.076)+TIME*.022)+g(q*vec2(.021,.18)-TIME*.015);
  col=mix(vec3(.058,.26,.365),vec3(.068,.38,.41),a)*(.78+w*.19);
  NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(.09*(n-.5),1.,(w-1.)*.16)),0.)).xyz);
  ROUGHNESS=.21;
 }else{
  float b=g(q*.005);
  float f=g(q*.09);
  vec3 grass=mix(vec3(.19,.30,.178),vec3(.53,.49,.295),smoothstep(.23,.85,a*.53+b*.27+n*.2));
  float slope=1.-abs(normalize(cross(dFdx(p),dFdy(p))).y);
  vec3 rock=mix(vec3(.125,.136,.141),vec3(.38,.325,.263),b*.65+n*.35);
  col=mix(grass,rock,smoothstep(.075,.35,slope+.13*a));
  if(zone==5){col=mix(vec3(.65,.393,.23),vec3(.884,.703,.403),a*.5+b*.5);}
  if(zone==7){col=mix(vec3(.64,.736,.829),vec3(.94,.97,.98),a*.5+b*.5);}
  if(zone==1){col=mix(col,vec3(.76,.84,.89),smoothstep(120.,340.,p.y+100.*a));}
  if(zone==6){col*=vec3(.73,1.1,.78);}
  if(zone==3){col*=vec3(1.18,.98,.85);}
  float track=1.-smoothstep(.5,2.3,abs(abs(q.x)-1.12));
  float strip=(1.-smoothstep(11.,15.,abs(q.x)))*(1.-smoothstep(635.,651.,abs(q.y)));
  col=mix(col,vec3(.46,.405,.285)+vec3(.086*g(q*vec2(.41,.015))),strip*(.38+.39*track));
  col=mix(col,vec3(.74,.8,.84),smoothstep(460.,615.,p.y+130.*a-340.*slope));
  col=mix(col,vec3(.855,.77,.56),1.-smoothstep(-11.,-6.,p.y+2.*b));
  float apron=1.-smoothstep(14.,16.,abs(abs(q.x)-44.));
  float strip2=1.-smoothstep(320.,330.,abs(q.y));
  vec2 slab=abs(fract(q*.1875)-.5);
  float seams=smoothstep(.477,.5,max(slab.x,slab.y));
  vec3 stone=vec3(.40,.389,.351)*(.86+.16*f+.18*n-.155*seams);
  col=mix(col,stone,apron*strip2);
  float patch=g(floor(q*vec2(.008,.014))*.081);
  col=mix(col,col*mix(vec3(.64,.76,.69),vec3(1.35,1.15,.79),patch),smoothstep(110.,305.,abs(q.x))*(1.-smoothstep(.02,.14,slope)));
  col*=.94+.095*g(q*1.9);
  col*=.69+.23*f+.21*n;
  ROUGHNESS=.95;
 }
 ALBEDO=col;
}
