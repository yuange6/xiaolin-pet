extends Node
func _ready():call_deferred("run")
func run():
 var app=load("res://main.tscn").instantiate();add_child(app)
 await get_tree().process_frame
 app.pet.change("look",1000);app.pet.utility.clock=0;Save.data.life.autonomy=false
 app.open_bubble();app.bubble.input.text="你好";app.bubble.send()
 app.world.summon("water",app.pet.pos+Vector2(-100,170),app.root.theme)
 app.world.summon("ball",app.pet.pos+Vector2(-220,160),app.root.theme)
 print("V5_DESKTOP_READY")

 await get_tree().create_timer(2).timeout
 await RenderingServer.frame_post_draw
 app.bubble.get_texture().get_image().save_png("user://v5-bubble.png")
 app.world.objects.water.get_texture().get_image().save_png("user://v5-water.png")
 print("V5_CAPTURE_READY")
