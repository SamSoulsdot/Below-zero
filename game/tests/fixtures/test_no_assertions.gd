extends TestCase
## Fixture: un test senza asserzioni deve essere considerato fallito.


func test_does_nothing() -> void:
	var x: int = 1
	x += 1
