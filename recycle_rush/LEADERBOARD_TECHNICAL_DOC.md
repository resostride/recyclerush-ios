# Recycle Rush: Leaderboard Technical Documentation

This document outlines the architecture, reliability mechanisms, and premium features of the Recycle Rush Leaderboard system.

---

## 1. Architecture Overview

The system is built on a decoupled architecture separating data submission, fetching, and display.

*   **Models:** `LeaderboardEntry` (Display data), `GameStats` (Submission data).
*   **Services:**
    *   `LeaderboardService`: Handles fetching, caching (RAM/Disk), and rank calculation.
    *   `CoinService`: Handles idempotent score submission.
    *   `OfflineQueue`: Manages background synchronization for offline play.
*   **Screens:** `LeaderboardScreen` (Main UI), `SettingsScreen` (Profile sync).

---

## 2. Reliability & Idempotency

To prevent duplicate scores and ensure data integrity, the system uses a multi-layered submission flow:

### Idempotent Submission
*   **`runId`**: Every game session generates a unique UUID (`runId`). This ID is persisted in the game's final state.
*   **`submitGameResultOnce`**: The `CoinService` maintains an in-memory registry of `runId`s currently "in-flight" or "completed." If the same `runId` is submitted twice (e.g., from both the GameOver overlay and the Results screen), the second call is silently ignored.

### Background & Offline Resilience
*   **Eager Submission**: Scores are submitted in the background as soon as the `GameOverOverlay` is initialized, minimizing data loss if the user exits the app.
*   **Offline Queue**: If a submission fails (no network), the result is stored locally.
*   **Deduplication**: The `OfflineQueue` checks for duplicate `runId`s before enqueuing to prevent redundant sync attempts.
*   **Automatic Flush**: The queue is flushed automatically on app startup and whenever the user enters the Main Menu.

---

## 3. Performance & Caching

The leaderboard is optimized for speed and low Firestore read costs.

*   **In-Memory Cache**: `LeaderboardService` caches the Top 10 for 5 minutes. Mode switching (Classic vs. Hardcore) is instantaneous after the first load.
*   **Persistent Disk Cache**: The Top 10 results are saved to `SharedPreferences`. If the network is unavailable, the app displays the "Last Updated" results with an **"Offline Mode"** badge.
*   **Efficient Rank Calculation**: Personal ranks are calculated using Firestore's `.count()` aggregation, which is significantly cheaper and faster than fetching the full collection.

---

## 4. Visual Features & UX

The system includes "AAA" game polish to drive player engagement.

### Identity & Recognition
*   **User Avatars**: Generated colorful avatars with player initials based on their `uid`.
*   **"YOU" Highlighting**: The user's row is highlighted with a green glow and custom label.
*   **Personal Rank Footer**: A sticky footer shows the user's best score and rank if they are outside the Top 10.
*   **Trophies**: Custom icons for Gold (1st), Silver (2nd), and Bronze (3rd) positions.

### Motion & Tactile Feedback
*   **Staggered Animations**: Leaderboard items slide up and fade in sequentially (index-based delay).
*   **Skeletal UI**: Custom structural loaders provide visual feedback during data fetching.
*   **Haptic Feedback**: Light haptic impacts on mode switching and pull-to-refresh; medium impact on successful profile updates.
*   **Confetti Celebration**: An eco-themed particle system triggers automatically for Top 3 players.

---

## 5. Data Consistency (Name Sync)

Leaderboard entries store a snapshot of the `display_name`. To prevent stale names:
*   **Global Sync**: When a user updates their name in `SettingsScreen`, a Firestore `WriteBatch` is executed.
*   **Scope**: This batch updates the user's name across all leaderboard collections (`classic`, `timed`, `hardcore`) simultaneously.

---

## 6. Firestore Configuration

### Data Structure
*   `leaderboards/{mode}/entries/{uid}`
*   Fields: `display_name`, `best_score`, `updated_at`.

### Indexes
A composite index is required for correct sorting and tie-breaking:
*   **Collection Group**: `entries`
*   **Fields**: `best_score (DESC)`, `updated_at (ASC)`

### Tie-Breaking Rule
*   **First-to-Score**: If two players have the same score, the player who reached it first ranks higher (`updated_at ASC`).
*   **Visual Logic**: Tied scores are marked with an equals sign (e.g., `1=`).

---

*Documentation Version: 1.1 | Last Updated: 2026-04-27*
