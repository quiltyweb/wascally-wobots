extends GutTest
## Tests for the Greeting helper.


func test_hello_defaults_to_world() -> void:
	assert_eq(Greeting.hello(), "Hello, world!")


func test_hello_uses_the_given_name() -> void:
	assert_eq(Greeting.hello("Wobot"), "Hello, Wobot!")
