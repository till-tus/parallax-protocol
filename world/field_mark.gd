extends Decal

# Project onto the walkable deck alone. In particular, a field crossing
# the bridge must not float in midair or paint a passing pilot.
const DECK_LAYER=1<<8
const SIZE=256
const STAMP=preload("res://world/field_mark.gdshader")
var pattern=DrawableTexture2D.new()
var ink=ShaderMaterial.new()
# Texture blits require an input, even when the shader generates every pixel.
var source=ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RGBA8))
var thermal:bool
var last_frame:=-1
var reversed:=false

func setup(spec,is_thermal:bool):
	thermal=is_thermal
	cull_mask=DECK_LAYER
	position=spec.base
	pattern.setup(SIZE,SIZE,DrawableTexture2D.DRAWABLE_FORMAT_RGBA8,Color.TRANSPARENT,false)
	ink.shader=STAMP
	texture_emission=pattern
	upper_fade=.1
	lower_fade=.1

func advance(state,t:float,motion:float,flashes:bool):
	var inverse:bool=state.steam if thermal else state.push
	var frame=floori(t*16.) if motion>0. else 0
	emission_energy=minf(1.,state.left*4.)*(.92 if flashes else .41)
	if last_frame==frame and inverse==reversed:return
	if last_frame<0 or inverse!=reversed:
		reversed=inverse
		var radius=(8.6 if inverse else 9.5) if thermal else 12.
		size=Vector3(radius*1.72,.24,radius*1.72)
		modulate=Color("ff8638" if inverse else ("74ecff" if thermal else "629bff"))
	last_frame=frame
	# Only refresh the small decal atlas region while the apparatus runs.
	# Polarity and temperature changes always redraw, even at zero motion.
	var params=Color(float(thermal),float(inverse),1.,float(frame%32)/32.)
	pattern.blit_rect(Rect2i(0,0,SIZE,SIZE),source,params,0,ink)
