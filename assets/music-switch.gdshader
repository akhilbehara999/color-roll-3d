shader_type canvas_item;
uniform vec4 sample_box;
varying vec4 tint;
void vertex() { tint=COLOR; }
void fragment() {
 vec2 p=UV/TEXTURE_PIXEL_SIZE;
 vec2 edges=min(p-sample_box.xy,sample_box.zw-p);
 float clip=smoothstep(0.,8.,min(edges.x,edges.y));
 COLOR=texture(TEXTURE,UV)*tint*vec4(1.,1.,1.,clip);
}
