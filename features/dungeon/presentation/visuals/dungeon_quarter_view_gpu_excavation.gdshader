shader_type canvas_item;
render_mode unshaded;

uniform sampler2D excavation_mask : filter_nearest, repeat_disable;
uniform vec2 mask_size = vec2(1.0);
uniform vec2 projection_size = vec2(1.0);
uniform vec2 projection_origin = vec2(0.0);
uniform float projection_x_scale = 1.6;
uniform float projection_shear = -0.32;
uniform float depth_pixels = 12.0;
uniform float pixels_per_cell = 48.0;

uniform vec4 void_color : source_color;
uniform vec4 terrain_color : source_color;
uniform vec4 grid_color : source_color;
uniform vec4 floor_color : source_color;
uniform vec4 wall_face_color : source_color;
uniform vec4 side_wall_color : source_color;
uniform vec4 lip_light_color : source_color;
uniform vec4 lip_dark_color : source_color;
uniform vec4 inner_shadow_color : source_color;


bool source_is_inside(vec2 source_position) {
	return source_position.x >= 0.0
		&& source_position.y >= 0.0
		&& source_position.x < mask_size.x
		&& source_position.y < mask_size.y;
}


float sample_inside_mask(vec2 source_position) {
	vec2 mask_uv = (floor(source_position) + vec2(0.5)) / mask_size;
	return texture(excavation_mask, mask_uv).r;
}


bool source_is_boundary_opening(vec2 source_position) {
	vec2 edge_position = clamp(
		source_position,
		vec2(0.0),
		mask_size - vec2(1.0)
	);
	float edge_value = sample_inside_mask(edge_position);
	return edge_value > 0.55 && edge_value < 0.75;
}


float sample_excavation(vec2 source_position) {
	if (source_is_inside(source_position)) {
		return sample_inside_mask(source_position);
	}
	// Boundary-opening pixels use a distinct mask value. Continue only those
	// pixels into the projection margin so an entrance cuts through the outer
	// wall without opening every corridor that happens to touch the map edge.
	return source_is_boundary_opening(source_position) ? 1.0 : 0.0;
}


vec2 inverse_project(vec2 projected_position) {
	float source_y = projected_position.y - projection_origin.y;
	float source_x = (
		projected_position.x
		- projection_origin.x
		- projection_shear * source_y
	) / projection_x_scale;
	return vec2(source_x, source_y);
}


vec3 lighten(vec3 base_color, float amount) {
	return mix(base_color, vec3(1.0), clamp(amount, 0.0, 1.0));
}


