shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D DEPTH_TEXTURE: hint_depth_texture;

uniform vec3 water_color_0: source_color;
uniform vec3 water_color_1: source_color;

uniform sampler2D water_noise_0;
uniform vec2 water_noise_speed_0;

uniform sampler2D water_noise_1;
uniform vec2 water_noise_speed_1;

uniform vec3 foam_color: source_color;
uniform sampler2D foam_noise;
uniform vec2 foam_noise_speed;

uniform float wave_amplitude_0 = 1.0;
uniform sampler2D wave_noise_0;
uniform vec2 wave_noise_speed_0;

uniform float wave_amplitude_1 = 0.3;
uniform sampler2D wave_noise_1;
uniform vec2 wave_noise_speed_1;

void vertex() {
	
	// Sample noise and counternoise
	float sample_0 = texture( wave_noise_0, 0.01 * VERTEX.xz + TIME * wave_noise_speed_0 ).r;
	float sample_1 = texture( wave_noise_1, 0.01 * VERTEX.xz + TIME * wave_noise_speed_1 ).r;
	
	// Offset vertex vertically
	VERTEX.y -= ( wave_amplitude_0 + wave_amplitude_1 ) * 0.5;
	VERTEX.y += wave_amplitude_0 * sample_0 + wave_amplitude_1 * sample_1;
}

void fragment() {
	
	// Get depth
	float depth = texture( DEPTH_TEXTURE, SCREEN_UV ).r;
	
	// Official Godot Code (TM)
	vec4 depth_in_world = INV_PROJECTION_MATRIX * vec4( SCREEN_UV * 2.0 - 1.0, depth, 1.0 );
	depth_in_world.xyz /= depth_in_world.w;
	float proximity = 1.0 - smoothstep( depth_in_world.z + 1.0, depth_in_world.z, VERTEX.z );
	
	// Get modified water color
	float water_sample_0 = texture( water_noise_0, UV + TIME * water_noise_speed_0 ).r;
	float water_sample_1 = texture( water_noise_1, UV + TIME * water_noise_speed_1 ).r;
	float water_sample = max( water_sample_0 * 0.5 + 0.5, water_sample_1 );
	vec3 water_color = water_color_0 * water_sample + water_color_1 * ( 1.0 - water_sample );
	
	// Choose foam based on proximity and noise
	float foam_sample = texture( foam_noise, UV + TIME * foam_noise_speed ).r; 
	float color_choice = floor( proximity + foam_sample * 0.5 );
	
	color_choice = clamp( color_choice, 0.0, 1.0 );
	ALBEDO = water_color * color_choice + foam_color * ( 1.0 - color_choice );
}
