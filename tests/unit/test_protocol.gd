extends GutTest


func test_hello_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_hello(7, "0.3.1")
	var hello: Protocol.Hello = Protocol.decode_hello(data)
	assert_true(hello.valid)
	assert_eq(hello.protocol, 7)
	assert_eq(hello.game_version, "0.3.1")


func test_welcome_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_welcome(Protocol.VERSION, "1.2.3-beta", 123456)
	var welcome: Protocol.Welcome = Protocol.decode_welcome(data)
	assert_true(welcome.valid)
	assert_eq(welcome.protocol, Protocol.VERSION)
	assert_eq(welcome.last_event_seq, 123456)
	assert_eq(welcome.game_version, "1.2.3-beta")


func test_empty_and_truncated_messages_are_invalid() -> void:
	assert_false(Protocol.decode_hello(PackedByteArray()).valid, "vacio")
	assert_false(Protocol.decode_welcome(PackedByteArray()).valid, "vacio")
	var hello: PackedByteArray = Protocol.encode_hello(1, "0.0.1")
	assert_false(Protocol.decode_hello(hello.slice(0, 3)).valid, "cortado en la cabecera")
	assert_false(Protocol.decode_hello(hello.slice(0, hello.size() - 2)).valid, "texto cortado")
	var welcome: PackedByteArray = Protocol.encode_welcome(1, "0.0.1", 9)
	assert_false(Protocol.decode_welcome(welcome.slice(0, welcome.size() - 1)).valid, "texto cortado")


func test_oversized_version_text_is_rejected() -> void:
	# Un mensaje que declara un texto mas largo de lo permitido no se intenta leer.
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(1)
	buffer.put_u32(100000)
	buffer.put_data("abc".to_utf8_buffer())
	assert_false(Protocol.decode_hello(buffer.data_array).valid)


func test_version_text_is_truncated_when_encoding() -> void:
	var long_text: String = "x".repeat(300)
	var hello: Protocol.Hello = Protocol.decode_hello(Protocol.encode_hello(1, long_text))
	assert_true(hello.valid)
	assert_eq(hello.game_version.length(), Protocol.MAX_VERSION_TEXT_BYTES)


func test_message_kinds_are_never_zero() -> void:
	# 0 se reserva para "sin tipo": un buffer vacio no debe confundirse con un mensaje valido.
	for kind: int in Protocol.Request.values():
		assert_gt(kind, 0)
	for kind: int in Protocol.Event.values():
		assert_gt(kind, 0)
