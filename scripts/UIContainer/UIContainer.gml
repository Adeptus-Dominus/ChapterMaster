function UIContainer(_data) : Box(_data) constructor{
	flex_direction = "horizontal";
	children = [];

	static update = function(_data){
		move_data_to_current_scope(_data)
		w = 0;
		for (var i = 0;i<array_length(children);i++){
			children[i].update({x1 : x1 + w, y1});
			w += children[i].w;
		}
	}

	static add = function(_child, _local_id=""){
		_child.local_id = _local_id;
		array_push(children, _child);
	}

	static draw = function(){
		add_draw_return_values();
        draw_set_color(colour);
        draw_rectangle(x1, y1, x2, y2, outline);
		for (var i = 0;i<array_length(children);i++){
			children[i].draw();
		}
		pop_draw_return_values();
	}

	static get_child(_local_id){
		for (var i = 0;i<array_length(children);i++){
			if (children[i].local_id == _local_id){
				return children[i];
			}
		}
		return noone;		
	}

	static update_child(_local_id, _update_data){
		for (var i = 0;i<array_length(children);i++){
			if (children[i].local_id == _local_id){
				children[i].update(_update_data);
			}
		}		
	}
}