extends Resource
## The parts of an HD head (built by tools/build_martial_head.gd, put together by hd_face.gd):
## name -> {"mat", "arrays" (a surface), "shapes" (slider -> [vertex numbers, movements]), "follow" (hair: the four
## skin points each vertex moves with, and how much), "per" (locks: how many
## vertices share one follow), "weld" (head: which vertices are the same point), "lods"
## (size -> the triangles to draw from further away)}.
@export var parts := {}
