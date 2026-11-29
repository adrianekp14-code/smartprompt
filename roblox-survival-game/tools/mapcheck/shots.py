"""Camera shots for render3d previews, per Hold, in Hold-local coordinates (see Shared/Layout).
Each: name -> (camera position, look-at target, field of view)."""

SHOTS = {
    "Ironvale": {
        "overview": ((110, 150, 250), (0, 0, -30), 55),
        "square": ((0, 7, 44), (0, 20, -60), 68),
        "corner": ((54, 7, 30), (-30, 18, -40), 64),
        "avenue": ((2, 6.5, 205), (0, 14, 60), 62),
        "mine": ((40, 9, -96), (-40, 24, -180), 66),
        "smelter": ((96, 12, -36), (165, 30, -96), 64),
        "barracks": ((-40, 6.5, 206), (-24, 8, 140), 64),
    },
}

DEFAULT = {
    "overview": ((110, 150, 250), (0, 0, -30), 55),
    "square": ((0, 7, 44), (0, 20, -60), 68),
}
