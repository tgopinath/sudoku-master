# Monetization

All monetization goes through `autoload/monetization.gd`. Screens only call its public API:

| API | Used by |
|---|---|
| `hints()`, `use_hint()`, `add_hints(n)` | Hint button, achievements, streak rewards |
| `show_rewarded(reward_text, cb)` | Every rewarded ad: lives, revive, +60 s |
| `request_rewarded_hint(cb, n)` | Hint button when out of hints, Home "Free hint", Store, win-screen bonus |
| `note_game_finished()` / `maybe_interstitial(cb)` | Completion screen → New game / Home |
| `purchase(id, cb)`, `owns(id)`, `restore_purchases()` | Store, premium themes, advanced stats |
| `set_game_active(bool)` | Game screen: blocks every ad while a puzzle is in progress |

## Rules built in

- **The player only ever sees an ad they chose.** Every ad starts from a "Watch ad"
  button. Nothing pops up on its own.
- **No interstitials.** `INTERSTITIALS_ENABLED := false`, so `maybe_interstitial` just
  calls back. (The old rule — every 3rd finished game, 3 minutes apart, never mid-puzzle —
  is still in the code if this is ever turned back on.)
- **Lives:** each puzzle starts with `START_LIVES` (5). A wrong digit costs one.
  - Tap **Lives** during play → confirm → ad → +1 life (only while below 5).
  - At 1 life left a toast says once that more are available (no dialog).
  - Out of lives → game over card with **+2 lives · watch ad** (any number of times).
  - Mistake-free mode keeps one life and has no refills.

### Where the rewarded ads are

| Spot | Reward |
|---|---|
| Hint button with 0 hints | +1 hint |
| Home → Free hint, Store → Watch an ad | +1 hint |
| Lives (tap during play) | +1 life |
| Game over (lives) | +2 lives |
| Time Attack time's up (once per puzzle) | +60 s |
| Win screen bonus (once per win) | +2 hints |
- **Remove Ads** (`remove_ads`): every reward above is granted without an ad, and the
  optional ad buttons (Home free hint, win bonus) are hidden.
- **Premium** (`premium`): includes Remove Ads, plus the Coral, Violet and Amber
  themes and the advanced statistics section.

## Current provider: DEMO

The shipped build uses a local demo provider so every flow is playable offline:

- The rewarded ad is a full-screen "Sponsored · Demo ad" card with a 5 s countdown.
  Closing it early gives no reward.
- The interstitial is the same card with a 3 s countdown.
- A purchase shows a confirm dialog saying no money is charged, then grants the item
  locally.

## Going live

1. **Ads:** add an AdMob plugin for Godot 4 Android (for example the
   `godot-admob-plugin` / Poing Studios AdMob, MIT licensed). Enable it in the Android
   export (Gradle build), add your AdMob App ID, and replace
   `_show_rewarded_provider` and `_show_interstitial_provider` with the plugin's
   load/show calls. Keep the callback signatures:
   `cb.call(rewarded: bool)` and `cb.call()`.
2. **Billing:** add the official `GodotGooglePlayBilling` plugin (MIT). Create in-app
   products `remove_ads` and `premium` in Play Console. Replace `_purchase_provider`
   with `purchase()`, then acknowledge the purchase and call `cb.call(true)`. Implement
   `restore_purchases()` with `queryPurchases()`.
3. Add the `INTERNET` permission to the export preset (it's off now because the game
   is fully offline), plus the AdMob `<meta-data>` the plugin documents.
4. Update the Play Store data-safety form for ads and purchases, and remove the
   "Demo build" note at the bottom of the Store screen.
