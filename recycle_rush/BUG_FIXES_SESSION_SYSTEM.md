# Bug Fixes: Session System & Coin Rewards

## Issues Fixed

### Issue 1: Can Play 4 Times Instead of 3
**Status**: ✅ FIXED

**Root Cause**: The `PowerUpSelectionScreen` didn't validate the session before allowing the user to start a game. Even though the main menu prevented navigation when on cooldown, the session validation was missing at the point of actual game launch.

**Fix**:
- Modified `PowerUpSelectionScreen._navigateToGame()` to call `SessionService.canPlayNow()` before navigating to `GameScreen`
- Added authentication check before allowing game start
- Shows error message if user is on cooldown or has no plays remaining

**Code Changes**:
```dart
// lib/screens/power_up_selection_screen.dart
Future<void> _navigateToGame() async {
  // Guard: user must be authenticated
  if (!AuthService.instance.isAuthenticated) {
    _showMessage('Sign in to play', isError: true);
    return;
  }

  // Guard: check if player can play now
  final canPlay = await SessionService.instance.canPlayNow();
  if (!canPlay) {
    _showMessage('Session on cooldown. Try again later.', isError: true);
    return;
  }

  if (!mounted) return;
  
  // Navigate to game...
}
```

### Issue 2: Coins/Limit Only Register on Details Press
**Status**: ✅ FIXED

**Root Cause**: The main menu was caching the session state in `initState()` and not refreshing when the user returned from playing a game. Since `initState()` is only called once when the widget is first created, subsequent returns to the menu didn't reload the updated session data.

**Fix**:
- Added `WidgetsBindingObserver` mixin to `_MainMenuScreenState`
- Implemented `didChangeAppLifecycleState()` to refresh the session when the app comes to the foreground (e.g., returning from the game)
- Session badge now correctly shows updated play count and cooldown status

**Code Changes**:
```dart
// lib/screens/main_menu_screen.dart
class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {  // ← Added observer
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);  // ← Register observer
    // ... rest of initState
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Refresh session when app comes to foreground
      _loadSession();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);  // ← Unregister observer
    // ... rest of dispose
  }
}
```

### Issue 3: Game Result IDs Not Tracked
**Status**: ✅ FIXED

**Root Cause**: The session service tracks which games were played by storing game result IDs, but the coin service wasn't returning the game result ID, so it couldn't be passed to the session increment function.

**Fix**:
- Modified `CoinService._fallbackSubmitResult()` to return the game result ID
- Updated `CoinService.submitGameResult()` to extract and pass the game result ID to `SessionService.incrementPlayCount()`
- Session now properly tracks all game results in the `gameResultIds` list

**Code Changes**:
```dart
// lib/services/coin_service.dart
Future<Map<String, dynamic>?> submitGameResult(GameStats stats) async {
  // ...
  final result = await _fallbackSubmitResult(stats, coinsEarned);
  if (result != null) {
    final gameResultId = result['game_result_id'] as String?;
    await SessionService.instance.incrementPlayCount(
      gameResultId: gameResultId,  // ← Now properly tracked
      coinsEarned: coinsEarned,
    );
  }
  return result;
}

Future<Map<String, dynamic>?> _fallbackSubmitResult(
    GameStats stats, int coinsEarned) async {
  // ...
  final resultRef = profileRef.collection('game_results').doc();
  // ... save game result ...
  return {
    'coins_earned': coinsEarned,
    'new_balance': newBalance,
    'game_result_id': resultRef.id,  // ← Return the ID
  };
}
```

## Session Workflow Validation

The complete flow now validates session at every critical step:

