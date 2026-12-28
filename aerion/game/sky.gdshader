shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform vec3 sun_color=vec3(1.,.86,.66);
uniform vec3 horizon;
uniform vec3 zenith;
uniform vec3 overcast;
uniform float storm;
uniform float daylight;
uniform vec2 offset;
uniform vec2 cloud_drift=vec2(.0008,.0003);
uniform vec2 cloud_shift;
uniform float cloud_scale=.00017;
uniform vec3 fog_color=vec3(.69,.79,.87);
uniform float fog_scatter=.14;
varying highp vec3 dir;
varying vec2 drift;
void vertex(){
 dir=VERTEX;
 drift=CAMERA_POSITION_WORLD.xz*cloud_scale+TIME*cloud_drift;
}
// A broad wind-stretched envelope shared by the sky and ground shadows.
float cloud_bank(vec2 uv){
 vec2 along=vec2(dot(uv,vec2(.936,.351)),dot(uv,vec2(-.351,.936)));
 float macro=texture(grain,along*vec2(.26,.45)+vec2(.38,.19)).r;
 float group=texture(grain,along*vec2(.63,.96)).r;
 return smoothstep(.405-.19*storm,.625-.16*storm,.73*macro+.27*group);
}
// Slice through a common cloud base and round each turret off at its own height.
float cloud_mass(vec2 uv,float level,float bank){
 vec2 p=uv+vec2(.013,-.007)*level;
 float lobes=texture(grain,p*1.42).r;
 float tufts=texture(grain,p*3.64+vec2(.047,.028)*level).r;
 float crown=.63*lobes+.27*tufts+.1*texture(grain,p*8.7).r;
 float top=smoothstep(.32,.75,crown)*(.33+.75*bank)+.17*storm;
 float base=smoothstep(.0,.09,level);
 return base*bank*smoothstep(.295,.51,crown+.15*storm)*(1.-smoothstep(top-.16,top+.07,level));
}
void fragment(){
 vec3 d=normalize(dir);
 float h=max(d.y,0.);
 float mu=clamp(dot(d,sun),-1.,1.);
 float forward=max(0.,mu);
 float dusk=1.-smoothstep(.04,.64,daylight);
 float clear_air=1.-.84*storm;

 // Single-scattering approximation: Rayleigh phase and normalized HG lobe (g=.82).
 float rayleigh=.75*(1.+mu*mu);
 float inv_mie=inversesqrt(.0324+1.64*(1.-mu));
 float mie=.005832*inv_mie*inv_mie*inv_mie;
 float height_mix=1.-exp(-3.38*h);
 float air_mass=exp(-5.2*h);
 vec3 gold=mix(sun_color,vec3(1.,.41,.16),.35*dusk);
 vec3 blue=zenith*vec3(.74,.92,1.14)*(.91+.13*rayleigh);
 blue=mix(blue,vec3(.061,.086,.175),storm*.63);
 vec3 low=mix(horizon,vec3(.95,.31,.145),dusk*(.26+.56*forward)*clear_air);
 vec3 sky=mix(low,blue,height_mix);
 sky+=clear_air*gold*(.27*pow(forward,8.)+.54*mie*smoothstep(.025,.2,h)+.21*dusk*air_mass);
 // Chord distance avoids thresholds that both round to 1 on mediump GPUs.
 vec3 separation=d-sun;
 float disc=1.-smoothstep(.00018,.00062,dot(separation,separation));
 sky+=mix(sun_color,vec3(1.),.56)*disc*1.45*clear_air*smoothstep(.02,.19,h);

 float horizon_fade=smoothstep(.02,.22,h);
 vec2 projected=d.xz*(.095/(.075+h));
 vec2 uv=projected+drift;
 // High ice filaments have a separate drift speed and much longer aspect ratio.
 vec2 ice=projected*2.6+drift*.64;
 ice=vec2(dot(ice,vec2(.93,.37)),dot(ice,vec2(-.37,.93)));
 ice.y+=.038*texture(grain,ice*.52).r;
 float veil=texture(grain,ice*vec2(.31,2.92)).r;
 float threads=texture(grain,ice*vec2(.79,14.3)).r;
 float cirrus=smoothstep(.47,.76,veil*.75+threads*.25)*(.15+.25*threads);
 sky=mix(sky,mix(vec3(.94,.98,1.),gold,dusk),cirrus*clear_air*horizon_fade);

 vec3 underside=mix(vec3(.24,.34,.49),vec3(.255,.176,.294),dusk);
 underside=mix(underside,overcast*vec3(.27,.35,.46),storm);
 vec3 cap=mix(vec3(1.08,1.04,.964),vec3(1.15,.64,.31),dusk);
 cap=mix(cap,vec3(.51,.59,.71),storm*.86);
 vec3 rim=mix(vec3(.98,.985,1.),gold,.35+.61*dusk);
 float scatter=(.12+.78*pow(forward,12.)+.37*mie)*clear_air;
 // Integrate opacity from the flat base up. Sunward extinction shades the lobes.
 vec3 cloud=vec3(0.);
 float transmission=1.;
 for(int i=0;i<10;i++){
  float level=(float(i)+.5)*.1;
  vec2 at=uv+projected*(level*.66);
  float bank=cloud_bank(at);
  float mass=cloud_mass(at,level,bank);
  vec2 light_uv=at+cloud_shift*.205;
  float shadow=cloud_mass(light_uv,level+.23,cloud_bank(light_uv));
  float light=clamp(.19+.75*level+.68*(mass-shadow)-.51*shadow,0.,1.);
  vec3 radiance=mix(underside,cap,light);
  radiance+=rim*scatter*(1.-shadow)*(1.-.72*mass);
  float opacity=1.-exp(-mass*(.78+.35*storm));
  cloud+=radiance*transmission*opacity;
  transmission*=1.-opacity;
 }
 vec3 color=mix(sky,sky*transmission+cloud,horizon_fade);
 vec3 haze=fog_color+sun_color*fog_scatter*pow(forward,10.)*.72*clear_air;
 ALBEDO=mix(haze,color,smoothstep(0.,.105,h));
}
