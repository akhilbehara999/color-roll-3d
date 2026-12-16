shader_type spatial;
render_mode cull_back;
uniform vec3 pigment_reflection = vec3(.74,.017,.091);
varying vec3 sphere_position;
void vertex(){
 // VERTEX is mesh-local: the fine vein belongs to the ceramic, not the camera.
 sphere_position=normalize(VERTEX);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 stone=normalize(sphere_position);
 float soft=pow(max(dot(n,normalize(vec3(-.38,.46,.92))),0.0),6.0);
 float stripe=exp(-30.0*pow(n.x+.30,2.0)-20.0*pow(n.y-.45,2.0))*step(0.0,n.z);
 float seam=dot(stone,normalize(vec3(.69,.36,.63)));
 seam+=.097*sin(stone.y*5.0+stone.z*2.4)+.024*sin(stone.x*10.0-stone.y*6.0);
 float feather=max(fwidth(seam),.008);
 float trace=1.-smoothstep(.023-feather,.045+feather,abs(seam));
 float thread=1.-smoothstep(.007-feather,.015+feather,abs(seam+.003));
 vec3 tint=mix(vec3(.95,.78,.71),vec3(1.0,.98,.95),soft);
 tint=mix(tint,vec3(.69,.62,.73),trace*.36);
 tint=mix(tint,vec3(.99,.93,1.0),thread*.26);
 vec3 board_normal=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
 float under=smoothstep(.04,.85,-dot(n,board_normal))*.22;
 tint=mix(tint,mix(vec3(.79,.68,.70),pigment_reflection,.42),under);
 ALBEDO=tint;
 ROUGHNESS=.22;
 SPECULAR=.82;
 METALLIC=.19;
 EMISSION=tint*(.07+stripe*.30);
}