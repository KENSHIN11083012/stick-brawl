extends GutTest


func test_parses_key_value_and_flags() -> void:
	var parsed: Dictionary[String, String] = CmdArgs.parse(
		PackedStringArray(["--scenario=empty", "--host", "--out=C:/a b/x.json"])
	)
	assert_eq(parsed.size(), 3)
	assert_eq(parsed["scenario"], "empty")
	assert_eq(parsed["host"], "", "una bandera sin valor existe y esta vacia")
	assert_eq(parsed["out"], "C:/a b/x.json", "los espacios del valor se conservan")


func test_value_may_contain_equals_sign() -> void:
	var parsed: Dictionary[String, String] = CmdArgs.parse(
		PackedStringArray(["--net-sim=50,10,3", "--k=a=b"])
	)
	assert_eq(parsed["net-sim"], "50,10,3")
	assert_eq(parsed["k"], "a=b", "solo el primer '=' separa clave y valor")


func test_ignores_malformed_arguments() -> void:
	var parsed: Dictionary[String, String] = CmdArgs.parse(
		PackedStringArray(["scenario=x", "--", "--=x", "-v"])
	)
	assert_eq(parsed.size(), 0)
