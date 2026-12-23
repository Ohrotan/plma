class_name NonogramLoader
extends RefCounted
## Loads a Nonogram puzzle from a plain .txt file.
##
## Format:
##   SIZE <n>
##   SOLUTION
##   <n rows of n chars: 1=filled, 0=empty>
##   PRESET (optional)
##   <n rows of n chars: 1=fixed filled, 0=fixed empty, ?=editable empty>


static func load_puzzle_from_txt(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		push_error("NonogramLoader: Puzzle file not found -> %s" % file_path)
		return {}

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("NonogramLoader: Failed to open puzzle file -> %s" % file_path)
		return {}

	var content := file.get_as_text()
	file.close()
	return parse_puzzle_text(content, file_path)


static func parse_puzzle_text(content: String, source_label: String = "") -> Dictionary:
	var size: int = 0
	var solution: Array = []
	var preset: Array = []
	var section: String = ""

	for raw_line in content.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue

		if line.begins_with("SIZE "):
			size = int(line.substr(5).strip_edges())
			continue
		if line == "SOLUTION":
			section = "SOLUTION"
			continue
		if line == "PRESET":
			section = "PRESET"
			continue

		var compact := line.replace(" ", "").replace("\t", "")
		if compact.length() != size:
			push_error("NonogramLoader: Invalid row length in %s (%s)" % [section, source_label])
			return {}

		if section == "SOLUTION":
			var row: Array[int] = []
			for i in range(size):
				row.append(1 if compact[i] == "1" else 0)
			solution.append(row)
		elif section == "PRESET":
			var prow: Array[String] = []
			for i in range(size):
				prow.append(compact[i])
			preset.append(prow)

	if size <= 0 or solution.size() != size:
		push_error("NonogramLoader: Incomplete solution data (%s)" % source_label)
		return {}

	if preset.is_empty():
		for r in range(size):
			var empty_row: Array[String] = []
			for c in range(size):
				empty_row.append("?")
			preset.append(empty_row)

	return {
		"size": size,
		"solution": solution,
		"preset": preset,
	}


static func compute_line_clues(line_values: Array) -> Array[int]:
	var clues: Array[int] = []
	var run := 0
	for raw in line_values:
		if int(raw) == 1:
			run += 1
		elif run > 0:
			clues.append(run)
			run = 0
	if run > 0:
		clues.append(run)
	if clues.is_empty():
		clues.append(0)
	return clues
