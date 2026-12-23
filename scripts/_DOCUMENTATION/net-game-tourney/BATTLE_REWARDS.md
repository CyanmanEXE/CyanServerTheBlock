# Tournament battle rewards

[Documentation home](../index.md) · [Tournament guide](readme.md) · [Board menus](BOARD_MENU.md) · [EZEncounters external battle API](../ezlibs-scripts/ezencounters/main/index.md)

## Two independent prize systems

| Prize | When awarded | Configuration |
|---|---|---|
| Battle reward | A human fighter's actual native victory that also wins the match (at most once per match) | This guide; **off by default** |
| Champion prize | Tournament completion | Existing `Tournament Money Reward`, `Tournament GP Reward`, and GP stakes settings |

When battle rewards are off, NPC encounters also skip the native battle results scene. The native battle result event still reaches the server, allowing the bracket to continue after every fight. Native PvP presentation is unchanged.

The board owns the reward policy. A hosted party cannot change currency amounts or enable rewards for itself. The host and other players can view the policy on the existing Tournament settings/rules screen. Every tournament snapshots the policy at launch.

## Configure a Tournament Board in Tiled

Add these custom properties to that board's object:

| Property | Type | Default | Purpose |
|---|---|---|---|
| `Tournament Battle Rewards` | bool | false | Explicitly enable battle-result rewards |
| `Tournament Battle Reward Money` | int | 0 | Money granted for a match-winning native victory |
| `Tournament Battle Reward BugFrags` | int | 0 | BugFrags granted for a match-winning native victory |

For example, set the boolean to true, Money to 250 and BugFrags to 2. A match-winning native victory requests a native battle reward screen packet for 250 Money and 2 BugFrags. Omitting the boolean, setting it false, or setting both amounts to zero disables battle rewards. Amounts must be whole, non-negative integers no greater than 2,147,483,647; invalid values become zero. Amounts are optional. Removing a property from the map resets it rather than retaining its previous value on a board rescan.

## When the reward is earned

A tournament match can consist of one or several battles. Before each fight, the shared match rules predict whether a win in that fight would actually clinch the match for each human participant. Only that participant can earn the configured reward, and only through a genuine native victory. Earlier fights skip the reward screen in NPC encounters even when rewards are enabled.

| Format | Human battle outcomes in order | Fight that awards the prize |
|---|---|---|
| Single | Win | 1 |
| Best of 3 | Win, Win | 2 |
| Best of 3 | Loss, Win, Win | 3 (tie-break) |
| Best of 3 | Win, Loss, Win | 3 (tie-break) |
| Best of 5 | Win, Win, Win, Win | 4 |
| Best of 5 | Win, Win, Win, Loss | None; the human still wins the match 3–1 |
| First to 3 | Win, Win, Win | 3 |

Best-of still plays its required initial batch; a tie triggers one additional battle. First-to still finishes immediately when its required wins are reached. In the 250 Money / 2 BugFrags example, a best-of-3 sweep grants only 250 Money and 2 BugFrags, not double. A champion prize, if configured independently, is additional. No overworld compensation is provided for a series winner who loses the deciding fight.

The result-screen flag must be set **before** an NPC battle starts. When a human could clinch but loses instead, that battle may have its normal results presentation enabled, but no prize is granted. If the human can only tie the series by winning the upcoming fight, the results scene is suppressed. Single-battle and native PvP presentation contracts are otherwise unchanged. Use small, administrator-authored amounts, especially on repeatable hosted PvP boards.

## Programmatic configuration

When creating a tournament through `TournamentCore.create_tournament(config)`, add the following to the existing config:

```lua
battle_rewards = {
    enabled = true,
    money = 250,
    bugfrags = 2,
},
```

Omit `battle_rewards` or set it to `false` for the default behavior. These are flat amounts, deliberately not player-editable presets. The existing ezencounters reward definitions support additional score-based configurations; extend the tournament policy centrally if that is needed in the future. HP reward packets are disabled for tournament fights (temporary battle HP belongs to tournament flow). Chip inventory persistence is not implemented by the shared reward processor; do not add display-only chips as real inventory prizes without verifying and implementing ownership.

## Battle dispatch and cleanup

1. `EzLobby` validates the exact tournament activity reservation and provisions the PvE package with the existing encounter hint. PvP still uses the original native PvP dispatch and presentation.
2. The tournament prepares its temporary HP/input state and, **only when enabled and a native win would clinch the match**, registers the eligible human combatant(s) with the existing `ezencounters.register_external_battle` API. NPC simulation does not register anybody. Each NPC fight starts with a fresh `{no_results=true, no_battle_rewards=true}` encounter payload. Only successful registration for an eligible potential match-winning fight changes both flags to false. No reward amounts are passed to the client.
3. Each tournament NPC encounter's `package_build(mob, data)` checks the explicit boolean `data.no_results` before setup and calls the supported `mob:no_results()` client API when true. All other battle content and package IDs remain unchanged. Calls outside tournament flow that omit the flag retain their original results scene behavior. This is independent of reward payout.
4. The native `battle_results` event is consumed by ezencounters once per registered player. Explicit native victory (`reason == 1`) is required; losses, draws, missing/cancelled results, runs and escaped battles do not grant prizes. The reward context must still belong to the exact active tournament lobby.
5. `ezencounters/rewards.lua` handles the native reward packet through `Net.send_player_battle_rewards` and currency persistence through ezmemory. No tournament module sends an additional packet or directly increments currency. Explicit board amounts prevent area/enemy fallback rewards.
6. Failed launch, timeout, transfer, disconnect and native exit without results clear the reward context. PvP context is consumed or cleared separately for each participant, so one participant's Async promise cannot prematurely remove the other participant's rewards. A late result after a timeout is ignored. The existing bracket timeout/forfeit policy does **not** synthesize a reward. A genuine result already processed before a tournament timeout is not revoked.

No changes are made to tournament champion prizes, liberation panel loot, normal encounter reward definitions or runner progression.

## Verification

Run from your server root with a Lua interpreter:

```sh
lua scripts/net-game-tourney/tests/test_battle_rewards.lua
lua scripts/ezlibs-scripts/tests/test_party_tournament_migration.lua
lua scripts/ezlibs-scripts/tests/test_encounter_asset_hints.lua
```

These tests use real tournament, authority and ezencounters modules with mocked engine transport and player balances. The tests cover default suppression, single battles, best-of sweeps and tie-breaks, a series winner losing the final fight, first-to early finishes, both player slots, PvP and registration cleanup. The NPC packages from the results-screen update were checked with mocked client build calls for hidden, visible, missing and malformed flags and do not need replacing. Live test a default-off best-of-3 against NPCs (including a tie-break), then enable rewards and verify that earlier NPC fights remain hidden and currency is credited only for the match-winning native victory. The existing native PvP presentation is explicitly unchanged; opt-in PvP payouts continue to rely on the native result reason, only for a participant whose victory would clinch the match. Existing shared reward-processor behavior persists currency even if the native display call is unavailable/fails.
