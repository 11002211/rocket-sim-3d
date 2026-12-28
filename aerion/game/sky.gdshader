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
varying vec3 dir;
varying vec2 drift;
void vertex(){
 dir=VERTEX;
 drift=CAMERA_POSITION_WORLD.xz*cloud_scale+TIME*cloud_drift;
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
 sky+=clear_air*gold*(.27*pow(forward,8.)+.85*mie+.21*dusk*air_mass);
 // Chord distance avoids thresholds that both round to 1 on mediump GPUs.
 vec3 separation=d-sun;
 float disc=1.-smoothstep(.00016,.00038,dot(separation,separation));
 sky+=mix(sun_color,vec3(1.),.56)*disc*2.3*clear_air;

 // Four density bands, one sunward gradient and one gap sample shared by a ray.
 vec2 projected=d.xz*(.095/(.075+h));
 vec2 uv=projected+drift;
 vec2 delta=projected-cloud_shift;
 vec2 radial=delta*inversesqrt(dot(delta,delta)+.000001);
 float base=texture(grain,uv).r;
 float mid=texture(grain,uv*2.26).r;
 float fine=texture(grain,uv*5.13).r;
 float detail=texture(grain,uv*11.9).r;
 float sunward=texture(grain,uv-radial*.016).r;
 float gap=texture(grain,cloud_shift+drift+radial*.165).r;
 float density=dot(vec4(base,mid,fine,detail),vec4(.53,.25,.13,.06))+.15*storm;
 float optical=smoothstep(.415,.73,density);
 float body=smoothstep(.435,.58,density)*smoothstep(.008,.135,h);
 float relief=clamp((base-sunward)*4.8+(fine-mid)*.45,-1.,1.);
 float exposed=clamp(.48+.56*relief-.58*optical,0.,1.);
 vec3 belly=mix(vec3(.215,.277,.397),vec3(.237,.144,.273),dusk);
 belly=mix(belly,overcast*vec3(.25,.30,.44),storm);
 vec3 lit=mix(vec3(1.,.965,.916),vec3(1.,.49,.244),dusk);
 lit=mix(lit,vec3(.51,.59,.71),storm*.89);
 vec3 cloud=mix(belly,lit,clamp(exposed+.39*(1.-optical),0.,1.));
 float lining=(1.-optical)*(.26+.74*max(relief,0.));
 cloud+=sun_color*clear_air*lining*(.26+1.62*pow(forward,10.)+2.3*mie);
 cloud*=.91+.18*detail;
 // Radial coordinates stay fixed along a shaft. Wind moves the occluding gaps.
 float gap_light=1.-smoothstep(.34,.58,gap+.09*storm);
 float fan=dot(radial,vec2(-sun.z,sun.x));
 float rays=gap_light*(.71+.18*sin(57.*fan)+.11*sin(104.*fan+gap*5.));
 rays*=smoothstep(.43,.96,mu)*smoothstep(.003,.09,h)*(1.-smoothstep(sun.y,sun.y+.15,h));
 sky+=gold*rays*clear_air*(.22+.22*dusk);
 vec3 color=mix(sky,cloud,body);
 vec3 haze=fog_color+sun_color*fog_scatter*pow(forward,8.)*clear_air;
 ALBEDO=mix(haze,color,smoothstep(0.,.105,h));
}
