shader_type spatial;
render_mode cull_back;
uniform float filled : hint_range(0.0,1.0) = 0.0;
uniform vec3 paint_tint = vec3(.74,.017,.091);
uniform bool rainbow_mode = false;
uniform bool contrast_mode = false;
uniform float ripple = 0.0;
uniform float glaze = 0.0;
uniform bool wet = false;
uniform vec2 paint_dir = vec2(1.,0.);
vec3 spectrum(float t) {
 vec3 berry=vec3(.74,.017,.091);
 vec3 mango=vec3(.86,.265,.034);
 vec3 gold=vec3(.92,.57,.047);
 vec3 mint=vec3(.025,.64,.298);
 vec3 ocean=vec3(.016,.40,.83);
 vec3 violet=vec3(.334,.083,.74);
 if (t<.20) { return mix(berry,mango,t*5.); }
 if (t<.40) { return mix(mango,gold,t*5.-1.); }
 if (t<.60) { return mix(gold,mint,t*5.-2.); }
 if (t<.80) { return mix(mint,ocean,t*5.-3.); }
 return mix(ocean,violet,t*5.-4.);
}
void fragment(){
 vec3 ink=vec3(.114,.158,.236);
 vec3 pigment=rainbow_mode ? spectrum(clamp(.5*(UV.x+UV.y),0.,1.)) : paint_tint;
 vec3 paint=pigment;
 float pattern=smoothstep(.30,.38,fract((UV.x+UV.y)*2.3));
 float top=step(.42, dot(NORMAL, (VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz));
 paint+=mix(pigment*.105,vec3(.226,.203,.219),.28)*pattern*top;
 float noise=fract(sin(dot(floor(UV*367.0),vec2(127.1,311.7)))*43758.55);
 ink+=.009*(noise-.5)*top;
 if (contrast_mode) {
  ink=vec3(.047,.075,.125);
  paint=mix(pigment*.84,mix(pigment,vec3(1.),.28),pattern*top);
 }
 float sheet=dot(UV-0.5,paint_dir)+0.49;
 float edge=filled*1.18-.09;
 float coat=wet ? 1.0-smoothstep(edge-.055,edge+.055,sheet) : filled;
 float crest=wet ? exp(-pow((sheet-edge)*21.,2.))*sin(clamp(filled,0.,1.)*3.14159) : 0.;
 float seam=smoothstep(.34,.48,max(abs(UV.x-.5),abs(UV.y-.5)));
 ALBEDO=mix(ink,paint,coat)*(1.-.24*seam)*(0.78+.22*top);
 ROUGHNESS=mix(.38,.19,coat)-.065*ripple-.04*glaze;
 SPECULAR=.58+.25*ripple;
 EMISSION=mix(vec3(.004,.006,.014),vec3(.038,.002,.008),coat)
  + ripple*(mix(vec3(.33,.12,.015),pigment*.42,.55)*seam + pigment*.10)
  + crest*(pigment*.57+vec3(.11,.096,.108))*top;
}
