shader_type spatial;
render_mode cull_back;
uniform float filled : hint_range(0.0,1.0) = 0.0;
uniform bool contrast_mode = false;
uniform float ripple = 0.0;
uniform float glaze = 0.0;
uniform bool wet = false;
uniform vec2 paint_dir = vec2(1.,0.);
void fragment(){
 vec3 ink=vec3(.114,.158,.236);
 vec3 paint=vec3(.74,.017,.091);
 float pattern=smoothstep(.30,.38,fract((UV.x+UV.y)*2.3));
 float top=step(.42, dot(NORMAL, (VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz));
 paint+=vec3(.116,.033,.046)*pattern*top;
 float noise=fract(sin(dot(floor(UV*367.0),vec2(127.1,311.7)))*43758.55);
 ink+=.009*(noise-.5)*top;
 if (contrast_mode) {
  ink=vec3(.047,.075,.125);
  paint=mix(vec3(.78,.002,.09),vec3(1.,.18,.39),pattern*top);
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
  + ripple*(vec3(.33,.12,.015)*seam+vec3(.067,.025,.005))
  + crest*vec3(.53,.106,.16)*top;
}
