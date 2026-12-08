# Monetization

All monetization goes through `autoload/monetization.gd`. Screens only call its public API:

| API | Used by |
|---|---|
| `hints()`, `use_hint()`, `add_hints(n)` | Hint button, achievements, streak rewards |
| `request_rewarded_hint(cb)` | Hint button when out of hints, Store |
| `_show_rewarded_provider(cb)` | Second chance after game over |
| `note_game_finished()` / `maybe_interstitial(cb)` | Completion screen → New game / Home |
| `purchase(id, cb)`, `owns(id)`, `restore_purchases()` | Store, premium themes, advanced stats |
| `set_game_active(bool)` | Game screen: blocks every ad while a puzzle is in progress |

## Rules built in

- **No ad ever interrupts an active puzzle.** `maybe_interstitial` returns immediately
  while a game is active. It only runs on the transition after a finished game.
- Interstitials run at most once every 3 finished games, at least 3 minutes apart.
- Rewarded ads are always the player's choice: a "Watch ad" button behind a confirm dialog.
- **Remove Ads** (`remove_ads`): no interstitials, and rewarded hints are granted
  without an ad.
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
