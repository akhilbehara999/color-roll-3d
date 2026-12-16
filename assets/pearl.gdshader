shader_type spatial;
render_mode cull_back;
void fragment(){
 vec3 n=normalize(NORMAL);
 float soft=pow(max(dot(n,normalize(vec3(-.38,.46,.92))),0.0),6.0);
 float stripe=exp(-30.0*pow(n.x+.30,2.0)-20.0*pow(n.y-.45,2.0))*step(0.0,n.z);
 vec3 tint=mix(vec3(.95,.75,.68),vec3(1.0,.97,.93),soft);
 ALBEDO=tint;
 ROUGHNESS=.22;
 SPECULAR=.82;
 METALLIC=.19;
 EMISSION=tint*(.07+stripe*.30);
}