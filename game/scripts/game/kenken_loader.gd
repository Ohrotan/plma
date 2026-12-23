class_name KenKenLoader
extends RefCounted
## Loads a KenKen puzzle from a plain .txt file.
##
## Format:
##   SIZE <n>
##   GRID
##   <n rows of n digits; 0 or '.' means empty>
##   CAGES
##   <target> <op:+|-|*|/> <r,c> <r,c> ...


static func load_puzzle_from_txt(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		push_error("KenKenLoader: Puzzle file not found -> %s" % file_path)
		return {}

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("KenKenLoader: Failed to open puzzle file -> %s" % file_path)
		return {}

	var content := file.get_as_text()
	file.close()
	return parse_puzzle_text(content, file_path)


static func parse_puzzle_text(content: String, source_label: String = "") -> Dictionary:
	var size: int = 0
	var grid: Array = []
	var cages: Array = []
	var section: String = ""

	for raw_line in content.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue

		if line.begins_with("SIZE "):
			size = int(line.substr(5).strip_edges())
			continue
		if line == "GRID":
			section = "GRID"
			continue
		if line == "CAGES":
			section = "CAGES"
			continue

		if section == "GRID":
			var compact := line.replace(" ", "").replace("\t", "")
			if compact.length() != size:
				push_error("KenKenLoader: Invalid grid row length (%s)" % source_label)
				return {}
			var row: Array[int] = []
			for i in range(size):
				var ch := compact[i]
				if ch == "." or ch == "0":
					row.append(0)
				elif ch >= "1" and ch <= "9":
					row.append(int(ch))
				else:
					push_error("KenKenLoader: Invalid grid char '%s' (%s)" % [ch, source_label])
					return {}
			grid.append(row)
		elif section == "CAGES":
			var parts := line.split(" ", false)
			if parts.size() < 3:
				push_error("KenKenLoader: Invalid cage line '%s' (%s)" % [line, source_label])
				return {}
			var target := int(parts[0])
			var op := parts[1]
			var cells: Array = []
			for i in range(2, parts.size()):
				var coords := parts[i].split(",")
				if coords.size() != 2:
					push_error("KenKenLoader: Invalid cage coord '%s' (%s)" % [parts[i], source_label])
					return {}
				cells.append(Vector2i(int(coords[0]), int(coords[1])))
			cages.append({
				"target": target,
				"op": op,
				"cells": cells,
			})

	if size <= 0 or grid.size() != size or cages.is_empty():
		push_error("KenKenLoader: Incomplete puzzle data (%s)" % source_label)
		return {}

	return {
		"size": size,
		"grid": grid,
		"cages": cages,
	}
