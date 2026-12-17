shader_type canvas_item;

void fragment() {
 vec2 fringe=abs(UV*2.0-1.0);
 float edge=smoothstep(.74,1.0,max(fringe.x,fringe.y));
 COLOR=vec4(1.0,.17,.32,edge*.40)*COLOR;
}
