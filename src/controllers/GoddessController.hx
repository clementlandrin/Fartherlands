package controllers;

@:access(ent.Goddess)
class GoddessController extends PlayerController {
	public var book : ui.Book;
	public var sphereRemainingTime = Const.get(SphereMaxTime);

	override function update(dt : Float) {
		super.update(dt);

		updateBook(dt);
		updateSphere(dt);
	}

	override function getSpeed() {
		return getGoddess().sphereActive ? Const.get(PlayerSpeedWithSphere) : Const.get(PlayerSpeed);
	}

	function getGoddess() {
		return cast(player, ent.Goddess);
	}

	function updateSphere(dt : Float) {
		var goddess = getGoddess();
		if ( !canControl() || sequence != null || !goddess.unlockedSkill )
			return;
		var sphereIncrease = dt * Const.get(SphereMaxRadius) / Const.get(SphereTransitionDuration);
		if ( !this.fly && hxd.Key.isPressed(hxd.Key.SPACE) && goddess.getSphereRemainingTime() > 0) {
			goddess.sphereActive = !goddess.sphereActive;
		}
		if ( goddess.sphereActive ) {
			goddess.temporalRadius += sphereIncrease;
		} else {
			goddess.temporalRadius -= sphereIncrease;
		}

		goddess.temporalRadius = hxd.Math.clamp(goddess.temporalRadius, 0.0, Const.get(SphereMaxRadius));
		goddess.temporalVisual.setScale(goddess.temporalRadius);
	}

	function updateBook(dt : Float) {
		if ( book != null ) {
			book.update(dt);
			return;
		}
		if ( canControl() && sequence == null && game.state.unlockedPages.length > 0 && hxd.Key.isPressed(hxd.Key.B) ) {
			book = new ui.Book();
			book.onClose = () -> book = null;
		}
	}
}
