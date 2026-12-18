# FootBomb result timing

The two kicker approach movements each target 0.20 seconds (0.40 seconds total). Ball flight targets 0.30 seconds and the common response window targets 0.48 seconds. The missed-shot explosion starts after the response, with a 0.30-second result hold. Round preparation and fades are unchanged.

The eight supplied bot animation files under `assets/net-game-footbomb/bots/` have identical five-frame left/right jump durations: 0.05, 0.04, 0.25, 0.04, 0.04 seconds. Movement lasts 0.38 seconds, total animation 0.42 seconds. Contact at 70% of movement is 0.266 seconds into the jump, during the central airborne frame. The planner delays side jumps by 0.034 seconds to synchronize ball arrival; longer custom assets may extend the response. Sprite geometry, Ball points, idle/walk states and END holds are unchanged. No separate kick state exists in the supplied assets. Do not rerun the older retiming utility on these replacements.

The confirmation label uses scale 1.5 and its existing auto-sized translucent panel. Direction selection uses virtual Y=79, while other selectors retain Y=5. Role panels move down eight rendered pixels, with fallback text moved by four virtual pixels. Verify spacing in the live client.

Configuration is in `constants.lua`. Run `texlua scripts/ezlibs-custom/footbomb/tests/test_result_timeline.lua` from the server root. Referee and selector navigation guards are unchanged.

Direction arrows share the defender baseline; the kicker cursor receives a six-virtual-pixel vertical origin correction, including during bobbing. The confirmation panel starts at raw Y=152 (virtual text Y=79 minus raw padding), ten rendered pixels above its previous position to clear the ball while retaining space below the arrows. These offsets are calibrated from client screenshots and should be verified in-game.

### Role indicator icons

Both role icons use `UI.ROLE_ICON_SCALE = 2.0` (twice the previous size). The shared symmetric icon slots and centered role labels remain unchanged.
