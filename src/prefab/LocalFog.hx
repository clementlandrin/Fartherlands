package prefab;

import hrt.prefab.l3d.LocalVolumetricLighting;

class LocalFogShader extends LocalVolumetricShader {

	static var SRC = {

		var depth : Float;

		function evaluate() : Vec4 {
			var depthAxis = vec4(0.0, 0.0, 1.0, 0.0) * camera.inverseViewProj;
			var isOrtho = depthAxis.w == 0.0;
			var pos = isOrtho ? transformedPosition - depthAxis.xyz * depth : camera.position;
			var dir = normalize(isOrtho ? depthAxis.xyz : transformedPosition - camera.position);

			pos = (vec4(pos, 1.0) * global.modelViewInverse).xyz;
			dir = dir * global.modelViewInverse.mat3();
			var boundingRadius = 1.0;
			if( isCapsule() ) {
				pos *= vec3(1.0, 1.0, capsuleZscale);
				dir *= vec3(1.0, 1.0, capsuleZscale);
				boundingRadius = max(capsuleZscale, 1.0);
			}

			var localDir = normalize(dir);
			pos += localDir * max(-dot(pos, localDir) - boundingRadius, 0.0);

			var path = getPath(pos, dir);
			return integrateShape(path.xyz, dir, path.w, vec4(0.0, 0.0, 0.0, 1.0));
		}
	}
}

class LocalFogObject extends LocalVolumetricLightingObject {

	public function new( parent : h3d.scene.Object, fog : LocalFog ) {
		super(parent, fog);
		var perspectiveShader = shader;
		shader = new LocalFogShader();
		for( mesh in [meshInside, meshOutside] ) {
			mesh.material.mainPass.removeShader(perspectiveShader);
			mesh.material.mainPass.addShader(shader);
		}
	}

	override function isInside( ctx : h3d.scene.RenderContext ) : Bool {
		var camera = ctx.camera;
		if( camera.orthoBounds == null )
			return super.isInside(ctx);

		bounds.setMatrix(getAbsPos());
		var forward = camera.getForward();
		var halfDepth = bounds.hx * Math.abs(bounds.xx * forward.x + bounds.xy * forward.y + bounds.xz * forward.z)
			+ bounds.hy * Math.abs(bounds.yx * forward.x + bounds.yy * forward.y + bounds.yz * forward.z)
			+ bounds.hz * Math.abs(bounds.zx * forward.x + bounds.zy * forward.y + bounds.zz * forward.z);
		var center = new h3d.Vector(bounds.centerX, bounds.centerY, bounds.centerZ);
		var distToNearPlane = center.sub(camera.pos).dot(forward) - camera.orthoBounds.zMin;
		return Math.abs(distToNearPlane) <= halfDepth;
	}
}

@:prefabName("Local Fog")
class LocalFog extends LocalVolumetricLighting {

	override function makeObject( parent3d : h3d.scene.Object ) : h3d.scene.Object {
		localVolumeObject = new LocalFogObject(parent3d, this);
		return localVolumeObject;
	}

	static var _ = hrt.prefab.Prefab.register("localFog", LocalFog);
}
