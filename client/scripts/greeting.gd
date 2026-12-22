class_name Greeting
extends RefCounted
## Builds greeting text.


static func hello(name: String = "world") -> String:
	return "Hello, %s!" % name
