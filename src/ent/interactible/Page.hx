package ent.interactible;

class Page extends Interactible {

	function isCollected() {
		return game.state.unlockedPages.contains(inf.page.id);
	}

	override function start() {
		super.start();
		obj.visible = !isCollected();
	}

	override function isInteractible() {
		return super.isInteractible() && !isCollected();
	}

	override function getTooltipText() {
		return 'Press F to pick';
	}

	override function onInteract(ctrl : controllers.PlayerController) {
		super.onInteract(ctrl);
		game.state.unlockedPages.push(inf.page.id);
		obj.visible = false;
	}
}