void fragment() {
	vec2 projected_position = UV * projection_size;
	vec2 surface_source = inverse_project(projected_position);
	vec2 floor_source = inverse_project(
		projected_position - vec2(0.0, depth_pixels)
	);
	float surface_mask = sample_excavation(surface_source);
	float lowered_floor_mask = sample_excavation(floor_source);
	vec4 result = void_color;

	// The lowered floor is the rear layer. Intact upper terrain must occlude it
	// where both project onto one pixel, matching the former diagonal painter
	// order and preventing the floor from reading as a raised slab.
	if (source_is_inside(surface_source) && surface_mask < 0.5) {
		vec2 cell_pixel = mod(floor(surface_source), pixels_per_cell);
		bool is_grid = cell_pixel.x < 1.0 || cell_pixel.y < 1.0;
		if (is_grid) {
			result = grid_color;
		} else {
			float terrain_variation = mod(
				floor(surface_source.x) * 17.0
				+ floor(surface_source.y) * 31.0,
				9.0
			) / 80.0;
			result = vec4(
				lighten(terrain_color.rgb, terrain_variation),
				terrain_color.a
			);
		}
	}
	if (
		lowered_floor_mask > 0.5
		&& !(source_is_inside(surface_source) && surface_mask < 0.5)
	) {
		float floor_variation = mod(
			floor(floor_source.x) * 13.0
			+ floor(floor_source.y) * 7.0,
			7.0
		) / 100.0;
		result = vec4(
			lighten(floor_color.rgb, floor_variation),
			floor_color.a
		);
	}

	// A vertical ray through the projected boundary recreates the old far-wall
	// pass. West-facing boundaries also need a narrow side face: without it,
	// the right edge of an intact terrain island reads as an open gap between
	// its upper rim and lower wall.
	for (int wall_y = 2; wall_y < 193; wall_y++) {
		float wall_offset = float(wall_y);
		if (wall_offset >= depth_pixels) {
			break;
		}
		vec2 wall_source = inverse_project(
			projected_position - vec2(0.0, wall_offset)
		);
		if (sample_excavation(wall_source) < 0.5) {
			continue;
		}
		float outside_north = 1.0 - sample_excavation(
			wall_source + vec2(0.0, -1.0)
		);
		float outside_east = 1.0 - sample_excavation(
			wall_source + vec2(1.0, 0.0)
		);
		float outside_west = 1.0 - sample_excavation(
			wall_source + vec2(-1.0, 0.0)
		);
		// Normal corridors intentionally omit their south face in this projection.
		// At an entrance opening, however, keeping that lower/front wall while the
		// outward axis stays open makes the mouth read as a cut tunnel, not a ledge.
		float outside_south = 0.0;
		if (source_is_boundary_opening(wall_source)) {
			outside_south = 1.0 - sample_excavation(
				wall_source + vec2(0.0, 1.0)
			);
		}
		if (
			outside_north < 0.5
			&& outside_east < 0.5
			&& outside_west < 0.5
			&& outside_south < 0.5
		) {
			continue;
		}
		float corner_outside_south = 1.0 - sample_excavation(
			wall_source + vec2(0.0, 1.0)
		);
		float corner_outside_west = 1.0 - sample_excavation(
			wall_source + vec2(-1.0, 0.0)
		);
		bool shared_far_corner = outside_north > 0.5 && outside_east > 0.5;

		if (
			outside_north > 0.5
			&& (outside_east > 0.5 || corner_outside_west > 0.5)
		) {
			outside_north = 0.0;
		}
		if (
			outside_east > 0.5
			&& (shared_far_corner || corner_outside_south > 0.5)
		) {
			outside_east = 0.0;
		}
		// Require one neighboring boundary sample along the wall tangent. This
		// removes full-depth one-pixel spikes at concave junction endpoints while
		// preserving continuous straight walls and rounded turns.
		if (outside_north > 0.5) {
			float north_left_support = sample_excavation(
				wall_source + vec2(-1.0, 0.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(-1.0, -1.0))
			);
			float north_right_support = sample_excavation(
				wall_source + vec2(1.0, 0.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(1.0, -1.0))
			);
			outside_north *= step(
				0.5,
				max(north_left_support, north_right_support)
			);
		}
		if (outside_east > 0.5) {
			float east_upper_support = sample_excavation(
				wall_source + vec2(0.0, -1.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(1.0, -1.0))
			);
			float east_lower_support = sample_excavation(
				wall_source + vec2(0.0, 1.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(1.0, 1.0))
			);
			outside_east *= step(
				0.5,
				max(east_upper_support, east_lower_support)
			);
		}
		if (outside_west > 0.5) {
			float west_upper_support = sample_excavation(
				wall_source + vec2(0.0, -1.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(-1.0, -1.0))
			);
			float west_lower_support = sample_excavation(
				wall_source + vec2(0.0, 1.0)
			) * (
				1.0 - sample_excavation(wall_source + vec2(-1.0, 1.0))
			);
			outside_west *= step(
				0.5,
				max(west_upper_support, west_lower_support)
			);
		}
		if (
			outside_north < 0.5
			&& outside_east < 0.5
			&& outside_west < 0.5
			&& outside_south < 0.5
		) {
			continue;
		}

		vec4 wall_color = wall_face_color;
		if (outside_east > 0.5) {
			wall_color = mix(wall_face_color, side_wall_color, 0.55);
		}
		if (outside_west > 0.5) {
			wall_color = mix(wall_face_color, side_wall_color, 0.72);
		}
		float depth_amount = wall_offset / max(1.0, depth_pixels);
		wall_color = mix(
			wall_color,
			inner_shadow_color,
			depth_amount * 0.32
		);
		float course_height = max(4.0, round(pixels_per_cell * 0.38));
		float block_width = max(5.0, round(pixels_per_cell * 0.55));
		float course = floor(wall_offset / course_height);
		if (mod(wall_offset, course_height) <= 1.0) {
			wall_color.rgb *= 0.82;
		}
		float edge_coordinate = floor(wall_source.x);
		if (outside_east > 0.5 || outside_west > 0.5) {
			edge_coordinate = floor(wall_source.y);
		}
		float staggered_coordinate = (
			edge_coordinate + course * floor(block_width * 0.5)
		);
		if (mod(staggered_coordinate, block_width) < 1.0) {
			wall_color.rgb *= 0.88;
		}
		result = wall_color;
		break;
	}

	// The old renderer closed the wall against the lowered floor with a dark
	// inner edge, preventing the corridor from reading as a raised platform.
	if (lowered_floor_mask > 0.5) {
		float floor_outside_north = 1.0 - sample_excavation(
			floor_source + vec2(0.0, -1.0)
		);
		float floor_outside_east = 1.0 - sample_excavation(
			floor_source + vec2(1.0, 0.0)
		);
		if (floor_outside_north > 0.5 || floor_outside_east > 0.5) {
			result = mix(inner_shadow_color, floor_color, 0.2);
		}
	}

	// Boundary lips remain on the original upper plane. Moving these to the
	// lowered floor was the visual regression that made paths look raised.
	vec2 lower_lip_source = inverse_project(
		projected_position - vec2(0.0, 2.0)
	);
	float lower_lip_mask = sample_excavation(lower_lip_source);
	float lower_lip_boundary = max(
		max(
			1.0 - sample_excavation(lower_lip_source + vec2(0.0, -1.0)),
			1.0 - sample_excavation(lower_lip_source + vec2(1.0, 0.0))
		),
		max(
			1.0 - sample_excavation(lower_lip_source + vec2(0.0, 1.0)),
			1.0 - sample_excavation(lower_lip_source + vec2(-1.0, 0.0))
		)
	);
	if (lower_lip_mask > 0.5 && lower_lip_boundary > 0.5) {
		result = lip_dark_color;
	}
	float outside_north = 1.0 - sample_excavation(
		surface_source + vec2(0.0, -1.0)
	);
	float outside_east = 1.0 - sample_excavation(
		surface_source + vec2(1.0, 0.0)
	);
	float outside_south = 1.0 - sample_excavation(
		surface_source + vec2(0.0, 1.0)
	);
	float outside_west = 1.0 - sample_excavation(
		surface_source + vec2(-1.0, 0.0)
	);
	if (
		surface_mask > 0.5
		&& max(max(outside_north, outside_east), max(outside_south, outside_west)) > 0.5
	) {
		result = lip_light_color;
		if (outside_south > 0.5 || outside_west > 0.5) {
			result = lip_dark_color;
		}
		// West-facing lips form the visible right-side connector between the
		// upper rim and lower wall. A pure dark lip disappears into the terrain
		// and makes rectangular islands look open at the upper-right corner.
		if (outside_west > 0.5) {
			result = mix(lip_dark_color, lip_light_color, 0.42);
		}
	}
	vec2 highlight_source = inverse_project(
		projected_position + vec2(0.0, 1.0)
	);
	float highlight_mask = sample_excavation(highlight_source);
	float highlight_north = 1.0 - sample_excavation(
		highlight_source + vec2(0.0, -1.0)
	);
	float highlight_east = 1.0 - sample_excavation(
		highlight_source + vec2(1.0, 0.0)
	);
	if (
		highlight_mask > 0.5
		&& (highlight_north > 0.5 || highlight_east > 0.5)
	) {
		result = vec4(
			lighten(lip_light_color.rgb, 0.12),
			lip_light_color.a
		);
	}
	COLOR = result;
}
