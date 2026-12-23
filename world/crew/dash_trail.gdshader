shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Three tapered filaments and their shed particles share one instanced draw.
uniform vec3 path[8];
uniform float span;
uniform float phase;
uniform float release;
uniform float gain;
varying float opacity;
varying flat float spark;
varying flat float shade;

vec3 point_at(float t) {
	int i = min(6, int(t));
	return mix(path[i], path[i+1], t - float(i));
}

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = fract((id + 1.) * vec3(.618034, .414214, .754878));
	spark = step(3., id);
	shade = seed.z;
	float u = UV.x;
	float age = fract(phase + seed.x);
	float along = spark > .5 ? age * 7. : u * span * (1. - .14 * id);
	vec3 p = point_at(min(span, along));
	vec3 tangent = point_at(max(0., along - .5)) - point_at(min(span, along + .5));
	vec3 side = normalize(cross(tangent, vec3(0., 1., 0.)) + vec3(.00001, 0., 0.));
	float spread = age + release;
	if (spark > .5) {
		p += side * (seed.y - .5) * (.36 + .63 * spread);
		p.y += (seed.z - .5) * (.72 + .86 * spread) + .13 * spread * spread;
	} else {
		float lane = id < .5 ? 0. : (id < 1.5 ? 1. : -1.);
		p.y += lane * (.18 - .09 * u + .027 * sin(phase * 3. + u * 5.));
		p += side * lane * .11;
	}
	vec3 eye = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	vec3 dir = mat3(VIEW_MATRIX) * tangent;
	vec2 axis = normalize(dir.xy + eye.xy * dir.z / max(.1, -eye.z) + vec2(.00001));
	vec2 across = vec2(-axis.y, axis.x);
	float fade = gain * smoothstep(.8, 1.75, -eye.z) * (1. - smoothstep(.0, 1., release));
	if (spark > .5) {
		float size = (.044 + .07 * seed.y) * (1. - .46 * age);
		float stretch = 1.45 + 4.5 * seed.z * seed.z;
		eye.xy += size * (VERTEX.x * stretch * axis + VERTEX.y * across);
		opacity = fade * smoothstep(0., .09, age) * (1. - smoothstep(.55, 1., age)) * step(along, span);
	} else {
		float width = id < .5 ? .41 : .135;
		eye.xy += VERTEX.y * across * width * (1. - .84 * u);
		opacity = fade * (1. - smoothstep(.05, 1., u)) * (id < .5 ? 1. : .78);
	}
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.);
}

void fragment() {
	vec2 uv = UV * 2. - 1.;
	float d = abs(uv.y);
	if (spark > .5) d = length(uv);
	float halo = exp(-4.8 * d * d);
	float core = 1. - smoothstep(.0, mix(.23, .63, spark), d);
	vec3 blue = mix(vec3(.005, .045, 1.21), vec3(.007, .235, 2.23), halo);
	ALBEDO = mix(blue, vec3(.33, 1.64, 3.18), core * (.58 + .42 * shade));
	ALPHA = opacity * (.76 * halo + .24 * core);
}
