class_name TestAssert
extends RefCounted

var passed: int = 0
var failed: int = 0
var failures: PackedStringArray = PackedStringArray()


func assert_true(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL: %s" % message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL: %s (expected=%s, actual=%s)" % [message, str(expected), str(actual)])


func summary() -> String:
	return "Passed: %d | Failed: %d" % [passed, failed]
