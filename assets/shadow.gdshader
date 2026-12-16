shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float strength = 0.29;
void fragment(){
 float f=length((UV-vec2(.52,.50))*2.0);
 ALBEDO=vec3(.38,.20,.12);
 ALPHA=pow(1.0-smoothstep(.05,.93,f),1.6)*strength;
}