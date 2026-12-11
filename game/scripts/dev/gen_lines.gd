extends SceneTree

## Dev tool, not part of the game: turns tools/voice_lines.csv (the source of
## every spoken line) into res://data/lines.json, which scripts/lines.gd reads.
## Run it with tools/gen_lines.sh after editing the CSV. A test fails when the
## two files differ.

const LinesCls := preload("res://scripts/lines.gd")


func _initialize() -> void:
	var csv_path := ProjectSettings.globalize_path("res://").path_join("../tools/voice_lines.csv").simplify_path()
	if not FileAccess.file_exists(csv_path):
		printerr("gen_lines: cannot find %s" % csv_path)
		quit(1)
		return
	var table: Dictionary = LinesCls.table_from_csv_text(FileAccess.get_file_as_string(csv_path))
	if table.is_empty():
		printerr("gen_lines: no lines found in %s (needs columns slug and text)" % csv_path)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data"))
	var f := FileAccess.open(LinesCls.PATH, FileAccess.WRITE)
	if f == null:
		printerr("gen_lines: cannot write %s" % LinesCls.PATH)
		quit(1)
		return
	f.store_string(JSON.stringify(table, "\t", true) + "\n")
	f.close()
	print("LINES %d" % table.size())
	quit(0)
