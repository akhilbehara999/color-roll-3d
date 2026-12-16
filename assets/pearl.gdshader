shader_type spatial;
render_mode cull_back;
uniform vec3 pigment_reflection = vec3(.74,.017,.091);
varying vec3 sphere_position;
void vertex(){
 // Mesh-local coordinates make the glaze band rotate with the ceramic.
 sphere_position=normalize(VERTEX);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 stone=normalize(sphere_position);
 float soft=pow(max(dot(n,normalize(vec3(-.38,.46,.92))),0.0),6.0);
 float stripe=exp(-30.0*pow(n.x+.30,2.0)-20.0*pow(n.y-.45,2.0))*step(0.0,n.z);
 // One curved, slightly tapered band makes both horizontal and vertical rolls readable.
 // Its varying width and cool edges give the rotation a direction without adding a decal.
 float seam=dot(stone,normalize(vec3(.70,.33,.63)));
 seam+=.128*sin(stone.y*4.6+stone.z*2.7)+.027*sin(stone.x*9.0-stone.y*5.0);
 float half_width=mix(.086,.133,.5+.5*sin(stone.z*2.7-stone.x*3.8+stone.y));
 float aa=clamp(fwidth(seam)*.65,.008,.050);
 float distance_from_band=abs(seam+.010);
 float band=1.-smoothstep(half_width-aa,half_width+aa,distance_from_band);
 float edge=band*smoothstep(half_width*.53,half_width*.93,distance_from_band);
 float glaze_core=band*(1.-smoothstep(.010,.039,abs(seam+.029)));
 vec3 tint=mix(vec3(.95,.78,.71),vec3(1.0,.98,.95),soft);
 vec3 silver_blue=mix(vec3(.31,.45,.64),vec3(.52,.65,.82),soft*.62);
 tint=mix(tint,silver_blue,band*.80);
 tint=mix(tint,vec3(.25,.39,.56),edge*.24);
 tint=mix(tint,vec3(.84,.92,1.0),glaze_core*.20);
 vec3 board_normal=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
 float under=smoothstep(.04,.85,-dot(n,board_normal))*.22;
 tint=mix(tint,mix(vec3(.79,.68,.70),pigment_reflection,.42),under);
 ALBEDO=tint;
 ROUGHNESS=.22;
 SPECULAR=.82;
 METALLIC=.19;
 EMISSION=tint*(.07+stripe*.30);
}