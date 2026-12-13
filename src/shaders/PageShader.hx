package shaders;

class PageShader extends hxsl.Shader {

	static var SRC = {

		@:import h3d.shader.BaseMesh;

		@param var front : Sampler2D;
		@param var back : Sampler2D;
		@param var pageRatio : Float;
		@param var progress : Float;
		@param var curl : Float;
		@param var cornerLift : Float;
		@param var lift : Float;
		@param var darken : Float;

		var pageUV : Vec2;
		var pageNormal : Vec3;

		function vertex() {
			var s = relativePosition.x;
			var v = relativePosition.y;
			var bend = sin(progress * PI);
			var c = max(curl * bend * (1.0 + cornerLift * (v - 0.5)), 0.001);
			var a0 = progress * (PI - c);
			var a = a0 + c * s;
			var p = vec3(
				(sin(a) - sin(a0)) / c,
				v * pageRatio,
				(cos(a0) - cos(a)) / c + lift * bend
			);
			transformedPosition = p * global.modelView.mat3x4();
			pageNormal = vec3(-sin(a), 0., cos(a)) * global.modelView.mat3();
			pageUV = vec2(s, 1.0 - v);
		}

		function fragment() {
			var n = normalize(pageNormal);
			var isFront = step(0., dot(n, camera.position - pixelTransformedPosition));
			var recto = front.get(pageUV);
			var verso = back.get(vec2(1.0 - pageUV.x, pageUV.y));
			var col = mix(verso, recto, isFront);
			var light = 0.7 + 0.3 * abs(n.z);
			var spine = 1.0 - 0.35 * exp(-pageUV.x * 14.0);
			pixelColor = vec4(col.rgb * light * spine * (1.0 - darken), 1.0);
		}

	};

	public function new() {
		super();
		pageRatio = 1;
		curl = 2.2;
		cornerLift = 0.6;
		lift = 0.02;
	}

}
