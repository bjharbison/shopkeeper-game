class_name SoftBlob
extends RefCounted

## The soft round blobs the views draw with (docs/specs/M1-4a.md): one shadow
## texture and one glow texture, each made once and shared by every sprite that
## uses it. Shadows are drawn by the scene, never painted into a sprite
## (docs/STYLE_GUIDE.md §5), so one picture works on the shelf, in the hand and
## in the bubble.

const SHADOW_TEX_PX := 128
const GLOW_TEX_PX := 256

static var _shadow: GradientTexture2D = null
static var _glow: GradientTexture2D = null
static var _halo: GradientTexture2D = null


static func shadow_texture() -> GradientTexture2D:
	if _shadow == null:
		_shadow = _radial(Style.SHADOW, Style.SHADOW_CORE_ALPHA, SHADOW_TEX_PX)
	return _shadow


static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		_glow = _radial(Style.GLOW, Style.GLOW_CORE_ALPHA, GLOW_TEX_PX)
	return _glow


## The hint's halo behind a thing (docs/specs/M3-2.md): white, full at the
## middle, fading to nothing at the rim. The view colours it with modulate.
static func halo_texture() -> GradientTexture2D:
	if _halo == null:
		_halo = _radial(Color.WHITE, 1.0, GLOW_TEX_PX)
	return _halo


static func make_shadow() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = true
	s.texture = shadow_texture()
	return s


## Centre the blob on `center`, draw it `half * 2` across, at `strength` alpha.
## Only sets properties, so a view can call it every frame.
static func place(blob: Sprite2D, center: Vector2, half: Vector2, strength: float) -> void:
	blob.position = center
	var tex := blob.texture
	if tex != null and tex.get_width() > 0 and tex.get_height() > 0:
		blob.scale = Vector2(half.x * 2.0 / float(tex.get_width()), half.y * 2.0 / float(tex.get_height()))
	blob.modulate = Color(1, 1, 1, clampf(strength, 0.0, 1.0))


static func _radial(col: Color, core_alpha: float, px: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, core_alpha), Color(col.r, col.g, col.b, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = px
	t.height = px
	return t
