class_name UiKit
extends RefCounted
## Pieces of Robb's painted UI kit (assets/ui/<sheet>/<piece>.png, cut by
## tools/slice_ui.py) for any screen to draw. Every call says whether it drew:
## if a piece is missing the screen falls back to its plain rectangles.
##
##   if not UiKit.nine(self, "ui_menu", "menu_frame", rect, 16):
##       draw_rect(rect, Color.BLACK)

const ROOT := "res://assets/ui/"

## Kept here: a texture nobody holds is freed after the draw and comes out white.
static var _held := {}


static func piece(sheet: String, piece_name: String) -> Texture2D:
	var path := "%s%s/%s.png" % [ROOT, sheet, piece_name]
	if not _held.has(path):
		_held[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _held[path]


## A panel whose corners keep their size while the sides and middle stretch.
static func nine(item: CanvasItem, sheet: String, piece_name: String, rect: Rect2, margin: int, tint := Color.WHITE) -> bool:
	var tex := piece(sheet, piece_name)
	if tex == null:
		return false
	RenderingServer.canvas_item_add_nine_patch(item.get_canvas_item(), rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2(margin, margin), Vector2(margin, margin), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	return true


## Like nine(), but only the border: what's inside `rect` stays visible.
static func frame(item: CanvasItem, sheet: String, piece_name: String, rect: Rect2, margin: int, tint := Color.WHITE) -> bool:
	var tex := piece(sheet, piece_name)
	if tex == null:
		return false
	RenderingServer.canvas_item_add_nine_patch(item.get_canvas_item(), rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2(margin, margin), Vector2(margin, margin), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, false, tint)
	return true


## Like nine() but with a different margin on each side (a wide left end that holds a picture socket, say).
static func nine_edges(item: CanvasItem, sheet: String, piece_name: String, rect: Rect2, left: int, top: int, right: int, bottom: int, tint := Color.WHITE) -> bool:
	var tex := piece(sheet, piece_name)
	if tex == null:
		return false
	RenderingServer.canvas_item_add_nine_patch(item.get_canvas_item(), rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2(left, top), Vector2(right, bottom), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	return true


## A piece stretched to fill `rect`.
static func fill(item: CanvasItem, sheet: String, piece_name: String, rect: Rect2, tint := Color.WHITE) -> bool:
	var tex := piece(sheet, piece_name)
	if tex == null:
		return false
	item.draw_texture_rect(tex, rect, false, tint)
	return true


## A piece at its own size. Returns its size (zero if missing).
static func at(item: CanvasItem, sheet: String, piece_name: String, pos: Vector2, tint := Color.WHITE) -> Vector2:
	var tex := piece(sheet, piece_name)
	if tex == null:
		return Vector2.ZERO
	item.draw_texture(tex, pos, tint)
	return tex.get_size()
