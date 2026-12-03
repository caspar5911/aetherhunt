extends RefCounted
## The game's UI style in one place: deep forest-green panels with rounded corners, big thumb-sized buttons, a warm
## gold accent for the main action. Shared by the home screen and the in-hunt buttons.
## Variations: "PrimaryButton" (gold, the one main action), "CardButton" (selectable cards), "Title", "Muted".

const BG := Color("0b1724")
const PANEL := Color("132c3a")
const PANEL_EDGE := Color("34616b")
const BUTTON := Color("203d4c")
const BUTTON_HOVER := Color("2b5766")
const BUTTON_PRESSED := Color("17323e")
const GOLD := Color("dfbb77")
const GOLD_HOVER := Color("f3d79e")
const TEXT := Color("f1eedf")
const MUTED := Color("a1bcc5")


static func box(colour: Color, radius: int = 16, edge: Color = Color.TRANSPARENT, edge_w: int = 0, pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(radius)
	if edge_w > 0:
		s.border_color = edge
		s.set_border_width_all(edge_w)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = true
	return s


static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 12, PANEL_EDGE, 1, 18))
	# buttons
	t.set_stylebox("normal", "Button", box(BUTTON, 10, PANEL_EDGE, 1))
	t.set_stylebox("hover", "Button", box(BUTTON_HOVER, 14))
	t.set_stylebox("pressed", "Button", box(BUTTON_PRESSED, 14))
	t.set_stylebox("focus", "Button", box(Color.TRANSPARENT, 14, GOLD, 2))
	t.set_stylebox("disabled", "Button", box(Color("1c2b28"), 14))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color("6d817a"))
	t.set_font_size("font_size", "Button", 20)
	# the one main action
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", box(GOLD, 18))
	t.set_stylebox("hover", "PrimaryButton", box(GOLD_HOVER, 18))
	t.set_stylebox("pressed", "PrimaryButton", box(Color("d99a26"), 18))
	t.set_stylebox("disabled", "PrimaryButton", box(Color("5b4a25"), 18))
	t.set_color("font_color", "PrimaryButton", Color("2a1a05"))
	t.set_color("font_focus_color", "PrimaryButton", Color("2a1a05"))
	t.set_color("font_hover_color", "PrimaryButton", Color("2a1a05"))
	t.set_color("font_pressed_color", "PrimaryButton", Color("2a1a05"))
	t.set_font_size("font_size", "PrimaryButton", 34)
	# selectable cards (weapon, monster): gold edge when chosen
	t.set_type_variation("CardButton", "Button")
	t.set_stylebox("normal", "CardButton", box(BUTTON, 16, PANEL_EDGE, 2, 12))
	t.set_stylebox("hover", "CardButton", box(BUTTON_HOVER, 16, PANEL_EDGE, 2, 12))
	t.set_stylebox("pressed", "CardButton", box(Color("244b58"), 16, GOLD, 4, 12))
	t.set_stylebox("hover_pressed", "CardButton", box(Color("2b5966"), 16, GOLD, 4, 12))
	t.set_stylebox("disabled", "CardButton", box(Color("1a2926"), 16, Color("24352f"), 2, 12))
	t.set_font_size("font_size", "CardButton", 19)
	# text
	t.set_type_variation("Title", "Label")
	t.set_font_size("font_size", "Title", 40)
	t.set_color("font_color", "Title", GOLD)
	t.set_type_variation("Heading", "Label")
	t.set_font_size("font_size", "Heading", 22)
	t.set_color("font_color", "Heading", TEXT)
	t.set_type_variation("Muted", "Label")
	t.set_font_size("font_size", "Muted", 16)
	t.set_color("font_color", "Muted", MUTED)
	# progress bars
	t.set_stylebox("background", "ProgressBar", box(Color("0d1916"), 8, Color.TRANSPARENT, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, 8, Color.TRANSPARENT, 0, 0))
	t.set_font_size("font_size", "ProgressBar", 1)
	return t
