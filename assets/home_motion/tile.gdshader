shader_type canvas_item;
uniform vec4 pigment: source_color = vec4(1.0, 0.07, 0.25, 1.0);
uniform float painted : hint_range(0.0, 1.0) = 0.0;
uniform bool clearing = false;
uniform bool rainbow_mode = false;
void fragment() {
	vec4 src = texture(TEXTURE, UV);
	// The real baked enamel already contains lighting, bevels and diagonal stripes.
	// Tint only the tile sprite; the ivory tray and its shadow are completely separate.
	float light = dot(src.rgb, vec3(0.72, 0.18, 0.10));
	float saturated = smoothstep(0.14,0.69,light);
	float neutral_luma = smoothstep(0.11,0.89,light);
	vec3 slate = mix(vec3(.047,.071,.124), vec3(.285,.327,.425), neutral_luma);
	slate += vec3(.28) * pow(smoothstep(.76,1.,light), 2.0);
	float sheen = pow(clamp(min(src.g,src.b), 0.0, 1.0), 3.0);
	vec3 ink = pigment.rgb;
	float diagonal = (UV.x + UV.y*1.05);
	float band = smoothstep(.42,.57,fract(diagonal*4.5));
	if (rainbow_mode) {
		float hue = fract(diagonal*.52 + .025);
		ink = clamp(abs(fract(vec3(hue)+vec3(1.,.667,.333))*6.-3.)-1.,.14,.96);
	}
	vec3 colored = ink * mix(.32,1.,smoothstep(.12,.93,light)) * (.87 + .16*band);
	colored = mix(colored, vec3(1.0,.99,.96), sheen*.86);
	// Keep the original reference paint for Raspberry; other equipped paints preserve its relief.
	float is_raspberry = 1.0 - smoothstep(.03,.13,length(pigment.rgb - vec3(.97,.12,.29)));
	colored=mix(colored,src.rgb,is_raspberry*.78);
	float distance_from_contact = length((UV - vec2(.53,.43))*vec2(.94,1.));
	float radius = mix(-.025,.81,painted);
	float paint_mask = 1.0 - smoothstep(radius-.024,radius+.019,distance_from_contact);
	float wet_edge = exp(-850.0*pow(distance_from_contact-radius,2.0)) * sin(3.14159*painted);
	if (clearing) wet_edge *= .18;
	COLOR = vec4(mix(slate,colored,paint_mask) + wet_edge*.16*paint_mask, src.a);
}
