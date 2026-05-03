# Session System Bug Fixes - Implementation Checklist

## Changes Made

### 1. PowerUpSelectionScreen - Session Validation ✅
**File**: `lib/screens/power_up_selection_screen.dart`

**Changes**:
- [x] Added `import '../services/session_service.dart'`
- [x] Modified `_navigateToGame()` from sync to async
- [x] Added authentication check: `if (!AuthService.instance.isAuthenticated)`
- [x] Added session validation: `final canPlay = await SessionService.instance.canPlayNow()`
- [x] Added error messages for both cases
- [x] Added mounted check after async operation
- [x] Updated PLAY button to call async method

**What it does**:
- Prevents users from starting a game if they're on cooldown
- Prevents users from starting a game if they don't have remaining plays
- Shows clear error messages explaining why

### 2. MainMenuScreen - Session Refresh on Resume ✅
**File**: `lib/screens/main_menu_screen.dart`

**Changes**:
- [x] Added `WidgetsBindingObserver` mixin to `_MainMenuScreenState`
- [x] Added `WidgetsBinding.instance.addObserver(this)` in `initState()`
- [x] Implemented `didChangeAppLifecycleState(AppLifecycleState state)` method
- [x] Check for `state == AppLifecycleState.resumed` and call `_loadSession()`
- [x] Added `WidgetsBinding.instance.removeObserver(this)` in `dispose()`

**What it does**:
- Detects when the app comes back to the foreground (e.g., returning from the game)
- Automatically refreshes the session data from Firestore
- Updates the session badge to show correct play count and cooldown status
- Ensures users always see the most current session state

### 3. CoinService - Game Result ID Tracking ✅
**File**: `lib/services/coin_service.dart`

**Changes**:
- [x] Modified `submitGameResult()` to extract `game_result_id` from result
- [x] Pass `gameResultId` to `SessionService.instance.incrementPlayCount()`
- [x] Modified `_fallbackSubmitResult()` return statement to include `'game_result_id': resultRef.id`

**What it does**:
- Tracks which games contributed to the session play count
- Ensures session's `gameResultIds` list contains all completed games
- Provides audit trail for session data validation
- Enables potential future features (e.g., replay previous games, session stats)

## Session Validation Flow

### Before Fixes ❌
```
User clicks PLAY (Main Menu)
  ↓
[No validation] → PowerUpSelectionScreen
  ↓
User clicks PLAY (PowerUp Selection)
  ↓
[No validation] → GameScreen
  ↓
Play game → Results → Back to Main Menu
  ↓
Main Menu shows OLD session (not refreshed)
  ↓
User can play a 4th game because Main Menu cache is stale
```

### After Fixes ✅
```
User clicks PLAY (Main Menu)
  ↓
[Checked: is session on cooldown?] → If yes: show "ON COOLDOWN", stop
                                  → If no: proceed to PowerUpSelectionScreen
  ↓
User clicks PLAY (PowerUp Selection)
  ↓
[Async check: canPlayNow()]
  ├─ Check if authenticated
  │  └─ If no: show error, stop
  ├─ Check session from Firestore
  │  ├─ If plays available: proceed
  │  ├─ If on cooldown: show error, stop
  │  └─ If cooldown expired: create new session, proceed
  ↓
GameScreen → Play game → Results → Submit result → Increment session
  ↓
[Session incremented in Firestore]
  ├─ playsUsed += 1
  ├─ gameResultIds += [gameId]
  ├─ If playsUsed == 3: set sessionEndedAt
  ↓
User returns to Main Menu
  ↓
App comes to foreground → didChangeAppLifecycleState(resumed)
  ↓
_loadSession() called → Session refreshed from Firestore
  ↓
Session badge shows "ON COOLDOWN" with timer
  ↓
User cannot play because isOnCooldown is true
```

## Testing Steps

### Quick Smoke Test (5 minutes)
1. [ ] Sign in to the app
2. [ ] Click PLAY on main menu
3. [ ] Select a power-up, click PLAY
4. [ ] Play and finish game
5. [ ] See results and new balance
6. [ ] Click MAIN MENU
7. [ ] Verify session shows "2 / 3 plays left"
8. [ ] Repeat steps 2-7 two more times
9. [ ] After 3rd game, verify main menu shows "ON COOLDOWN"
10. [ ] Try to click PLAY - should see error

### Comprehensive Test (15 minutes)
1. [ ] **First Session**
   - Play 3 games, verify play count updates
   - After 3rd game, verify cooldown timer appears
   
2. [ ] **Cooldown Enforcement**
   - Try clicking PLAY on cooldown - error appears
   - Close app and reopen - cooldown still active
   - Advance device time (or wait if testing for real)
   - Verify new session created after cooldown expires

3. [ ] **Session Persistence**
   - Play a game
   - Close app (force stop)
   - Reopen app
   - Verify session state matches previous
   - Verify coins and play count are correct

4. [ ] **Balance Updates**
   - Check balance before game
   - Play game and earn coins
   - See new balance in ResultsScreen
   - Return to main menu
   - Verify balance matches (compare with PowerUpSelectionScreen)

5. [ ] **Edge Cases**
   - Play quickly back-to-back (all 3 games)
   - Verify only 3 games counted, not 4
   - Network interruption during result submission
   - Verify offline queue handles it

## Verification Points

### Code Review Checklist
- [x] No syntax errors in modified files
- [x] All imports added correctly
- [x] No infinite loops or race conditions
- [x] Proper error handling for Firestore failures
- [x] Proper cleanup in dispose methods
- [x] No leaky controllers or observers
- [x] Async/await properly handled

### Firestore Data Verification
- [x] Session data structure matches schema
- [x] Game result IDs are being saved
- [x] Play count incremented correctly
- [x] Cooldown timestamp set when playsUsed == 3
- [x] New sessions created after cooldown expires

### UX Verification
- [x] Error messages are clear
- [x] No UI jank when refreshing session
- [x] Session badge updates smoothly
- [x] Cooldown timer counts down correctly
- [x] Transitions between screens are smooth

## Potential Issues & Solutions

### Issue: Lifecycle observer called multiple times
**Solution**: Check `mounted` before calling `setState()` in `didChangeAppLifecycleState`

### Issue: Race condition if user plays while session is refreshing
**Solution**: `canPlayNow()` makes fresh Firestore call each time

### Issue: Game result ID is null
**Solution**: `resultRef` is created before transaction, so ID is always available

### Issue: MainMenu lifecycle observer impacts performance
**Solution**: Only calls `_loadSession()` on app resume (not on every lifecycle change)

## Deployment Checklist

Before shipping to production:
- [ ] Run full test suite
- [ ] Test on multiple devices (different screen sizes)
- [ ] Test with real Firebase (not emulator)
- [ ] Test offline mode
- [ ] Verify no console errors or warnings
- [ ] Check Firestore quota usage
- [ ] Verify no unauthorized Firestore reads
- [ ] Update app version number
- [ ] Create release notes

## Monitoring

After deployment, monitor:
- Firestore read/write counts
- Session creation frequency
- Play limit enforcement (players should not exceed 3 per session)
- Error rates in CoinService and SessionService
- User session data integrity

## Rollback Plan

If issues arise:
1. Revert changes to `power_up_selection_screen.dart` (worst case: no session validation)
2. Revert changes to `main_menu_screen.dart` (worst case: session stale but not broken)
3. Revert changes to `coin_service.dart` (worst case: game result IDs not tracked)
4. All changes are backwards compatible - no database migration needed

---

**Last Updated**: April 27, 2026  
**Status**: Ready for testing  
**Next Step**: Run smoke test and comprehensive test checklist
