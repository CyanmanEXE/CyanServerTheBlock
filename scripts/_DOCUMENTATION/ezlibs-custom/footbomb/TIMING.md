# FootBomb result timing

All nine kick/defense combinations use a common 0.55-second target flight window and a minimum 0.90-second response window. The actual flight is extended only when the authored defender contact clock requires it, regardless of outcome. Side jumps retain their authored frame timings and contact at 70% of movement; center defense holds until the common response ends. Catch attachment sampling and movement share the same authored clock. Different path lengths imply different projected speeds; the policy prioritizes consistent arrival timing rather than identical velocity. Walking uses projected distance and the existing walk speeds, without restarting an already selected animation at movement dispatch. Existing scoring, result hold, explosion and reset behavior remain unchanged.

Configuration: `RESULT_FLIGHT_SECONDS`, `RESULT_RESPONSE_SECONDS`, `RESULT_CATCH_JUMP_CONTACT_RATIO` in `constants.lua`. `RESULT_BOMB_MOVE_SPEED` is retained for natural travel estimates. Live visual verification is required, especially for Navis with unusual authored jump durations.

Run `texlua scripts/ezlibs-custom/footbomb/tests/test_result_timeline.lua` from the server root for timing regression coverage.

Referee vertical navigation and selector-axis navigation take priority over simultaneous action inputs. Incompatible held inputs require release before reuse. Authored jump clocks still extend the target where necessary to preserve attachment synchronization.
