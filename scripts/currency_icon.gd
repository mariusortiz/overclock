class_name CurrencyIcon
extends Control
## A coin (credits) or a cut gem (gems), drawn rather than imported, for the
## shop's prices and balance. Several gems make a pile, for the gem packs.

enum Kind { COIN, GEM }

const COIN_COLORS := [Color(1.0, 0.82, 0.25), Color(0.8, 0.52, 0.08), Color(1.0, 0.95, 0.65)]
## The facets of a gem, lightest first; one set per gem of a pile.
const GEM_COLORS := [
	[Color(0.8, 0.98, 1.0), Color(0.4, 0.9, 1.0), Color(0.15, 0.68, 1.0), Color(0.08, 0.42, 0.9)],
	[Color(0.95, 0.85, 1.0), Color(0.8, 0.55, 1.0), Color(0.62, 0.32, 1.0), Color(0.4, 0.15, 0.8)],
	[Color(1.0, 0.85, 0.95), Color(1.0, 0.55, 0.8), Color(1.0, 0.3, 0.65), Color(0.75, 0.12, 0.45)],
]
## Where the gems of a pile sit, in gem widths from the middle, back to front.
const PILES := {
	1: [Vector2.ZERO],
	3: [Vector2(0, -0.42), Vector2(-0.5, 0.3), Vector2(0.5, 0.3)],
	6: [Vector2(0, -0.85), Vector2(-0.5, -0.15), Vector2(0.5, -0.15), Vector2(-1.0, 0.55), Vector2(0, 0.55), Vector2(1.0, 0.55)],
}
## How many gem widths a pile takes.
const PILE_SPANS := {1: 1.0, 3: 2.0, 6: 3.0}

var kind := Kind.GEM
## Gems in the pile: 1, 3 or 6.
var count := 1


static func create(icon_kind: Kind, side: float, gem_count := 1) -> CurrencyIcon:
	var icon := CurrencyIcon.new()
	icon.kind = icon_kind
	icon.count = gem_count
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size / 2.0
	if kind == Kind.COIN:
		_draw_coin(center, side / 2.0)
		return
	var width: float = side / PILE_SPANS[count]
	var spots: Array = PILES[count]
	for index in spots.size():
		_draw_gem(center + spots[index] * width, width * 0.94, GEM_COLORS[index % GEM_COLORS.size()])


func _draw_coin(center: Vector2, radius: float) -> void:
	draw_circle(center, radius, COIN_COLORS[1])
	draw_circle(center, radius * 0.86, COIN_COLORS[0])
	draw_arc(center, radius * 0.58, 0.0, TAU, 24, COIN_COLORS[1], maxf(radius * 0.16, 1.5), true)
	draw_arc(center, radius * 0.72, PI * 1.05, PI * 1.45, 8, COIN_COLORS[2], maxf(radius * 0.14, 1.0), true)


## A brilliant cut seen from the side: a crown of three facets over a
## pavilion of three.
func _draw_gem(center: Vector2, width: float, colors: Array) -> void:
	var left := center + Vector2(-0.5, -0.12) * width
	var right := center + Vector2(0.5, -0.12) * width
	var top_left := center + Vector2(-0.28, -0.42) * width
	var top_right := center + Vector2(0.28, -0.42) * width
	var mid_left := center + Vector2(-0.18, -0.12) * width
	var mid_right := center + Vector2(0.18, -0.12) * width
	var tip := center + Vector2(0, 0.5) * width
	draw_colored_polygon([left, top_left, mid_left], colors[1])
	draw_colored_polygon([top_left, top_right, mid_right, mid_left], colors[0])
	draw_colored_polygon([top_right, right, mid_right], colors[2])
	draw_colored_polygon([left, mid_left, tip], colors[2])
	draw_colored_polygon([mid_left, mid_right, tip], colors[1])
	draw_colored_polygon([mid_right, right, tip], colors[3])
	draw_polyline([left, top_left, top_right, right, tip, left], colors[3], maxf(width * 0.04, 1.0), true)
