class_name SudokuLoader
extends RefCounted
## Loads a 9x9 Sudoku puzzle from a plain .txt file.
##
## Supported format:
## - Lines starting with '#' and empty lines are ignored.
## - Remaining 9 lines each contain 9 characters: '1'-'9' for clues, '0' or '.' for empty.

const GRID_SIZE: int = 9


static func load_puzzle_from_txt(file_path: String) -> Array:
	if not FileAccess.file_exists(file_path):
		push_error("SudokuLoader: Puzzle file not found -> %s" % file_path)
		return []

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("SudokuLoader: Failed to open puzzle file -> %s" % file_path)
		return []

	var content := file.get_as_text()
	file.close()
	return parse_puzzle_text(content, file_path)


static func parse_puzzle_text(content: String, source_label: String = "") -> Array:
	var grid: Array = []
	var lines := content.split("\n")

	for raw_line in lines:
		var line := raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue

		# Strip spaces/tabs so both "530070000" and "5 3 0 0 7 0 0 0 0" work.
		line = line.replace(" ", "").replace("\t", "")
		if line.length() != GRID_SIZE:
			push_error("SudokuLoader: Expected %d chars in row, got %d (%s)" % [GRID_SIZE, line.length(), source_label])
			return []

		var row: Array[int] = []
		for i in range(GRID_SIZE):
			var ch := line[i]
			if ch == "." or ch == "0":
				row.append(0)
			elif ch >= "1" and ch <= "9":
				row.append(int(ch))
			else:
				push_error("SudokuLoader: Invalid char '%s' in puzzle (%s)" % [ch, source_label])
				return []
		grid.append(row)

	if grid.size() != GRID_SIZE:
		push_error("SudokuLoader: Expected %d rows, got %d (%s)" % [GRID_SIZE, grid.size(), source_label])
		return []

	return grid
