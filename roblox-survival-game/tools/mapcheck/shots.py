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

# Arena place shots: name -> (camera, target, fov, (region centre x, z, half-size), night 0..1)
WORLD_SHOTS = {
    "stadium_overview": ((0, 95, 190), (0, 0, -10), 60, (0, 0, 180), 0.0),
    "stadium_track": ((-40, 5, 30), (40, 14, -20), 70, (0, 0, 180), 0.0),
    "stadium_floats": ((-12, 8, -6), (-44, 4, -26), 64, (0, 0, 180), 0.0),
    "stadium_vip": ((0, 6, -20), (0, 20, 80), 62, (0, 0, 180), 0.0),
    "stadium_stage": ((30, 12, 0), (0, 8, 0), 60, (0, 0, 180), 0.0),
    "launch_hall": ((-14, -66, 1600 - 24), (26, -72, 1600 + 34), 78, (0, 1600, 75), 0.85),
    "launch_pod": ((9, -74.5, 1600 + 35), (0, -76, 1600 + 46), 60, (0, 1600, 75), 0.85),
    "arena_surface": ((0, 40, 1600 - 110), (0, 0, 1600), 60, (0, 1600, 230), 0.0),
}
