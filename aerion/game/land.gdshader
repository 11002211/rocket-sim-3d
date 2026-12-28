shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2DArray albedo_arr: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray normal_arr: hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray rough_arr: hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform bool pbr_ready=false;
uniform bool sea;
uniform bool ridge=false;
uniform vec3 ridge_tint;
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
varying highp vec3 p;
varying vec3 w_norm;
varying vec2 coast_uv;
void vertex(){
 w_norm=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
 coast_uv=vec2(0.);
 if(sea){
  // Map the water plane to world.gd's cubic grid, including the outer skirt.
  vec2 grid=round(VERTEX.xz*(144./24000.));
  vec2 t=grid/140.;
  vec2 pos=grid*7.+t*t*t*22000.;
  VERTEX.xz=mix(pos,sign(grid)*24000.,step(vec2(142.),abs(grid)));
  coast_uv=(grid+140.5)/281.;
 }
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float g(vec2 v){return texture(grain,v).r;}
// Convert height derivatives to a tangent gradient in metres, without mesh tangents.
vec3 bump(vec3 normal,float relief){
 vec3 dx=dFdx(p), dy=dFdy(p);
 vec3 tx=cross(dy,normal), ty=cross(normal,dx);
 float det=dot(dx,tx);
 vec3 grad=(tx*dFdx(relief)+ty*dFdy(relief))*sign(det)/max(abs(det),1e-6);
 return normalize(normal-grad*inversesqrt(1.+dot(grad,grad)*3.));
}
// UVs increase down the image. Rotate the OpenGL normal back into the projection plane.
const mat2 ROT37=mat2(vec2(.7986355,.601815),vec2(-.601815,.7986355));
struct Surface {
 vec3 color;
 vec3 relief;
 float roughness;
};
Surface ground_sample(float id,vec2 uv,vec2 dx,vec2 dy,float scale,float detail,float blend,
                      vec3 fallback,float rough,vec3 u_axis,vec3 v_axis){
 if(!pbr_ready){return Surface(fallback,vec3(0.),rough);}
 float macro_scale=scale*.2;
 vec3 macro_uv=vec3(ROT37*uv*macro_scale,id);
 vec2 mx=ROT37*dx*macro_scale;
 vec2 my=ROT37*dy*macro_scale;
 vec3 base=textureGrad(albedo_arr,macro_uv,mx,my).rgb;
 if(detail<=0.){return Surface(base,vec3(0.),rough);}
 vec3 near_uv=vec3(uv*scale,id);
 vec2 nx=dx*scale;
 vec2 ny=dy*scale;
 vec3 close_color=textureGrad(albedo_arr,near_uv,nx,ny).rgb;
 vec2 n=textureGrad(normal_arr,near_uv,nx,ny).rg*2.-1.;
 vec2 m=textureGrad(normal_arr,macro_uv,mx,my).rg*2.-1.;
 float r=textureGrad(rough_arr,near_uv,nx,ny).r;
 float wide_r=textureGrad(rough_arr,macro_uv,mx,my).r;
 vec2 slope=mix(vec2(m.x,-m.y)*ROT37,vec2(n.x,-n.y),blend);
 return Surface(mix(base,close_color,blend*detail),
                (u_axis*slope.x+v_axis*slope.y)*detail,
                mix(rough,mix(wide_r,r,blend),detail));
}
void accumulate(inout Surface dst,Surface src,float weight,vec3 tint){
 dst.color+=src.color*tint*weight;
 dst.relief+=src.relief*weight;
 dst.roughness+=src.roughness*weight;
}
// A broad wind-stretched envelope shared by the sky and ground shadows.
float cloud_bank(vec2 uv){
 vec2 along=vec2(dot(uv,vec2(.936,.351)),dot(uv,vec2(-.351,.936)));
 float macro=texture(grain,along*vec2(.26,.45)+vec2(.38,.19)).r;
 float group=texture(grain,along*vec2(.63,.96)).r;
 return smoothstep(.405-.19*storm,.625-.16*storm,.73*macro+.27*group);
}
void fragment(){
 vec2 q=p.xz;
 vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
 vec2 uv_cloud=q*cloud_scale+cloud_shift+TIME*cloud_drift;
 float crown=.66*g(uv_cloud*1.42)+.34*g(uv_cloud*3.64);
 float cover=cloud_bank(uv_cloud)*smoothstep(.31,.58,crown+.15*storm);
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
  vec3 normal=normalize(w_norm);
  if(normal.y<0.) normal=-normal;
  float slope=1.-abs(normal.y);
  float range_m=length(VERTEX);
  float detail=1.-smoothstep(1150.,1800.,range_m);
  float b=g(q*.004);
  float blend=mix(.24,.84,smoothstep(.22,.78,b));
  // Derivatives are computed before the per-biome branches for stable mip levels.
  vec3 dx=dFdx(p), dy=dFdy(p);
  float rocky=ridge ? 1. : smoothstep(.065,.34,slope+.095*a);
  // Fold horizontal beds slowly, with fine gullies running down the rock face.
  float bed=p.y+58.*(a-.5)+12.*(b-.5)+dot(q,vec2(.026,-.018));
  float layers=g(vec2(dot(q,vec2(.0006,.0004)),bed*.007));
  float phase=bed*.19+layers*3.;
  float band=sin(phase)*(1.-smoothstep(1.,3.14,fwidth(phase)));
  vec2 erosion=q*mat2(vec2(.81,.59),vec2(-.59,.81));
  float cracks=1.-smoothstep(.012,.085,abs(g(erosion*vec2(.013,.003)+vec2(b*.087,p.y*.0008))-.48));
  float relief=4.8*layers+.43*band-1.15*cracks+1.6*b;
  vec3 detailed=bump(normal,relief);

  float cold=smoothstep(100.,760.,p.y+215.*(a-.5));
  vec3 strata=mix(vec3(1.16,.97,.79),vec3(.77,.93,1.17),cold);
  strata*=.81+.41*layers+.082*band-.16*cracks;
  float strip=(1.-smoothstep(11.,15.,abs(q.x)))*(1.-smoothstep(635.,651.,abs(q.y)));
  // West apron and three runway exits, with the service lanes along the terminal.
  float apron=(1.-smoothstep(49.,51.,abs(q.x+73.)))*(1.-smoothstep(333.,337.,abs(q.y)));
  float exit_z=min(abs(q.y),abs(abs(q.y)-285.));
  float taxi=(1.-smoothstep(7.,9.,exit_z))*(1.-smoothstep(9.,11.,abs(q.x+19.)));
  float service=(1.-smoothstep(4.1,4.5,abs(q.x+34.)))*(1.-smoothstep(316.,320.,abs(q.y)));
  float concrete=max(apron,taxi)*(1.-strip)*(1.-service);
  strip=max(strip,service);
  float track=1.-smoothstep(.5,2.3,abs(abs(q.x)-1.12));
  float seams=smoothstep(.477,.5,max(abs(fract(q.x*.1875)-.5),abs(fract(q.y*.1875)-.5)));
  seams*=1.-smoothstep(.22,.65,fwidth(q.x*.1875)+fwidth(q.y*.1875));
  float beach=ridge ? 0. : 1.-smoothstep(-11.,-6.,p.y+2.*b);
  float elevation=p.y+95.*(a-.5)-180.*slope;
  float snow=zone==1 ? smoothstep(120.,340.,elevation) : smoothstep(460.,615.,elevation);
  if(zone==7){snow=1.;}
  snow*=1.-smoothstep(.24,.55,slope);
  float natural=1.-strip-concrete;
  float inland=natural*(1.-beach);
  float rock_weight=inland*(1.-snow)*rocky;
  float soil=inland*(1.-snow)*(1.-rocky);
  float sand=natural*beach+(zone==5 ? soil : 0.);
  const vec3 X=vec3(1.,0.,0.);
  const vec3 Y=vec3(0.,1.,0.);
  const vec3 Z=vec3(0.,0.,1.);
  Surface ground=Surface(vec3(0.),vec3(0.),0.);
  if(soil>0. && zone!=5){
   vec3 grass=mix(vec3(.19,.30,.178),vec3(.53,.49,.295),smoothstep(.23,.85,a*.6+b*.4));
   vec3 tint=vec3(1.);
   if(zone==6){tint=vec3(.73,1.1,.78);}
   if(zone==3){tint=vec3(1.18,.98,.85);}
   // Patchwork crops on the terraced farmland. Leave the village and roads clear.
   vec2 field=q-vec2(4260.,3960.);
   if(abs(field.x)<490. && abs(field.y)<438. && abs(field.y)>147.){
    vec2 parcel=field/vec2(132.,94.);
    vec2 id=floor(parcel);
    vec2 margin=abs(fract(parcel)-.5);
    float crop=fract(sin(dot(id,vec2(17.91,31.43)))*751.14);
    float rows=cos(field.x*2.31+field.y*.17)*(1.-smoothstep(60.,640.,range_m));
    vec3 crop_color=mix(vec3(.69,1.19,.61),vec3(1.74,1.34,.59),crop);
    float hedge=smoothstep(.46,.49,max(margin.x,margin.y));
    tint*=mix(crop_color*(1.+.065*rows),vec3(.52,.71,.46),hedge);
   }
   accumulate(ground,ground_sample(0.,q,dx.xz,dy.xz,.045,detail,blend,grass,.93,X,Z),soil,tint);
  }
  if(rock_weight>0.){
   vec3 rock=mix(vec3(.125,.136,.141),vec3(.38,.325,.263),b);
   if(zone==5){strata*=vec3(1.3,.9,.67);}
   if(zone==7){strata*=vec3(1.,1.08,1.19);}
   if(ridge){strata*=mix(vec3(1.),ridge_tint*1.8,.65);}
   // Ease into side projections at cliffs, with no planar seam at the threshold.
   vec3 weights=normal*normal;
   weights.y*=1.-.78*smoothstep(.25,.54,slope);
   weights=mix(Y,weights/dot(weights,vec3(1.)),smoothstep(.21,.31,slope));
   if(weights.y>0.){
    accumulate(ground,ground_sample(1.,q,dx.xz,dy.xz,.052,detail,blend,rock,.79,X,Z),rock_weight*weights.y,strata);
   }
   if(weights.x>0.){
    accumulate(ground,ground_sample(1.,p.yz,dx.yz,dy.yz,.052,detail,blend,rock,.79,Y,Z),rock_weight*weights.x,strata);
   }
   if(weights.z>0.){
    accumulate(ground,ground_sample(1.,p.xy,dx.xy,dy.xy,.052,detail,blend,rock,.79,X,Y),rock_weight*weights.z,strata);
   }
  }
  if(sand>0.){
   vec3 tint=zone==5 ? vec3(1.12,.91,.75) : vec3(1.);
   accumulate(ground,ground_sample(2.,q,dx.xz,dy.xz,.075,detail,blend,vec3(.855,.77,.56),.71,X,Z),sand,tint);
  }
  if(snow*inland>0.){
   vec3 tint=zone==7 ? vec3(.88,.95,1.04) : vec3(.94,.98,1.);
   accumulate(ground,ground_sample(3.,q,dx.xz,dy.xz,.063,detail,blend,vec3(.79,.84,.9),.68,X,Z),snow*inland,tint);
  }
  if(strip>0.){
   Surface road=ground_sample(4.,q,dx.xz,dy.xz,.16,detail,blend,vec3(.15,.15,.14),.87,X,Z);
   float dash=1.-smoothstep(1.4,1.55,abs(mod(q.y,7.)-3.5));
   float line=1.-smoothstep(.07,.13,abs(q.x+34.));
   road.color=mix(road.color,vec3(.88,.83,.69),dash*line*service);
   road.roughness-=.095*track;
   accumulate(ground,road,strip,vec3(1.-.17*track+.12*(b-.5)));
  }
  if(concrete>0.){
   Surface slab=ground_sample(5.,q,dx.xz,dy.xz,.1875,detail,blend,vec3(.4,.389,.351),.74,X,Z);
   float guide=1.-smoothstep(.13,.2,exit_z);
   slab.color=mix(slab.color,vec3(.91,.61,.09),guide*(1.-smoothstep(27.,30.,-q.x)));
   slab.roughness+=.11*seams;
   accumulate(ground,slab,concrete,vec3(1.-.21*seams));
  }
  vec3 tangent=ground.relief-normal*dot(ground.relief,normal);
  vec3 perturbed_world_normal=normalize(mix(normal,detailed,rock_weight*.64)+tangent*.66);
  NORMAL=normalize(mat3(VIEW_MATRIX)*perturbed_world_normal);
  ROUGHNESS=clamp(ground.roughness,.38,.98);
  col=ground.color*(1.+natural*(.26*(a-.5)+.14*(b-.5)));
 }
 // One distance curve for land, water, ridges and city, applied by Environment.
 vec3 shade=vec3(.235,.19,.125)*cover*(1.-.55*storm);
 ALBEDO=col*(1.-shade);
 EMISSION=glow;
}
