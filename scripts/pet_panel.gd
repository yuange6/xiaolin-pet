class_name PetPanel
extends Window
var app
var page=""
var box: VBoxContainer
var scroll: ScrollContainer
var heading: Label
func _init():
 title="小凛身边";size=Vector2i(320,356);borderless=true;transparent=true;transparent_bg=true;unresizable=true;always_on_top=true;transient=false
func _ready():
 content_scale_size=Vector2i(320,356);content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 var skin=StyleBoxFlat.new();skin.bg_color=Color("102b40f5");skin.border_color=Color("78b6cb");skin.set_border_width_all(1);skin.set_corner_radius_all(15);skin.set_content_margin_all(12)
 var panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);panel.add_theme_stylebox_override("panel",skin);add_child(panel)
 var layout=VBoxContainer.new();layout.add_theme_constant_override("separation",8);panel.add_child(layout)
 var bar=HBoxContainer.new();layout.add_child(bar)
 heading=Label.new();heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_theme_font_size_override("font_size",18);bar.add_child(heading)
 var close=Button.new();close.text="×";close.custom_minimum_size=Vector2(28,28);bar.add_child(close);close.pressed.connect(hide)
 scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;layout.add_child(scroll)
 box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",8);scroll.add_child(box)
 close_requested.connect(hide)
func begin(next: String,caption: String):
 page=next;heading.text=caption
 for child in box.get_children():box.remove_child(child);child.queue_free()
 scroll.scroll_vertical=0
 show();follow(app.pet.pos,app.pet.scale_factor,app.pet.current_area)
func line(text: String,font_size=14) -> Label:
 var label=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_font_size_override("font_size",font_size);box.add_child(label);return label
func action(text: String,callback: Callable,parent: Node=null) -> Button:
 var button=Button.new();button.text=text;button.clip_text=true;button.tooltip_text=text;button.custom_minimum_size=Vector2(0,32);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var skin=StyleBoxFlat.new();skin.bg_color=Color("1b3d54");skin.border_color=Color("38657c");skin.set_border_width_all(1);skin.set_corner_radius_all(8);button.add_theme_stylebox_override("normal",skin)
 var hover=skin.duplicate();hover.bg_color=Color("2e5b72");button.add_theme_stylebox_override("hover",hover)
 (box if parent==null else parent).add_child(button);button.pressed.connect(callback);return button
func grid() -> GridContainer:
 var result=GridContainer.new();result.columns=2;result.add_theme_constant_override("h_separation",6);result.add_theme_constant_override("v_separation",6);box.add_child(result);return result
func field(value: String,placeholder="") -> LineEdit:
 var input=LineEdit.new();input.text=value;input.placeholder_text=placeholder;input.max_length=4000;box.add_child(input);return input
func follow(point: Vector2,factor: float,area: Rect2):
 var fitted=Vector2(320,356).min((area.size-Vector2(16,16)).max(Vector2(160,180)))
 if Vector2i(fitted)!=size:size=Vector2i(fitted)
 var right=point.x+216*factor+8
 var x=right if right+size.x<=area.end.x else point.x-size.x-8
 position=Vector2i(clampf(x,area.position.x,maxf(area.position.x,area.end.x-size.x)),clampf(point.y+252*factor-size.y,area.position.y,maxf(area.position.y,area.end.y-size.y)))
func _unhandled_key_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:hide()
