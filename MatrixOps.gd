extends Node
const EPSILON: float = 1e-13
func smvm(sparse_keys: PackedInt32Array, sparse_values: PackedFloat64Array, vector: PackedFloat64Array, output: PackedFloat64Array) -> void:
	var shared: int = vector.size()
	for i in range(sparse_keys.size()):
		var key: int = sparse_keys[i]
		var value: float = sparse_values[i]
		var row: int = key / shared
		var col: int = key % shared
		output[row] += value * vector[col]
func dense_GE(matrix: PackedFloat64Array, vector: PackedFloat64Array, output: PackedFloat64Array) -> bool:
	var shared: int = vector.size()
	for variable in range(shared):
		var max_row: int = variable
		var max_abs_val: float = abs(matrix[variable * shared + variable])
		for row in range(variable + 1, shared):
			var current_abs_val: float = abs(matrix[row * shared + variable])
			if current_abs_val > max_abs_val:
				max_abs_val = current_abs_val
				max_row = row
		if max_abs_val < EPSILON:
			return false
		if max_row != variable:
			for col in range(shared):
				var temp_matrix: float = matrix[variable * shared + col]
				matrix[variable * shared + col] = matrix[max_row * shared + col]
				matrix[max_row * shared + col] = temp_matrix
			var temp_vector: float = vector[variable]
			vector[variable] = vector[max_row]
			vector[max_row] = temp_vector
		var pivot: float = matrix[variable * shared + variable]
		for row in range(variable + 1, shared):
			var multiplier: float = matrix[row * shared + variable] / pivot
			for col in range(variable, shared):
				matrix[row * shared + col] -= matrix[variable * shared + col] * multiplier
			vector[row] -= vector[variable] * multiplier
	output.resize(shared)
	for row in range(shared - 1, -1, -1):
		var sum: float = vector[row]
		for col in range(row + 1, shared):
			sum -= matrix[row * shared + col] * output[col]
		output[row] = sum / matrix[row * shared + row]
	return true