// A shallow window has two separate depth planes. In local X, labels
// read left-to-right from all four pavements. Geometry stays in the
// same building multimesh as the underlying room.
uniform sampler2D stock_sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D card_sheet : filter_linear_mipmap_anisotropic, repeat_disable;

vec3 show_goods(vec3 room, float id, vec2 p, vec2 slope, float width, float pitch, float aa, float night) {
	float centre=floor((width-.60)*.25/pitch+.35)*pitch;
	float left_case=clamp(.25*width+.4,2.71,width*.5-1.56);
	vec2 slot=vec2(mod(id,4.),floor(id*.25));
	// Both cases sit well inside the side wall at every supported lot width.
	vec2 stock_at=p+slope*.46;
	vec2 card_at=p+slope*.172;
	vec2 item=vec2(stock_at.x+left_case,stock_at.y-1.202)/vec2(2.64,-1.32);
	float size=min(1.39,pitch-.21);
	vec2 board=(card_at-vec2(centre,1.29))/vec2(size,-.75*size);
	float goods=interior_rect(item,vec2(.493),aa*.5);
	float chalk=interior_rect(board,vec2(.493),aa*.71);
	vec2 sheet=vec2(4.,6.);
	vec2 item_uv=(slot+.5+clamp(item,vec2(-.491),vec2(.491)))/sheet;
	vec2 card_uv=(slot+.5+clamp(board,vec2(-.492),vec2(.492)))/sheet;
	vec4 product=texture(stock_sheet,item_uv,-.15);
	float ink=texture(card_sheet,card_uv,-.22).r;
	float bloom=.62+.5*smoothstep(.04,.43,stock_at.y);
	// Gentle top light fades toward either end of the display.
	float glow=1.27-.18*abs(item.x)-.23*item.y;
	vec3 walnut=art_color(vec3(.235,.117,.075));
	vec3 brass=art_color(vec3(.827,.576,.26));
	vec3 felt=art_color(mix(vec3(.034,.151,.146),vec3(.192,.082,.089),step(.5,fract(id*.32))));
	vec3 stock_light=vec3(1.03,.962,.865)*glow*(1.+.12*night);
	float base=interior_rect(stock_at-vec2(-left_case,.308),vec2(1.278,.312),aa);
	float wood=.91+.11*cos(61.*stock_at.x+2.*sin(14.*stock_at.y));
	room=mix(room,walnut*bloom*wood,base);
	room=mix(room,product.rgb*stock_light,goods*product.a);
	float wire=interior_rect(vec2(abs(board.x)-.32,board.y+1.),vec2(.006,.51),aa);
	room=mix(room,brass*.64,wire);
	float box=interior_rect(board,vec2(.533,.545),aa*.8);
	float moulding=interior_rect(board,vec2(.509,.512),aa*.8);
	float inner=interior_rect(board,vec2(.497,.501),aa*.8);
	room=mix(room,walnut*1.3,box);
	room=mix(room,brass*(.85-.27*board.y),moulding);
	room=mix(room,felt,inner);
	vec3 lettering=art_color(mix(vec3(1.,.961,.807),vec3(1.,.683,.196),step(board.y,-.043)));
	room=mix(room,lettering*(1.19+.24*night),ink*chalk);
	return room;
}
