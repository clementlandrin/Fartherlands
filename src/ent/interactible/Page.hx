package ent.interactible;

class Page extends Interactible {

	function isCollected() {
		if ( inf?.pages == null )
			return false;
		for ( p in inf.pages )
			if ( !game.state.unlockedPages.contains(p.ref.id) )
				return false;
		return true;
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
		if ( inf?.pages != null ) {
			for ( p in inf.pages )
				if ( !game.state.unlockedPages.contains(p.ref.id) )
					game.state.unlockedPages.push(p.ref.id);
		}
		obj.visible = false;
	}
}
