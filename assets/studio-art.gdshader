shader_type canvas_item;
uniform sampler2D clean;
uniform float hold = 0.0;
uniform float streak = -1.0;
uniform float sheen = 0.0;
uniform bool isolated = false;
void fragment(){
 float node_alpha=COLOR.a;
 vec4 front=texture(TEXTURE,UV);
 vec3 bg=texture(clean,UV).rgb;
 float content=smoothstep(.039,.19,length(front.rgb-bg));
 float lower=mix(.617,.570,smoothstep(.47,.94,UV.x));
 float limit=smoothstep(.292,.305,UV.y)*(1.0-smoothstep(lower-.004,lower+.003,UV.y));
 float left=mix(.215,.016,smoothstep(.337,.47,UV.y));
 float right=mix(.837,.995,smoothstep(.365,.51,UV.y));
 limit*=smoothstep(left-.008,left,UV.x)*(1.0-smoothstep(right,right+.008,UV.x));
 limit*=1.0-smoothstep(.57,.603,UV.y)*smoothstep(.67,.785,UV.x);
 float star=smoothstep(.095,.108,UV.x)*(1.0-smoothstep(.258,.271,UV.x))*smoothstep(.269,.277,UV.y)*(1.0-smoothstep(.345,.350,UV.y));
 float drops=smoothstep(.718,.729,UV.x)*(1.0-smoothstep(.868,.876,UV.x))*smoothstep(.264,.273,UV.y)*(1.0-smoothstep(.324,.333,UV.y));
 limit=max(limit,max(star,drops));
 float band=exp(-pow((UV.x+UV.y*.42-streak)*13.5,2.0));
 float colorful=smoothstep(.16,.37,length(front.rgb-vec3(dot(front.rgb,vec3(.333)))));
 front.rgb=mix(front.rgb,vec3(1.),band*sheen*limit*colorful*.28);
 if (isolated) {
   COLOR=vec4(front.rgb,node_alpha*content*limit);
 } else { COLOR=vec4(front.rgb,node_alpha*hold); }
}