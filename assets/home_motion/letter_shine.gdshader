shader_type canvas_item;
uniform sampler2D letter_mask: filter_linear;
uniform float sweep = -1.;
void fragment() {
	vec4 base = texture(TEXTURE,UV);
	if (sweep >= 0.0) {
		float coverage=texture(letter_mask,UV).r;
		float diagonal = UV.x + (UV.y-.25)*.87;
		float center = mix(-.13,1.08,sweep);
		float light = exp(-3100.0*pow(diagonal-center,2.0))*.35;
		vec2 at=vec2(.824,.287);
		vec2 d=(UV-at)*vec2(1.,2.29);
		float flicker=exp(-pow((sweep-.94)/.024,2.0));
		float star = max(exp(-abs(d.x)*320.-abs(d.y)*109.),exp(-abs(d.x)*102.-abs(d.y)*360.))*flicker*.60;
		float veil=(light*sin(3.14159*sweep)+star)*coverage;
		base.rgb=mix(base.rgb,vec3(1.,.993,.906),clamp(veil,0.,.75));
	}
	COLOR=base;
}
