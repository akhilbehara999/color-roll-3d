shader_type canvas_item;
// One compressed scenic plate, feathered around real gameplay bounds.
uniform sampler2D scenery : filter_linear;
uniform vec4 safe_rect = vec4(0.06, 0.26, 0.94, 0.85);
uniform float layout_mode = 0.0; // gameplay=0, preview=1, edge overlay=2
uniform float output_aspect = 0.4375;
uniform float scenery_aspect = 1.0;
uniform float focus_y = 0.43;
uniform float image_strength = 0.96;
uniform float clock_seconds = 0.0;
uniform float scene_kind = 0.0;
uniform float motion_amount = 0.0;
uniform float victory_progress = -1.0;

float oval(vec2 p, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.44, 1.0, length((p-center)/radius));
}

void fragment() {
	vec2 uv = UV;
	float hide_x = smoothstep(safe_rect.x - 0.12, safe_rect.x + 0.02, uv.x) *
		(1.0 - smoothstep(safe_rect.z - 0.02, safe_rect.z + 0.12, uv.x));
	float hide_y = smoothstep(safe_rect.y - 0.073, safe_rect.y + 0.014, uv.y) *
		(1.0 - smoothstep(safe_rect.w - 0.014, safe_rect.w + 0.083, uv.y));
	float mask = 1.0 - hide_x * hide_y;
	vec2 sample_uv = uv;
	if (layout_mode < 0.5) {
		// Reuse upper sky and lower foreground, never paint art under the tray.
		float split = (safe_rect.y + safe_rect.w) * 0.5;
		sample_uv.y = uv.y < split
			? mix(0.0, 0.53, clamp(uv.y / max(0.19, safe_rect.y), 0.0, 1.0))
			: mix(0.53, 1.0, clamp((uv.y - safe_rect.w) / max(0.16,1.0-safe_rect.w), 0.0, 1.0));
		// Bright art is allowed at the outer edges, not behind Level, hearts or Hint.
		float center_hud = smoothstep(0.12,0.28,uv.x) * (1.0-smoothstep(0.72,0.88,uv.x));
		float ui = smoothstep(0.028,0.074,uv.y)*(1.0-smoothstep(0.204,0.249,uv.y));
		ui = max(ui, smoothstep(0.81,0.87,uv.y)*(1.0-smoothstep(0.943,0.981,uv.y)));
		mask *= 1.0 - 0.68*center_hud*ui;
	} else if (layout_mode < 1.5) {
		float fit_x = min(1.0, output_aspect / scenery_aspect);
		float fit_y = min(1.0, scenery_aspect / output_aspect);
		sample_uv = vec2((uv.x-0.5)*fit_x + 0.5,(uv.y-focus_y)*fit_y+focus_y);
		mask = mix(0.24, 1.0, mask);
	} else if (layout_mode > 2.5) {
		// Windows: keep scenic art at its native aspect and fade behind the board.
		float fit_x = min(1.0,output_aspect/scenery_aspect);
		float fit_y = min(1.0,scenery_aspect/output_aspect);
		sample_uv = vec2((uv.x-0.5)*fit_x+0.5,(uv.y-0.5)*fit_y+0.5);
		mask = mix(0.08,0.68,mask);
	} else {
		float corner = 1.0 - smoothstep(0.11,0.31,min(uv.x,1.0-uv.x));
		float top = 1.0-smoothstep(0.04,0.18,uv.y);
		float bottom = smoothstep(0.85,0.99,uv.y);
		mask = max(top,bottom)*corner;
		sample_uv.y = uv.y < 0.5 ? clamp(uv.y*2.7,0.0,1.0) : clamp(1.0-(1.0-uv.y)*2.7,0.0,1.0);
	}
	vec2 motion = vec2(0.0);
	float sheen = 0.0;
	float t = clock_seconds;
	if (motion_amount > 0.0) {
		if (scene_kind < 0.5) {
			float flow = oval(sample_uv,vec2(.84,.61),vec2(.13,.38));
			float leaves = oval(sample_uv,vec2(.28,.05),vec2(.42,.24));
			float parrot = oval(sample_uv,vec2(.37,.49),vec2(.16,.26));
			motion.x += .009*leaves*sin(t*.92+sample_uv.x*8.0) + parrot*.003*sin(t*1.54);
			motion.y += .007*flow*sin(sample_uv.y*47.0-t*8.0);
			sheen += flow*(.012+.020*sin(sample_uv.y*62.0-t*4.6));
			if (victory_progress >= 0.0) {
				motion.x += parrot*.022*sin(victory_progress*3.14159)*(sample_uv.y-.3);
			}
		} else if (scene_kind < 1.5) {
			float planets = oval(sample_uv,vec2(.39,.61),vec2(.34,.36));
			float spiral = oval(sample_uv,vec2(.75,.16),vec2(.29,.25));
			motion.x += .006*planets*sin(t*.18+sample_uv.y*11.0) + .012*spiral*sin(t*.052);
		} else if (scene_kind < 2.5) {
			float turtle = oval(sample_uv,vec2(.56,.43),vec2(.33,.28));
			float reef = oval(sample_uv,vec2(.50,.96),vec2(.64,.28));
			motion.y += .011*turtle*sin(t*.85)+.005*reef*sin(sample_uv.x*36.0-t*.78);
			motion.x += .010*turtle*sin(t*.53);
			sheen += .024*sin(sample_uv.x*23.0+t*.55+sample_uv.y*6.0)*(1.0-smoothstep(.14,.52,sample_uv.y));
		} else if (scene_kind < 3.5) {
			float balloon = oval(sample_uv,vec2(.78,.49),vec2(.14,.24));
			float clouds = smoothstep(.72,.94,sample_uv.y);
			motion.y += .016*balloon*sin(t*.71);
			motion.x += .008*balloon*sin(t*.42) + .009*clouds*sin(t*.095+sample_uv.y*15.0);
			if (victory_progress >= 0.0) {
				sheen += .11*oval(sample_uv,vec2(victory_progress,.24),vec2(.22,.31))*sin(victory_progress*3.14159);
			}
		} else {
			float kite = max(oval(sample_uv,vec2(.70,.15),vec2(.16,.14)),oval(sample_uv,vec2(.91,.24),vec2(.09,.13)));
			float pool = oval(sample_uv,vec2(.5,.93),vec2(.28,.25));
			motion.x += .011*kite*sin(t*.72+sample_uv.y*14.0) + .005*pool*sin(t*.89+sample_uv.y*42.0);
			motion.y += .008*kite*sin(t*.65+sample_uv.x*9.0);
			sheen += .020*pool*sin(t*.82+sample_uv.y*39.0);
			if (victory_progress >= 0.0) { motion.y += kite*.027*sin(victory_progress*3.14159); }
		}
	}
	vec3 art = texture(scenery, clamp(sample_uv + motion*motion_amount,vec2(.001),vec2(.999))).rgb;
	art = clamp(art+sheen*motion_amount,0.0,1.0);
	COLOR = vec4(art, mask * image_strength * COLOR.a);
}
