shader_type spatial;
render_mode cull_back;

uniform vec4 base_ink : source_color = vec4(.65,.25,.10,1.);
uniform vec4 second_ink : source_color = vec4(.4,.17,.09,1.);
uniform bool split_ink = false;
uniform float division = -.11;
uniform float fabric = 0.;
uniform float rough = .39;
uniform float gloss = .45;
uniform float flex = 0.;
uniform float elbow_offset = -.13;
uniform bool skin_bend = false;
varying vec3 sculpt_pos;

void vertex() {
	sculpt_pos=VERTEX;
	if (skin_bend) {
		float y=VERTEX.y-elbow_offset;
		float z=VERTEX.z;
		float w=1.-smoothstep(-.058,.058,y);
		float b=w*flex;
		float c=cos(b);
		float s=sin(b);
		VERTEX.y=elbow_offset+y*c-z*s;
		VERTEX.z=y*s+z*c;
		vec2 n=vec2(NORMAL.y*c-NORMAL.z*s,NORMAL.y*s+NORMAL.z*c);
		NORMAL=normalize(vec3(NORMAL.x,n));
	}
}

void fragment() {
	float twill=(sin((UV.x*78.+UV.y*36.)*6.283)*sin((UV.y*93.-UV.x*19.)*6.283))*.5+.5;
	float rib=sin(UV.x*71.1)*.5+.5;
	float cloud=sin(sculpt_pos.x*84.+sculpt_pos.y*64.)*sin(sculpt_pos.z*63.-sculpt_pos.x*29.)*.5+.5;
	float cloth=fabric*(.51*twill+.31*rib+.18*cloud);
	float tidy=split_ink ? smoothstep(division-.003,division+.003,sculpt_pos.y) : 1.;
	vec3 pigment=mix(second_ink.rgb,base_ink.rgb,tidy);
	float relief=.94+cloud*.105-(cloth-.5*fabric)*.14;
	ALBEDO=pigment*relief;
	ROUGHNESS=rough+cloth*.14;
	SPECULAR=gloss;
}
