package ui;

private class BookRenderer extends h3d.scene.Renderer {

	public function new() {
		super();
		defaultPass = new h3d.pass.Output("default");
		allPasses = [defaultPass];
	}

	override function render() {
		clear(null, 1.0);
		draw("default");
	}
}

class Book {

	static inline var BLANK_COLOR = 0x8C8170;
	static inline var GRID_SEGMENTS = 48;
	static inline var SCREEN_FILL_X = 0.9;
	static inline var SCREEN_FILL_Y = 0.82;
	static inline var CAMERA_FOV = 14.0;

	var scene : h3d.scene.Scene;

	var pageRatio : Float;
	var pagePrim : h3d.prim.Grid;
	var leftPage : h3d.scene.Mesh;
	var rightPage : h3d.scene.Mesh;
	var leaf : h3d.scene.Mesh;
	var leftShader : shaders.PageShader;
	var rightShader : shaders.PageShader;
	var leafShader : shaders.PageShader;

	var pages : Array<Data.Pages>;
	var spread = 0;
	var turning = false;
	var turnLeaf = 0;
	var progress = 0.0;

	var animating = false;
	var animFrom = 0.0;
	var animTo = 0.0;
	var animTime = 0.0;
	var animDuration = 0.0;

	public function new() {
		var unlocked = Game.inst.state.unlockedPages;
		pages = [for ( p in Data.pages.all ) if ( unlocked.contains(p.id) ) p];
		var gfx = pages[0].gfx;
		pageRatio = gfx.height / gfx.width;

		scene = new h3d.scene.Scene(false, false);
		scene.renderer = new BookRenderer();
		scene.camera.target.set(0, 0, 0);
		scene.camera.up.set(0, 1, 0);
		scene.camera.fovY = CAMERA_FOV;

		var root = new h3d.scene.Object(scene);
		root.y = -pageRatio * 0.5;
		// the camera sees +x on the left of the screen
		root.scaleX = -1;

		pagePrim = new h3d.prim.Grid(GRID_SEGMENTS, 1, 1 / GRID_SEGMENTS, 1);
		pagePrim.addNormals();
		pagePrim.addUVs();

		leftShader = new shaders.PageShader();
		rightShader = new shaders.PageShader();
		leafShader = new shaders.PageShader();
		leftPage = makePage(pagePrim, leftShader, root);
		rightPage = makePage(pagePrim, rightShader, root);
		leaf = makePage(pagePrim, leafShader, root);
		leaf.z = 0.002;
	}

	public function render(e : h3d.Engine) {
		syncScene(e);
		scene.render(e);
	}

	public function update(dt : Float) {
		if ( hxd.Key.isPressed(hxd.Key.ESCAPE) || hxd.Key.isPressed(hxd.Key.B) ) {
			close();
			return;
		}

		if ( !turning ) {
			var window = hxd.Window.getInstance();
			var click = hxd.Key.isPressed(hxd.Key.MOUSE_LEFT);
			var clickRight = window.mouseX > window.width * 0.5;
			var forward = hxd.Key.isPressed(hxd.Key.RIGHT) || hxd.Key.isPressed(hxd.Key.D) || (click && clickRight);
			var backward = hxd.Key.isPressed(hxd.Key.LEFT) || hxd.Key.isPressed(hxd.Key.Q) || (click && !clickRight);
			if ( forward && canTurn(true) ) {
				startTurn(true);
				animateTo(1.0);
			} else if ( backward && canTurn(false) ) {
				startTurn(false);
				animateTo(0.0);
			}
		}

		if ( animating ) {
			animTime += dt;
			var t = Math.min(animTime / animDuration, 1.0);
			var e = t * t * (3.0 - 2.0 * t);
			progress = animFrom + (animTo - animFrom) * e;
			if ( t >= 1.0 ) {
				animating = false;
				endTurn();
			}
		}
	}

	public function close() {
		scene.dispose();
		pagePrim.dispose();
		onClose();
	}

	public dynamic function onClose() {}
	

	function makePage(grid : h3d.prim.Grid, shader : shaders.PageShader, parent : h3d.scene.Object) {
		var mat = @:privateAccess new h3d.mat.Material();
		mat.shadows = false;
		mat.mainPass.culling = None;
		mat.mainPass.addShader(shader);
		shader.pageRatio = pageRatio;
		return new h3d.scene.Mesh(grid, mat, parent);
	}

	inline function spreadCount() {
		return (pages.length + 1) >> 1;
	}

	function getPageTexture(i : Int) {
		if ( i < 0 || i >= pages.length )
			return h3d.mat.Texture.fromColor(BLANK_COLOR);
		return hxd.Res.load(pages[i].gfx.file).toTexture();
	}

	function canTurn(forward : Bool) {
		return forward ? spread < spreadCount() - 1 : spread > 0;
	}

	function startTurn(forward : Bool) {
		turning = true;
		turnLeaf = forward ? spread : spread - 1;
		progress = forward ? 0.0 : 1.0;
	}

	function animateTo(target : Float) {
		animating = true;
		animFrom = progress;
		animTo = target;
		animTime = 0.0;
		animDuration = 0.15 + 0.55 * Math.abs(target - progress);
	}

	function endTurn() {
		spread = progress >= 1.0 ? turnLeaf + 1 : turnLeaf;
		turning = false;
	}

	function syncScene(e : h3d.Engine) {
		if ( turning ) {
			leftShader.back = getPageTexture(2 * turnLeaf);
			rightShader.front = getPageTexture(2 * turnLeaf + 3);
			leafShader.front = getPageTexture(2 * turnLeaf + 1);
			leafShader.back = getPageTexture(2 * turnLeaf + 2);
		} else {
			leftShader.back = getPageTexture(2 * spread);
			rightShader.front = getPageTexture(2 * spread + 1);
		}
		leftShader.front = rightShader.back = getPageTexture(-1);
		leftShader.progress = 1.0;
		rightShader.progress = 0.0;
		leaf.visible = turning;
		leafShader.progress = progress;

		var shadow = turning ? 0.35 * Math.sin(progress * Math.PI) : 0.0;
		leftShader.darken = turning ? shadow * progress : 0.0;
		rightShader.darken = turning ? shadow * (1.0 - progress) : 0.0;

		var screenRatio = e.width / e.height;
		var visibleHeight = Math.max(pageRatio / SCREEN_FILL_Y, (2 / SCREEN_FILL_X) / screenRatio);
		var dist = visibleHeight * 0.5 / Math.tan(CAMERA_FOV * 0.5 * Math.PI / 180);
		scene.camera.pos.set(0, 0, dist);
		scene.camera.zNear = dist * 0.5;
		scene.camera.zFar = dist * 2;
	}
}
