shader_type canvas_item;
uniform float switches[4];
float ease_in_box(vec2 p,vec2 limits) {
 vec2 edge=abs(p);
 vec2 m=1.-smoothstep(limits-vec2(10.0),limits,edge);
 return m.x*m.y;
}
void fragment(){
 vec2 px=UV*vec2(830.,1895.);
 vec3 raw=texture(TEXTURE,UV).rgb;
 int row=int(clamp(floor((px.y-756.0)/197.0),0.0,3.0));
 float centers[4]=float[4](853.0,1049.0,1245.0,1443.0);
 float center=centers[row];
 float alpha=ease_in_box(px-vec2(677.,center),vec2(94.0,56.0));
 float original=row<2 ? 1.0:0.0;
 float on_value=switches[row];
 if(abs(on_value-original)>.001&&alpha>0.){
  float y_on=px.y-center+centers[0];
  float y_off=px.y-center+centers[2];
  vec3 on=texture(TEXTURE,vec2(UV.x,y_on/1895.)).rgb;
  vec3 off=texture(TEXTURE,vec2(UV.x,y_off/1895.)).rgb;
  vec3 target=mix(off,on,on_value);
  raw=mix(raw,target,alpha);
 }
 COLOR=vec4(raw,1.);
}