extends SceneTree
const Game=preload("res://main.tscn")
const Rules=preload("res://mechanics_rules.gd")
const Puzzle=preload("res://puzzle.gd")
var failed:=0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool,label: String) -> void:
	if not ok:
		failed+=1
		push_error(label)

func _run() -> void:
	var original: Array=JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	var game: Control=Game.instantiate()
	game.set_meta("boot_owns_intro",true)
	root.add_child(game)
	game.intro_active=false
	_check(game.levels.size()==500 and game.chapters.size()==84,"Campaign counts")
	for i in range(50):
		if i==47: continue # Existing approved portal board, not changed by the hard campaign.
		var before: Dictionary=original[i]
		var after: Dictionary=game.levels[i]
		_check(before.cells==after.cells and before.walls==after.walls and int(before.start)==int(after.start) and before.pads.map(func(x): return int(x))==after.pads,"Early board changed")
	_check(game.levels[47].get("portals",[]).size()==1 and not game.levels[47].has("hard_board_rev"),"Level 48 portal untouched")
	var early: Dictionary=game.levels[50]
	_check(early.has("hard_board_rev") and early.cells.size()>original[50].cells.size(),"Level 51 grows immediately")
	var changed:=0
	for i in range(50,500):
		var level: Dictionary=game.levels[i]
		if not level.has("hard_board_rev"): continue
		changed+=1
		_check(level.cells.size()<=120,"Mask capacity on "+str(i+1))
		if game._has_mechanics(level):
			var rules:=Rules.prepare(level)
			var state:={"pos":int(level.start),"mask":Puzzle.initial(int(level.start)),"turn":0,"hearts":3}
			for direction in level.solution:
				state=Rules.step(rules,state,int(direction))
				_check(state.moved and not state.hit,"Unsafe mechanic solution on "+str(i+1))
			_check(state.mask==rules.goal,"Incomplete mechanic route on "+str(i+1))
		else:
			var position:=int(level.start)
			var mask:=Puzzle.initial(position)
			var paths:=Puzzle.transitions(level)
			for direction in level.solution:
				var route: Array=paths[position][int(direction)]
				if route.is_empty():
					_check(false,"Blocked swipe in saved designer route on "+str(i+1))
					break
				for tile in route: mask=Puzzle.paint(mask,int(tile))
				position=int(route.back())
			_check(mask==Puzzle.full(level.cells.size()),"Incomplete board on "+str(i+1))
	# Best moves on replaced maps are archived; do not touch coins or unlocks.
	game.config.erase("hard_campaign_rev")
	game.config["best"]={"0":5,"50":34}
	game.config["completed"]={}
	game.config["coins"]=1320
	game.config["run"]={"id":"pre-layout-test","level":50,"pos":int(early.start),"mask":Puzzle.encode(Puzzle.initial(int(early.start))),"moves":17,"hearts":1,"history":[]}
	game._migrate_hard_records()
	_check(game.config.best=={"0":5} and game.config.completed.get("50")==true and game.config.previous_board_best["50"]==34,"Archive old score with completion")
	_check(game.config.coins==1320,"Wallet unchanged by campaign migration")
	game.config.chapter_seen={str(game._chapter_for(50)):true}
	game.start_level(50,true)
	_check(game.run.moves==0 and game.run.hearts==3,"Only the old in-progress attempt resets")
	_check(int(game.run.hard_board_rev)>0,"Fresh attempt has layout revision")
	game.config.run.moves=3
	game.config.run.hearts=2
	game.start_level(50,true)
	_check(game.run.moves==3 and game.run.hearts==2,"Current layout progress resumes normally")
	print("Hard campaign: ",changed," changed boards; ",failed," errors")
	quit(1 if failed else 0)
