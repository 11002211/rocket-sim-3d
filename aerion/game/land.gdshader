shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform bool sea;
uniform int zone;
uniform vec3 sun;
uniform vec3 sun_color;
uniform vec3 horizon;
uniform vec3 zenith;
uniform float storm;
uniform vec2 cloud_drift;
uniform vec2 cloud_shift;
uniform float cloud_scale;
uniform sampler2D coast_height:filter_linear,repeat_disable;
varying vec3 p;
varying vec2 coast_uv;
void vertex(){
 coast_uv=vec2(0.);
 if(sea){
  // Map the water plane to world.gd's cubic grid, including the outer skirt.
  vec2 grid=round(VERTEX.xz*(144./8000.));
  vec2 t=grid/140.;
  vec2 pos=grid*7.+t*t*t*6700.;
  VERTEX.xz=mix(pos,sign(grid)*8000.,step(vec2(142.),abs(grid)));
  coast_uv=(grid+140.5)/281.;
 }
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float g(vec2 v){return texture(grain,v).r;}
void fragment(){
 vec2 q=p.xz;
 vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
 vec2 uv_cloud=q*cloud_scale+cloud_shift+TIME*cloud_drift;
 float density=.53*g(uv_cloud)+.25*g(uv_cloud*2.26)+.095+.15*storm;
 float cover=smoothstep(.435,.63,density);
 float direct=(1.-cover)*(1.-storm*.8);
 float facing=max(dot(-eye,sun),0.);
 float gold=facing*facing;
 gold*=gold;
 float a=g(q*.0007);
 vec3 col;
 vec3 glow=vec3(0.);
 if(sea){
  vec2 drift=TIME*vec2(.013,.023);
  float w1=g(q*vec2(.013,.076)+drift)-.5;
  float w2=g(q*vec2(.061,.019)-drift*.73)-.5;
  vec2 ripple=vec2(w2+.36*w1,w1-.28*w2)*(.21+.13*storm);
  vec3 wave=normalize(vec3(ripple.x,1.,ripple.y));
  NORMAL=mat3(VIEW_MATRIX)*wave;
  vec2 packed_height=texture(coast_height,coast_uv).rg;
  float bottom=dot(packed_height,vec2(256.,1.))*(255./32.)-256.;
  float depth_m=max(p.y-bottom,0.);
  float shallow=1.-smoothstep(.3,18.,depth_m);
  float crest=.44+.2*sin(TIME*1.43+q.x*.08+q.y*.06)+.56*(w1+w2);
  float foam=(1.-smoothstep(.05,.52,abs(depth_m-crest)))*(.46+.38*w2);
  col=mix(vec3(.027,.155,.252),vec3(.049,.295,.355),a);
  col=mix(col,vec3(.10,.49,.47),shallow);
  col=mix(col,vec3(.86,.93,.9),foam);
  vec3 reflected=reflect(-eye,wave);
  float fresnel=pow(1.-clamp(dot(wave,eye),0.,1.),4.);
  vec3 sky=mix(horizon,zenith,smoothstep(0.,.84,reflected.y));
  float shine=clamp(dot(reflected,sun),0.,1.);
  float path=pow(shine,96.);
  float reflection=(.055+.69*fresnel)*(1.-foam);
  col*=1.-reflection;
  glow=sky*reflection+sun_color*direct*(path*(.21+path*.82)+gold*.055)*(1.-foam);
  SPECULAR=.14;
  ROUGHNESS=.22+.12*storm+.38*foam;
 }else{
  float n=g(q*.017);
  float b=g(q*.005);
  float f=g(q*.09);
  vec3 grass=mix(vec3(.19,.30,.178),vec3(.53,.49,.295),smoothstep(.23,.85,a*.53+b*.27+n*.2));
  float slope=1.-abs(normalize(cross(dFdx(p),dFdy(p))).y);
  vec3 rock=mix(vec3(.125,.136,.141),vec3(.38,.325,.263),b*.65+n*.35);
  float rocky=smoothstep(.075,.35,slope+.13*a);
  col=mix(grass,rock,rocky);
  float snow=smoothstep(460.,615.,p.y+130.*a-340.*slope);
  if(zone==5){col=mix(vec3(.65,.393,.23),vec3(.884,.703,.403),a*.5+b*.5);}
  if(zone==7){col=mix(vec3(.64,.736,.829),vec3(.94,.97,.98),a*.5+b*.5);}
  if(zone==1){snow=max(snow,smoothstep(120.,340.,p.y+100.*a));}
  if(zone==6){col*=vec3(.73,1.1,.78);}
  if(zone==3){col*=vec3(1.18,.98,.85);}
  float track=1.-smoothstep(.5,2.3,abs(abs(q.x)-1.12));
  float strip=(1.-smoothstep(11.,15.,abs(q.x)))*(1.-smoothstep(635.,651.,abs(q.y)));
  col=mix(col,vec3(.46,.405,.285)+vec3(.086*g(q*vec2(.41,.015))),strip*(.38+.39*track));
  float beach=1.-smoothstep(-11.,-6.,p.y+2.*b);
  col=mix(col,vec3(.74,.8,.84),snow*(1.-strip));
  col=mix(col,vec3(.855,.77,.56),beach);
  float apron=1.-smoothstep(14.,16.,abs(abs(q.x)-44.));
  float strip2=1.-smoothstep(320.,330.,abs(q.y));
  vec2 slab=abs(fract(q*.1875)-.5);
  float seams=smoothstep(.477,.5,max(slab.x,slab.y));
  vec3 stone=vec3(.40,.389,.351)*(.86+.16*f+.18*n-.155*seams);
  col=mix(col,stone,apron*strip2);
  float patch=g(floor(q*vec2(.008,.014))*.081);
  col=mix(col,col*mix(vec3(.64,.76,.69),vec3(1.35,1.15,.79),patch),smoothstep(110.,305.,abs(q.x))*(1.-smoothstep(.02,.14,slope)));
  float micro=g(q*1.9)-.5;
  col*=.9875+.095*micro;
  col*=.69+.23*f+.21*n;
  float concrete=apron*strip2;
  float paved=max(strip,concrete);
  col+=col*vec3(.087,.045,-.04)*(f-.5)*direct*(1.-paved);
  float rough=mix(.93,.77,rocky);
  rough=mix(rough,.68,zone==7 ? 1. : snow);
  rough=mix(rough,.54+.21*b,beach);
  rough=mix(rough,.87-.12*track,strip);
  rough=mix(rough,.72+.15*seams,concrete);
  ROUGHNESS=clamp(rough+.10*micro+.07*(n-.5),.45,1.);
 }
 // Add low-altitude directional tint before the common Environment fog.
 float range_m=length(VERTEX);
 float haze=smoothstep(170.,2750.,range_m)*mix(.29,.105,smoothstep(40.,950.,p.y));
 vec3 cool=mix(zenith,horizon,.44)*vec3(.79,.93,1.08);
 vec3 air=mix(cool,sun_color,clamp(gold*(1.-.85*storm),0.,1.));
 vec3 shade=vec3(.235,.19,.125)*cover*(1.-.55*storm);
 ALBEDO=col*(1.-shade)*(1.-haze);
 EMISSION=mix(glow,air,haze);
}
