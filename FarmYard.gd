extends RefCounted

# Approach points in world units. Keep the northern crop row (y=900) clear.
const HOME_DOOR := Vector2(565,550)
const HOME_BASE := Rect2(HOME_DOOR-Vector2(255,330),Vector2(510,300))
const GREENHOUSE_DOOR := Vector2(415,1580)
const GREENHOUSE_BASE := Rect2(GREENHOUSE_DOOR-Vector2(250,270),Vector2(500,250))
const FIELD_FIRST := Vector2(810,900)
const FIELD_COLUMNS := 14
const FIELD_ROWS := 8
const BARN_DOOR := Vector2(2470,470)
const BARN_BASE := Rect2(BARN_DOOR-Vector2(190,260),Vector2(380,230))
const WELL := Vector2(1645,805)
const SHIPPING := Vector2(1975,805)
const FIELD_EDGE := 860.0
const BARN_LANE := 550.0
const WELL_FOOT := WELL-Vector2(0,28)
const SHIPPING_FOOT := SHIPPING-Vector2(0,28)
const WELL_BASE := Rect2(WELL_FOOT-Vector2(94,125),Vector2(188,125))
const SHIPPING_BASE := Rect2(SHIPPING_FOOT-Vector2(136,135),Vector2(272,135))
