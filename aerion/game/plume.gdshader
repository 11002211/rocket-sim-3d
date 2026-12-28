shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform sampler2D noise_tex:repeat_enable,filter_linear_mipmap;
uniform vec3 tint;
uniform float age;
uniform float power;
uniform float seed;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 q=UV-0.5;
 if(dot(q,q)>.25){discard;}
 vec2 v=UV*.142+vec2(seed,age*.062);
 float billow=.64*texture(noise_tex,v).r+.28*texture(noise_tex,v*2.3).r+.08*texture(noise_tex,v*6.2).r;
 float mask=1.-smoothstep(.09,.47,length(q)+.47*(billow-.49));
 ALBEDO=tint*(1.24-.7*billow-UV.y*.12);
 ALPHA=clamp(power*mask*1.75,0.,1.);
}
