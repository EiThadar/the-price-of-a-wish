extends Control
## Small native effects stay separate from the background painting.
var clock=0.0
var extra_light=false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	clock+=delta
	queue_redraw()

func _draw() -> void:
	# Rain is confined to the window in the supplied background.
	for i in range(50):
		var x=440.0+fmod(float(i)*43.7,250.0)
		var y=82.0+fmod(float(i)*29.1+clock*(110.0+float(i%5)*15.0),300.0)
		draw_line(Vector2(x,y),Vector2(x-2,y+12),Color(0.62,0.74,0.9,0.13),1.0)
	for i in range(18 if extra_light else 10):
		var x=600.0+float(i)*43.0+sin(clock*.21+float(i))*30.0
		var y=150.0+fmod(float(i)*37.0-clock*7.0+800.0,430.0)
		var a=(sin(clock+float(i))+1.0)*0.1+0.035
		draw_circle(Vector2(x,y),1.6,Color(0.96,0.76,0.45,a))
