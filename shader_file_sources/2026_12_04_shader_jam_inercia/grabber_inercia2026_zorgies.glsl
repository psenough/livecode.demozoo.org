#version 410 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform float fMidiKnob;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

vec4 plas( vec2 v, float time )
{
	float c = 0.5 + sin( v.x * 10.0 ) + cos( sin( time + v.y ) * 20.0 );
	return vec4( sin(c * 0.2 + cos(time)), c * 0.15, cos( c * 0.1 + time / .4 ) * .25, 1.0 );
}

float sphere(vec3 pos) {
	return length(pos) - 1.;
}

float map(vec3 pos) {
	pos.x += sin(fGlobalTime);
	pos.y += cos(fGlobalTime*4.);
	float res = sphere(pos);
	
	return res;
}

vec3 getNorm(vec3 pos) {
	vec2 e = vec2(0.01, 0.);
	return normalize(vec3(map(pos)) - vec3(map(pos - e.xyy), map(pos - e.yxy), map(pos - e.yyx)));
}

vec3 render(vec2 uv)
{
	vec3 col = vec3(0., 0., 0.);
	vec3 pos = vec3(0., 0., -5.);
	
	vec3 rd = normalize(vec3(uv.x, uv.y, 1.));
	
	vec3 p = pos;
	
	for (float i = 0.; i < 256.; i++) {
		float dist = map(p);
		
		vec3 n = getNorm(p);
		
		if (dist < 0.01) {
			// col = vec3(1., 0., 0.);
			col = getNorm(pos);
		}
		
		p += rd * dist;
	}
	
	return col;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
	
	vec4 color = vec4(0., 0., 0., 1.0);
	/*vec2 m;
	m.x = atan(uv.x / uv.y) / 3.14;
	m.y = 1 / length(uv) * .2;
	float d = m.y;

	float f = texture( texFFT, d ).r * 100;
	m.x += sin( fGlobalTime ) * 0.1;
	m.y += fGlobalTime * 0.25;

	vec4 t = plas( m * 3.14, fGlobalTime ) / d;
	t = clamp( t, 0.0, 1.0 );*/
	
	color.x = uv.x * 2.;
	color.y = abs(sin(fGlobalTime*10.));
	color.z = 1.-(uv.x * 2);
	
	vec4 newColor = vec4(render(uv), 1.);
	// newColor = newColor * float(int(fGlobalTime * 4) % 2);
	out_color = newColor;
}