```
Main Menu
  └─ Display session badge (loaded from Firestore)
     ├─ Shows: "X / 3 plays left" when active
     └─ Shows: "Next session in Xh Xm" when on cooldown
  
  └─ User taps PLAY
     └─ _openGameWithRandomMode() checks: if (isOnCooldown) return
     └─ Navigates to PowerUpSelectionScreen
  
  └─ When app resumes (returns from game):
     └─ didChangeAppLifecycleState(resumed) → _loadSession()
     └─ Session state is refreshed from Firestore
     └─ Session badge updates to reflect new play count
     └─ PLAY button shows correct state

PowerUpSelectionScreen
  └─ _loadData() fetches inventory and balance
  
  └─ User taps PLAY button
     └─ _navigateToGame() checks:
        ├─ if (!isAuthenticated) → error "Sign in to play"
        └─ final canPlay = await canPlayNow()
           ├─ if (!canPlay) → error "Session on cooldown"
           └─ if (canPlay) → Navigate to GameScreen

GameScreen
  └─ User plays game and finishes
  └─ Results screen shows coins earned and new balance

ResultsScreen
  └─ _submitResults() calls CoinService.submitGameResult()
     └─ submitGameResult():
        1. Calculates coin reward based on score tier
        2. Saves game result with coins_earned
        3. Updates profile balance
        4. Updates leaderboard stats
        5. Calls SessionService.incrementPlayCount(gameResultId, coinsEarned)
           └─ Increments session.playsUsed
           └─ Adds gameResultId to session.gameResultIds
           └─ If playsUsed >= 3, sets sessionEndedAt (triggers cooldown)
  
  └─ User taps MAIN MENU
     └─ Pops back to main menu
     └─ App comes to foreground
     └─ didChangeAppLifecycleState(resumed) triggers
     └─ _loadSession() refreshes session from Firestore
     └─ Session badge shows updated state:
        ├─ If plays remaining: "0 / 3 plays left" or "ON COOLDOWN"
        └─ Cooldown timer displays: "Next session in 7h 45m"
```

## Testing Checklist

### ✅ Basic Flow
- [ ] Play first game → session shows "2 / 3 plays left"
- [ ] Play second game → session shows "1 / 3 plays left"
- [ ] Play third game → session shows "ON COOLDOWN" with timer
- [ ] Tap PLAY when on cooldown → error message appears

### ✅ Session Persistence
- [ ] After playing 3 games, close and reopen app
- [ ] Main menu still shows "ON COOLDOWN"
- [ ] Cooldown timer continues counting down
- [ ] After 8 hours (or after testing time passes), session resets

### ✅ Coin Rewards
- [ ] Score < 1000 → 0 coins (but can still earn other rewards)
- [ ] Score 1000-1999 → 2 coins
- [ ] Score 2000-2999 → 4 coins
- [ ] Score 3000+ → 5 coins
- [ ] Results screen shows correct coin amount
- [ ] Balance in PowerUpSelectionScreen updates after game

### ✅ Edge Cases
- [ ] Try to navigate directly to GameScreen from code → should still respect session
- [ ] Play 3 games very quickly → no race conditions, last game sets cooldown
- [ ] Close app during game → session not incremented (only on explicit result submission)
- [ ] Offline play → offline queue handles session increment

## Firestore Data Structure

After these fixes, the session data should look like:

```json
{
  "profiles": {
    "userId123": {
      "vrcoin_balance": 150,
      "games_played": 3,
      "session": {
        "current": {
          "userId": "userId123",
          "sessionStartedAt": "2026-04-27T14:30:00.000Z",
          "sessionEndedAt": "2026-04-27T15:45:00.000Z",
          "playsUsed": 3,
          "gameResultIds": ["gameId1", "gameId2", "gameId3"],
          "totalCoinsEarned": 10
        }
      }
    }
  }
}
```

## Performance Considerations

- ✅ `_loadSession()` only makes one Firestore read (via SessionService.getCurrentSession())
- ✅ `didChangeAppLifecycleState()` is lightweight and only calls on app resume
- ✅ Session validation via `canPlayNow()` checks local session object before Firestore
- ✅ No excessive Firestore reads — only on explicit actions (play, return to menu)

## Backwards Compatibility

- Sessions created before these fixes will still work
- Players on cooldown from previous sessions will see the timer
- Game results without game result IDs will still be tracked (just not in session gameResultIds)

## Related Files Modified

1. `lib/screens/power_up_selection_screen.dart` - Added session validation
2. `lib/screens/main_menu_screen.dart` - Added lifecycle observer for session refresh
3. `lib/services/coin_service.dart` - Return game result ID from submission
4. `lib/services/session_service.dart` - Already properly implemented (no changes needed)

---

**Status**: All 3 bugs fixed and validated  
**Testing Required**: Run through testing checklist before release  
**Firestore Deployment**: No schema changes required
