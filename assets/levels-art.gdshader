shader_type canvas_item;
uniform float states[24];
float rounded(vec2 p,vec2 b,float r){
 vec2 q=abs(p)-b+r;
 return min(max(q.x,q.y),0.0)+length(max(q,0.0))-r;
}
void fragment(){
 vec2 px=UV*vec2(830.,1894.);
 vec3 raw=texture(TEXTURE,UV).rgb;
 int col=int(clamp(floor((px.x-34.)/128.),0.,5.));
 int row=int(clamp(floor((px.y-470.)/387.),0.,3.));
 int n=row*6+col;
 float target=states[n];
 float pictured=row==0 ? 1.0 : n==6 ? 2.0 : 0.0;
 float bx=34.+float(col)*128.;
 float by=497.+float(row)*386.5;
 vec2 pad=px-vec2(bx,by);
 vec3 out_rgb=raw;
 if(abs(target-pictured)>.4&&pad.x>=-12.&&pad.x<128.&&pad.y>=-7.&&pad.y<144.){
  float red=smoothstep(.09,.24,raw.r-raw.g)*smoothstep(.10,.29,raw.r-raw.b);
  // Preserve the modelled reference highlights and diffuse shadows when changing state.
  if(pictured==1.0){
   float level=clamp(raw.r*.79+raw.g*.21,0.,1.);
   vec3 cream=mix(vec3(.72,.47,.28),vec3(1.,.944,.86),smoothstep(.29,.84,level));
   float in_center=smoothstep(6.,14.,pad.x)*(1.-smoothstep(109.,120.,pad.x));
   in_center*=smoothstep(4.,13.,pad.y)*(1.-smoothstep(110.,126.,pad.y));
   float recolor=target==2.0 ? red*in_center : red;
   out_rgb=mix(raw,cream,recolor);
   float a=smoothstep(.38,.72,min(raw.g,raw.b));
   if(pad.x>23.&&pad.x<102.&&pad.y>18.&&pad.y<76.){
    out_rgb=mix(out_rgb,target==2.0?vec3(.80,.055,.20):vec3(.15,.23,.35),a);
   }
   if(pad.x>29.&&pad.x<103.&&pad.y>76.&&pad.y<113.){
    vec3 side=texture(TEXTURE,vec2((bx+18.)/830.,UV.y)).rgb;
    float simple=clamp(side.r*.82+side.g*.18,0.,1.);
    vec3 blank=mix(vec3(.72,.47,.28),vec3(1.,.944,.86),smoothstep(.29,.84,simple));
    float seam=smoothstep(29.,38.,pad.x)*(1.-smoothstep(94.,103.,pad.x))*smoothstep(76.,82.,pad.y)*(1.-smoothstep(108.,113.,pad.y));
    out_rgb=mix(out_rgb,blank,seam);
   }
  }else if(pictured==2.0&&target==0.0){
   vec3 cream=mix(vec3(.72,.49,.30),vec3(1.,.944,.86),smoothstep(.18,.88,raw.r));
   out_rgb=mix(raw,cream,red);
   if(pad.x>26.&&pad.x<102.&&pad.y>31.&&pad.y<91.)out_rgb=mix(out_rgb,vec3(.16,.24,.36),red);
  }else{
   vec2 q=(pad-vec2(63.,65.))/vec2(127.,130.);
   float edge=rounded(q,vec2(.475,.478),.235);
   float bubble=1.0-smoothstep(-.035,.013,edge);
   float hue=1.0-smoothstep(.22,.58,max(raw.r,max(raw.g,raw.b)));
   float surf=smoothstep(.42,1.,raw.r);
   vec3 berry=mix(vec3(.63,.02,.159),vec3(1.,.254,.44),surf);
   if(target==1.0){
    out_rgb=mix(raw,mix(berry,vec3(1.,.968,.895),hue),bubble);
   }else if(target==2.0){
    float ring=smoothstep(-.115,-.062,edge)*bubble;
    out_rgb=mix(raw,berry,ring);
    if(pad.x>23.&&pad.x<104.&&pad.y>26.&&pad.y<97.)out_rgb=mix(out_rgb,vec3(.82,.025,.17),hue);
   }
  }
 }
 if(states[6]<.5&&px.x>151.&&px.x<174.&&px.y>877.&&px.y<1035.){
  float spill=smoothstep(.13,.32,raw.r-raw.g)*smoothstep(.17,.33,raw.r-raw.b);
  vec3 cream=mix(vec3(.72,.49,.30),vec3(1.,.944,.86),smoothstep(.18,.88,raw.r));
  out_rgb=mix(out_rgb,cream,spill);
 }
 COLOR=vec4(out_rgb,1.);
}