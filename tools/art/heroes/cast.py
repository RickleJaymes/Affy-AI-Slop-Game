"""Who they are: build, face, clothes and hair."""
from . import heads, wardrobe
from .body import Hero
from .face import Face

HEROES = {h.id: h for h in [
    Hero("affy", Face(skin="#e6ae8b", blush="#c96650", lip="#b8695c", iris="#6d8796", brow="#4a301e", stubble=.75, stubble_color="#6b4a34", jaw=1.13, chin=1.3, cheeks=.55, brow_ridge=1.15, nose=1.22, nose_len=-.002, bridge=1.1, lips=.85,
                      open_up=.0044, open_low=.0038, hood=.8, smile=.45, wide=1.03, folds=.7, brow_in=-.0035, brow_out=.0005),
         wardrobe.affy, heads.affy, fat=1.14, chest=1.08, limb=1.2, hands=1.08, shoulder=(.201, .442), thigh_at=(.102, -.05), belly=.02, neck_w=1.18, arm_hair=.5, head=1.03),
    Hero("moist", Face(skin="#f0c4a6", blush="#bd6a55", lip="#b56d62", iris="#4a2f1e", brow="#1d130f", jaw=1.12, chin=1.15, cheeks=1.25, brow_ridge=1.05, nose=1.42, nose_tip=1.15, nose_len=-.004, bridge=1.15, lips=1.2, mouth=.98,
                       open_up=.0044, open_low=.0038, hood=1.0, smile=-.45, wide=1.05, folds=.35, brow_thick=1.4, brow_y=.0, brow_in=-.0035, tilt=.0),
         wardrobe.moist, heads.moist, fat=1.3, chest=1.06, limb=1.28, hands=1.08, shoulder=(.208, .439), thigh_at=(.11, -.05), belly=.06, neck_w=1.2, head=1.06),
    Hero("rick", Face(skin="#c98d62", blush="#a5563c", lip="#a85c50", iris="#5a3520", brow="#15100d", jaw=.98, chin=1.0, cheeks=.35, cheekbone=1.1, nose=1.28, nose_len=-.002, bridge=1.05, lips=1.12, mouth=1.12, smile=1.0, grin=.8,
                      open_up=.0045, open_low=.0040, folds=.8, long=1.03, stubble=.9, stubble_color="#1d1512", brow_thick=1.25, brow_in=-.003, moles=((-.05, .092, .0011),)),
         wardrobe.rick, heads.rick, fat=1.0, chest=1.06, limb=1.06, shoulder=(.186, .448), neck_w=1.04, arm_hair=.6),
    Hero("tdog", Face(skin="#e8ae8c", blush="#cf6a55", lip="#c07468", iris="#6a8f8c", brow="#6b4527", jaw=1.12, chin=1.2, cheeks=.35, cheekbone=1.05, brow_ridge=1.2, nose=1.22, nose_len=0, bridge=1.12, lips=.95, open_up=.0041, open_low=.0037, hood=1.0,
                      long=1.04, wide=1.03, smile=.15, folds=.45, brow_y=-.001, brow_in=-.0035, brow_out=.0005, stubble=.5, stubble_color="#8a5a34"),
         wardrobe.tdog, heads.tdog, fat=1.16, chest=1.12, limb=1.26, hands=1.1, shoulder=(.212, .448), thigh_at=(.106, -.05), neck_w=1.24, head=1.05),
    Hero("bd", Face(skin="#cd9468", blush="#a6553c", lip="#a4614f", iris="#4d2d1a", brow="#120d0b", jaw=1.0, chin=1.0, cheeks=.3, cheekbone=1.02, nose=1.34, nose_len=.0005, bridge=1.05, lips=1.05, mouth=.95, smile=-.7,
                    eye=1.26, open_up=.0088, open_low=.0074, hood=-.4, bags=.9, long=1.05, wide=.95, folds=.7, brow_y=.0065, brow_in=.0055, brow_out=-.004, brow_thick=1.5, ears=1.12, stubble=.3, stubble_color="#241a15"),
         wardrobe.bd, heads.bd, fat=.94, chest=.98, limb=.95, gaunt=.0, shoulder=(.172, .442), neck_w=.96),
    Hero("bunny", Face(skin="#9c643f", blush="#8f4028", lip="#a04a48", iris="#3a2013", brow="#160d0a", jaw=.92, chin=.82, cheeks=1.25, cheekbone=1.0, brow_ridge=.62, nose=1.14, nose_tip=.95, nose_len=-.003, bridge=.9, lips=1.22, mouth=1.0, smile=.8, folds=.2,
                       eye=1.2, open_up=.0062, open_low=.0044, tilt=.14, lashes=1.0, bags=.05, freckles=.9, lipstick=.9, brow_thick=.78, brow_y=.003, brow_in=-.003, brow_out=.0025, ears=.9, wide=1.0, long=.97),
         wardrobe.bunny, heads.bunny, female=True, fat=1.06, chest=1.05, limb=1.08, head=.99, hands=.95, shoulder=(.168, .442), thigh_at=(.1, -.05), neck_w=.98, veins=.2),
]}
