class_name StoneGlow
extends RefCounted
## The one colour of the black stone's corruption: a sickly toxic green (owner decision, stage E3).
## Used for the stone's emission, its lights, Harl's glowing marks and the Corrupted Grip wash.

const EMISSION := Color(0.35, 0.95, 0.45)
const LIGHT := Color(0.3, 0.85, 0.4)
## Dim emission for dark crystals that only just glow.
const EMISSION_DIM := Color(0.08, 0.28, 0.1)
## Translucent wash over a body (Corrupted Grip).
const WASH := Color(0.2, 0.7, 0.3, 0.4)
