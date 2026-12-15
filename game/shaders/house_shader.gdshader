shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 roof_color : source_color;
uniform vec4 window_color : source_color;
uniform float progress = 0.0;  // 0.0 = soluk, 1.0 = canlı

varying vec3 world_pos;
varying vec3 vertex_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vertex_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Faded (soluk) renkler
	vec3 faded_roof = roof_color.rgb * vec3(0.5, 0.5, 0.5);
	vec3 faded_wall = roof_color.rgb * vec3(0.4, 0.4, 0.4);
	vec3 faded_window = vec3(0.15, 0.15, 0.15);  // Koyu pencere = bekliyor
	
	// Vibrant (canlı) renkler
	vec3 vibrant_roof = roof_color.rgb;
	vec3 vibrant_wall = roof_color.rgb * vec3(0.9, 0.9, 0.9);
	vec3 vibrant_window = window_color.rgb;
	
	// Progress ile interpolasyon
	vec3 final_roof = mix(faded_roof, vibrant_roof, progress);
	vec3 final_wall = mix(faded_wall, vibrant_wall, progress);
	vec3 final_window = mix(faded_window, vibrant_window, progress);
	
	// Basit ışık hesaplaması
	vec3 light_dir = normalize(vec3(0.5, 1.0, 0.3));
	float diff = max(dot(vertex_normal, light_dir), 0.0);
	
	// UV'ye göre malzeme belirle (basit: yukarı yüzeyler çatı, yanlar duvar, pencereler ayrı mesh olabilir)
	// Bu basit versiyonda vertex rengini veya ikinci UV'yi kullanabiliriz
	// Şimdilik: yukarı bakan yüzeyler çatı, diğerleri duvar
	float is_roof = step(0.5, vertex_normal.y);
	
	vec3 albedo = mix(final_wall, final_roof, is_roof);
	
	// Pencereler için özel işleme (ikinci UV kanalı veya vertex color kullanılabilir)
	// Basit yaklaşım: ALBEDO'yu direkt ayarla
	
	ALBEDO = albedo * (0.4 + diff * 0.6);
	ALPHA = 1.0;
	
	// Emissive pencereler (gece etkisi için)
	if (progress > 0.5) {
		EMISSION = final_window * (progress - 0.5) * 2.0;
	}
}

void light() {
	// Unshaded modunda kullanılmaz
}