shader_type canvas_item;
uniform bool original_number = false;
uniform bool original_label = true;
float rect(vec2 p,vec2 a,vec2 b,vec2 blur) {
 vec2 k=smoothstep(a-blur,a,p)*(1.-smoothstep(b,b+blur,p));
 return k.x*k.y;
}
void fragment() {
 vec3 src=texture(TEXTURE,UV).rgb;
 // Cover only the areas with baked-in state. Leave the supplied buttons intact.
 vec3 cream=mix(vec3(1.,.953,.883),vec3(.986,.862,.746),smoothstep(.0,.86,length((UV-vec2(.49,.49))*vec2(1.,1.6))));
 float live=rect(UV,vec2(.020,.247),vec2(.980,.833),vec2(.06,.034));
 if (!original_number) live=max(live,rect(UV,vec2(.586,.097),vec2(.758,.150),vec2(.020,.018)));
 if (!original_label) live=max(live,rect(UV,vec2(.344,.068),vec2(.652,.090),vec2(.034,.006)));
 live=max(live,rect(UV,vec2(.0,.862),vec2(1.,.978),vec2(.015,.030)));
 COLOR=vec4(mix(src,cream,live),1.);
}
