shader_type canvas_item;
uniform float title_alpha = 1.;
uniform float title_scale = 1.;
uniform float title_lift = 0.;
uniform float stats_alpha = 1.;
uniform float stats_shift = 0.;
uniform float button_compression = 0.;
uniform bool hide_next = false;
uniform float sheen = -0.35;
varying vec4 tint;
void vertex() { tint=COLOR; }
vec3 cream(vec2 uv) {
 vec2 p=uv-vec2(.5,.47);
 float warm=smoothstep(.0,.68,length(p*vec2(.86,1.01)));
 return mix(vec3(1.,.946,.863),vec3(.982,.865,.749),warm);
}
void fragment(){
 vec3 raw=texture(TEXTURE,UV).rgb;
 vec2 anchor=vec2(.5,.117);
 vec2 p=(UV-anchor-vec2(0.,title_lift))/max(.1,title_scale)+anchor;
 float bounds=smoothstep(0.,.11,p.y)*(1.-smoothstep(.223,.239,p.y));
 float ground=(1.-smoothstep(.226,.236,UV.y));
 vec2 footer=UV-vec2(0.,stats_shift);
 float compress=(smoothstep(.832,.852,footer.y)*(1.-smoothstep(.929,.945,footer.y)))*button_compression;
 footer=vec2(.5+(footer.x-.5)*(1.+.075*compress),.881+(footer.y-.881)*(1.+.10*compress)-.003*compress);
 vec3 footer_art=texture(TEXTURE,footer).rgb;
 float next_zone=smoothstep(.844,.857,footer.y)*(1.-smoothstep(.939,.949,footer.y));
 if (hide_next) footer_art=mix(footer_art,cream(UV),max(next_zone,smoothstep(.930,.948,footer.y)));
 vec3 under=mix(cream(UV),footer_art,smoothstep(.834,.853,footer.y)*stats_alpha);
 vec3 art=texture(TEXTURE,p).rgb;
 float glow=exp(-pow((p.x+p.y*.30-sheen)*27.,2.));
 float gold=smoothstep(.15,.51,art.r-art.b)*smoothstep(.20,.49,art.g);
 art=mix(art,vec3(1.,.98,.78),glow*gold*.78);
 float cover=clamp(max(bounds, (1.-abs(title_scale-1.)*12.)*ground*.94),0.,1.);
 COLOR=vec4(mix(under,art,cover*title_alpha),1.)*tint;
}
