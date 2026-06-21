extends Node2D

#region Board configuration

const ROWS = 7
const COLS = 11
const CELL_SIZE = 70

var start_x = -385
var start_y = -190
var draw_debug_grid = false

var selected_cell = Vector2i(-1, -1)
var occupied_cells = {}
var blocked_build_cells = {}

var spawn_cell = Vector2i(10, 3)
var base_cell = Vector2i(0, 3)

var tower_scene = preload("res://scenes/towers/machine_gun_tower.tscn")

const BLOCKED_BUILD_CELLS_BY_LEVEL = [
	[],
	[
		Vector2i(0, 0),
		Vector2i(7, 1),
		Vector2i(2, 2),
		Vector2i(7, 4),
		Vector2i(1, 5),
		Vector2i(6, 6)
	],
	[]
]

#endregion

#region Drawing and input


func _draw():
	for row in range(ROWS):
		for col in range(COLS):
			var cell = Vector2i(col, row)

			var pos = Vector2(
				start_x + col * CELL_SIZE,
				start_y + row * CELL_SIZE
			)

			var rect = Rect2(pos, Vector2(CELL_SIZE, CELL_SIZE))
			if draw_debug_grid:
				draw_rect(rect, Color(0.25, 0.45, 0.25, 0.25), true)
				draw_rect(rect, Color.BLACK, false, 2)

			if selected_cell == cell:
				if blocked_build_cells.has(cell):
					draw_rect(rect, Color(0.9, 0.12, 0.12, 0.5), true)
					draw_rect(rect, Color.RED, false, 4)
				else:
					draw_rect(rect, Color(0.9, 0.9, 0.2, 0.5), true)
					draw_rect(rect, Color.YELLOW, false, 4)


func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_pos = get_global_mouse_position()

		var col = floori((mouse_pos.x - start_x) / CELL_SIZE)
		var row = floori((mouse_pos.y - start_y) / CELL_SIZE)

		var clicked_cell = Vector2i(col, row)

		if not is_inside_board(clicked_cell):
			return

		selected_cell = clicked_cell

		if selected_cell == spawn_cell:
			print("You cannot place a tower on the spawn tile")
			queue_redraw()
			return

		if selected_cell == base_cell:
			print("You cannot place a tower on the base tile")
			queue_redraw()
			return

		if blocked_build_cells.has(selected_cell):
			var main = get_tree().current_scene

			if main.has_method("show_status"):
				main.show_status("You cannot build on rocks.")

			queue_redraw()
			return

		if occupied_cells.has(selected_cell):
			var scene_main = get_tree().current_scene

			if scene_main.has_method("select_tower"):
				scene_main.select_tower(occupied_cells[selected_cell])

			queue_redraw()
			return

		var main = get_tree().current_scene

		if not main.has_method("try_buy_tower") or not main.try_buy_tower():
			queue_redraw()
			return

		var tower = tower_scene.instantiate()
		tower.global_position = cell_to_world(selected_cell)
		tower.grid_cell = selected_cell
		tower.board = self

		get_parent().get_node("Towers").add_child(tower)
		tower.set_process(not main.secret_build_phase)
		tower.set_physics_process(not main.secret_build_phase)
		occupied_cells[selected_cell] = tower

		recalculate_all_zombies()
		queue_redraw()

#endregion

#region Coordinate helpers


func configure_for_level(level_index: int):
	blocked_build_cells.clear()
	var safe_level_index = clampi(level_index, 0, BLOCKED_BUILD_CELLS_BY_LEVEL.size() - 1)

	for cell in BLOCKED_BUILD_CELLS_BY_LEVEL[safe_level_index]:
		blocked_build_cells[cell] = true


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(
		start_x + cell.x * CELL_SIZE + CELL_SIZE / 2,
		start_y + cell.y * CELL_SIZE + CELL_SIZE / 2
	)


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		floori((world_pos.x - start_x) / CELL_SIZE),
		floori((world_pos.y - start_y) / CELL_SIZE)
	)


