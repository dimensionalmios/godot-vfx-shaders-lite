# VFX Shaders Lite (free) - Godot 4

![VFX Shaders Lite demo](media/promo.gif)

Three effects, one shader file each, no texture and no script: a magic circle that draws
itself in, a stylised waterfall and a lightning bolt. Put a shader on a ColorRect and it
works. Made by Dimension Almios, MIT licence.

- **Magic circle** (`magic_circle_lite.gdshader`): two rings, a band of rune marks turning
  one way, a star turning the other and a small core. Sharp at any size.
- **Waterfall** (`waterfall_lite.gdshader`): broad sheets of water in two shades, white
  streaks racing down, foam at the top and at the bottom, sides that swell and thin as the
  water runs down.
- **Lightning** (`lightning_lite.gdshader`): a jagged bolt with two thinner branches and a
  glow, which changes shape several times a second.

Godot 4.3 and newer, Forward+, Mobile and Compatibility.

## Install
Copy the `addons/almios_vfx_shaders_lite` folder into your project. There is no plugin to
enable.

## Use
Add a **ColorRect**, give it a new **ShaderMaterial** and load one of the three shaders in
it. The rect's own colour tints the effect and its alpha fades it.

### Magic circle
Use a square ColorRect. To lay the circle on the ground of a side view, squash the rect
(scale y around 0.3). It is additive, so it glows over a dark scene, and it draws nothing but
its lines. In a transparent SubViewport (the same goes for the lightning), show the viewport's
texture with a CanvasItemMaterial set to Premult Alpha, or the glow comes out at half
strength. Animate `appear` from 0 to 1 to summon it:

```gdscript
extends ColorRect

func summon() -> void:
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("appear", 0.0)
	create_tween().tween_property(mat, "shader_parameter/appear", 1.0, 1.0)
```

| Setting | What it does |
| --- | --- |
| `color`, `glow` | The colour of the lines and how far they glow. |
| `appear` | From 0 to 1 the circle draws itself in. |
| `spin` | How fast the rune band turns; the star turns the other way. Set it once, like `speed` of the waterfall. |
| `star_points` | 3 gives a six-pointed star, 4 an eight-pointed one, up to 8. |
| `runes` | How many marks around the band (rounded to a whole number). |
| `line_width` | Thickness of the lines. |

### Waterfall
Use a tall ColorRect and size it to the fall. The water keeps a small margin inside the
rect for its sides to move in.

| Setting | What it does |
| --- | --- |
| `speed` | How fast the water falls. Set it once: it multiplies the clock, so changing it while the fall shows makes the picture jump. |
| `sheets` | How many broad sheets across the fall. |
| `streaks` | The amount of white falling streaks, 0 for none. |
| `water`, `water_dark`, `foam` | The three colours. The alpha of the first two makes the fall see-through. |
| `foam_top`, `foam_bottom` | The foam where the water pours over the edge and where it lands. |
| `edge_wobble` | How much the sides swell and thin, up to a seventh of the width. 0 gives straight sides. |
| `edge_foam` | A band of lighter water and a foam line along the sides. 0 (the default) for none. |

### Lightning
The bolt runs from the middle of the top edge of the rect to the middle of its bottom edge:
move, stretch or rotate the rect to aim it. It is additive and fades out before the sides
of the rect, so give it some width. Tween `strength` from 1 to 0 for a strike:

```gdscript
extends ColorRect

func strike() -> void:
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("seed", randf() * 100.0)
	mat.set_shader_parameter("strength", 1.0)
	create_tween().tween_property(mat, "shader_parameter/strength", 0.0, 0.4)
```

| Setting | What it does |
| --- | --- |
| `color`, `glow` | The colour of the bolt and how far it glows. |
| `strength` | 1 the full bolt, 0 nothing. |
| `width` | Thickness of the bolt. |
| `jag` | How far the bolt wanders sideways. |
| `flicker` | New shapes a second. |
| `seed` | Another value gives another family of shapes. |

## Demo
Open `demo/demo.tscn`: 1, 2 and 3 switch the scene. Space summons the circle again and C
changes its colour, Up and Down change the white streaks of the fall, a click strikes where the
mouse is.

## The full packs
- **Magic Circle FX**: 15 presets, a generator that makes a new seal from a seed, glyph
  rings, 3D and decal versions.
- **Water and Liquids FX**: a fall that plunges under a water surface, lakes, sea, rain,
  lava and ice.
- **Lightning FX**: bolts between two nodes, chains that jump from target to target, storms
  with thunder, 3D.

All three are on https://dimensionalmios.itch.io
