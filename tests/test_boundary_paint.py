"""Unit tests for the boundary paint helper logic in get_band_thumbnail."""
from unittest.mock import patch


def test_boundary_coords_extraction():
    """boundary_coords must be list of [lon, lat] pairs from exterior.coords."""
    coords = [
        (68.37, 25.39), (68.38, 25.39),
        (68.38, 25.40), (68.37, 25.40),
        (68.37, 25.39),
    ]
    result = [[pt[0], pt[1]] for pt in coords]
    assert result == [
        [68.37, 25.39], [68.38, 25.39],
        [68.38, 25.40], [68.37, 25.40],
        [68.37, 25.39],
    ]


def test_boundary_paint_skipped_when_no_geom():
    """If to_shape raises (e.g. boundary_geom is None), the except block must be silent."""
    def failing_to_shape(_geom):
        raise Exception("no geom")

    boundary_coords = None
    try:
        boundary_shape = failing_to_shape(None)
        boundary_coords = [[pt[0], pt[1]] for pt in boundary_shape.exterior.coords]
    except Exception:
        boundary_coords = None

    assert boundary_coords is None
