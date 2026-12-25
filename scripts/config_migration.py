"""Read legacy presentation settings without changing canonical user content."""
import copy

# Retired experimental fields are accepted only by this migration boundary.
RETIRED = frozenset(('displayMode', 'modeStyles', 'carouselUnit', 'carouselLoop',
    'carouselRadius', 'carouselIconSize', 'carouselSpacing', 'carouselDuration',
    'carouselBackground', 'circularPosition', 'circularBackgroundShape',
    'carouselRotateIcons', 'circularRows', 'arcBoundarySeparators', 'heroOffsetX',
    'heroOffsetY', 'circularOuterDiameter', 'circularInnerDiameter',
    'circularRadialPosition', 'circularAngularOffset'))


def stable(value):
    """Return a detached stable configuration; unknown fields remain for validation."""
    result = copy.deepcopy(value)
    if not isinstance(result, dict):
        return result
    appearances = [result.get('appearance')]
    presets = result.get('stylePresets', [])
    if isinstance(presets, list):
        appearances += [p.get('appearance') for p in presets if isinstance(p, dict)]
    for appearance in appearances:
        if isinstance(appearance, dict):
            for key in RETIRED:
                appearance.pop(key, None)
    return result
