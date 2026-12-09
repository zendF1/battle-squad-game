extends "res://tests/test_case.gd"

const RankModel := preload("res://screens/ranked/rank_model.gd")
const GameData := preload("res://autoload/game_data_model.gd")
const LadderModel := preload("res://screens/ranked/rank_ladder_model.gd")
const GRADES := "res://tests/fixtures/rank_grades_progressive.json"

# Captured from the real Go gamedata.Build serializer, not a second formula fixture.
func _progressive() -> Dictionary:
	var d: Dictionary = GameData.data.duplicate(true)
	d["grades"] = JSON.parse_string(FileAccess.get_file_as_string(GRADES))
	d["version"] = "progressive-rank-test"
	GameData.take(d, "", false)
	return d


func test_progressive_division_progress() -> void:
	var d := _progressive()
	for g in d["grades"]["list"]:
		if g["general"]:
			continue
		var width := int(g["divisionPoints"])
		var start := int(g["minPoints"])
		for division in [3, 2, 1]:
			var rank: Array = [g["grade"], division]
			var first: int = start + (3 - int(division)) * width
			eq(RankModel.division_start(rank), first, "%s division %d start" % [g["grade"], division])
			if RankModel.at_top(rank):
				continue
			near(RankModel.progress(first + width / 2, rank), 0.5, 0.0001, "half of its own width")
			near(RankModel.progress(first - 1, rank), 0.0, 0.0001, "clamp below start")
			near(RankModel.progress(first + width + 1, rank), 1.0, 0.0001, "clamp above end")
	eq(RankModel.progress_text(400, ["binh_nhat", 3]), "100/200", "not the root 100")
	eq(RankModel.progress_text(29400, ["dai_ta", 2]), "700/1.400", "top grade width")
	eq(RankModel.progress_text(99999, ["dai_ta", 1]), "", "unbounded top has no bar text")
	near(RankModel.progress(99999, ["dai_tuong", 1]), 1.0, 0.0, "general width zero is never divided")


func test_legacy_width_fallback_and_invalid_width() -> void:
	var d := _progressive()
	d["grades"]["divisionPoints"] = 75
	d["version"] = "legacy-width-root"
	GameData.take(d, "", false)
	eq(GameData.division_points(), 75, "root remains available")
	eq(GameData.division_points("binh_nhat"), 200, "explicit width is absolute, not scaled by root")
	var entry: Dictionary = d["grades"]["list"][1]
	entry.erase("divisionPoints")
	d["version"] = "legacy-width-missing"
	GameData.take(d, "", false)
	eq(GameData.division_points("binh_nhat"), 75, "old server inherits root only when missing")
	eq(RankModel.of_points(375), ["binh_nhat", 2], "mixed legacy entry uses root")
	eq(RankModel.progress_text(400, ["binh_nhat", 2]), "25/75", "legacy progress survives")
	for width in [0, -20, "200", null]:
		entry["divisionPoints"] = width
		d["version"] = "invalid-width-%s" % str(width)
		GameData.take(d, "", false)
		eq(GameData.division_points("binh_nhat"), 0, "present invalid width never falls back to root")
		eq(RankModel.progress_text(400, ["binh_nhat", 2]), "", "never divide by zero")


func test_rank_consumers_use_progressive_payload() -> void:
	_progressive()
	var me := RankModel.from_me({"rankPoints": 400, "grade": "binh_nhat", "gradeDivision": 3})
	eq(RankModel.rank_line(me), "Binh nhất 3 · 100/200", "chip uses grade width")
	var fallback := RankModel.from_me({"rankPoints": 500})
	eq([fallback["grade"], fallback["division"]], ["binh_nhat", 2], "fallback rank agrees with server")
	var result := RankModel.result_of("ranked_2v2", {"grade":{"oldPoints":499,"newPoints":528,"pointsChange":29}})
	eq(result["old_rank"], ["binh_nhat", 3], "result old rank")
	eq(result["new_rank"], ["binh_nhat", 2], "result new rank")
	eq(RankModel.popup_of(result)["steps"], [["binh_nhat", 2]], "correct promotion popup")
	var cols := LadderModel.columns()
	eq([cols[1]["min_points"], cols[1]["win"], cols[13]["min_points"]], [300, 29, 27300], "ladder columns remain server driven")
	near(LadderModel.fill(cols, me), 1.0 + 100.0 / 600.0, 0.0001, "grade track uses actual neighboring thresholds")
	eq(LadderModel.pips(fallback), [2, 3], "division pips")


func test_rank_width_follows_pinned_match_version() -> void:
	var old: Dictionary = GameData.data.duplicate(true)
	old["version"] = "legacy-rank-match"
	GameData.take(old, "", false)
	GameData.use_match("legacy-rank-match")
	_progressive()
	eq(RankModel.of_points(500), ["binh_nhat", 1], "active old match keeps old division width")
	GameData.end_match()
	eq(RankModel.of_points(500), ["binh_nhat", 2], "lobby switches to new per-grade width")


func test_progressive_grade_boundaries() -> void:
	var d := _progressive()
	for g in d["grades"]["list"]:
		if g["general"]:
			continue
		var width := int(g["divisionPoints"])
		var start := int(g["minPoints"])
		for division in [3, 2, 1]:
			var first: int = start + (3 - int(division)) * width
			for p in [first, first + width - 1]:
				eq(RankModel.of_points(p), [g["grade"], division], "%s at %d" % [g["grade"], p])
	eq(RankModel.of_points(-1), ["binh_nhi", 3], "negative points stay at the bottom")
	eq(RankModel.of_points(9223372036854775807), ["dai_ta", 1], "oversized points stay at the top")
