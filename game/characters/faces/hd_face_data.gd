extends Resource
## The parts of an HD head (built by tools/build_martial.gd, put together by hd_face.gd):
## name -> {"mat", "arrays" (a surface), "shapes" (slider -> [vertex numbers, movements]), "follow" (hair: the four
## skin points each vertex moves with, and how much), "weld" (head: which vertices are the same point)}.
@export var parts := {}