func is_inside_board(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS


func is_cell_blocked(cell: Vector2i) -> bool:
	return occupied_cells.has(cell)


func is_terrain_blocked(cell: Vector2i) -> bool:
	return blocked_build_cells.has(cell)


func get_neighbors(cell: Vector2i) -> Array:
	return [
		cell + Vector2i(1, 0),
		cell + Vector2i(-1, 0),
		cell + Vector2i(0, 1),
		cell + Vector2i(0, -1)
	]

#endregion

#region Pathfinding


func find_path(start_cell: Vector2i, end_cell: Vector2i) -> Array:
	return find_path_with_blocked_cells(start_cell, end_cell, true)


func find_path_ignoring_towers(start_cell: Vector2i, end_cell: Vector2i) -> Array:
	return find_path_with_blocked_cells(start_cell, end_cell, false)


func find_path_with_blocked_cells(start_cell: Vector2i, end_cell: Vector2i, avoid_towers: bool) -> Array:
	var queue = []
	var came_from = {}

	queue.append(start_cell)
	came_from[start_cell] = null

	while queue.size() > 0:
		var current = queue.pop_front()

		if current == end_cell:
			break

		for next in get_neighbors(current):
			if not is_inside_board(next):
				continue

			if is_terrain_blocked(next) and next != start_cell and next != end_cell:
				continue

			if avoid_towers and is_cell_blocked(next) and next != start_cell and next != end_cell:
				continue

			if came_from.has(next):
				continue

			queue.append(next)
			came_from[next] = current

	if not came_from.has(end_cell):
		return []

	var path = []
	var current = end_cell

	while current != null:
		path.push_front(current)
		current = came_from[current]

	return path


func get_blocking_tower_attack_data(start_cell: Vector2i) -> Dictionary:
	var path_to_base = find_path_ignoring_towers(start_cell, base_cell)

	for cell in path_to_base:
		if not occupied_cells.has(cell):
			continue

		var tower = occupied_cells[cell]

		if tower == null or not is_instance_valid(tower):
			continue

		var path_to_tower_neighbor = find_path_to_adjacent_of_tower(start_cell, cell)

		if path_to_tower_neighbor.is_empty():
			continue

		return {
			"tower": tower,
			"path": path_to_tower_neighbor
		}

	return get_best_tower_attack_data(start_cell)


func find_path_to_adjacent_of_tower(start_cell: Vector2i, tower_cell: Vector2i) -> Array:
	var best_path = []
	var best_length = 999999

	for neighbor in get_neighbors(tower_cell):
		if not is_inside_board(neighbor):
			continue

		if is_terrain_blocked(neighbor):
			continue

		if is_cell_blocked(neighbor):
			continue

		var path = find_path(start_cell, neighbor)

		if path.is_empty():
			continue

		if path.size() < best_length:
			best_length = path.size()
			best_path = path

	return best_path


func get_best_tower_attack_data(start_cell: Vector2i) -> Dictionary:
	var best_tower = null
	var best_path = []
	var best_length = 999999

	for tower_cell in occupied_cells.keys():
		var tower = occupied_cells[tower_cell]

		if tower == null or not is_instance_valid(tower):
			continue

		var path_to_tower_neighbor = find_path_to_adjacent_of_tower(start_cell, tower_cell)

		if path_to_tower_neighbor.is_empty():
			continue

		if path_to_tower_neighbor.size() < best_length:
			best_length = path_to_tower_neighbor.size()
			best_tower = tower
			best_path = path_to_tower_neighbor

	return {
		"tower": best_tower,
		"path": best_path
	}

#endregion

#region Tower updates


func remove_tower_at(cell: Vector2i):
	if occupied_cells.has(cell):
		occupied_cells.erase(cell)

	recalculate_all_zombies()
	queue_redraw()


func recalculate_all_zombies():
	var zombies = get_parent().get_node("Zombies").get_children()

	for zombie in zombies:
		if zombie.has_method("recalculate_path"):
			zombie.recalculate_path()

#endregion
