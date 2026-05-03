# Changelog

All notable changes to Recycle Rush will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-04-11

### Added
- Initial release of Recycle Rush game
- 4-bin waste sorting gameplay with drag-and-drop mechanics
- Flame 2D game engine integration
- Neon UI with pastel colors and animations
- Supabase backend integration for authentication and data storage
- Google OAuth authentication
- Anonymous sign-in support
- VRcoin reward system with server-side validation
- Offline queue system for game results
- Shop functionality with item purchases
- Inventory system for purchased items
- Combo multiplier system for consecutive correct sorts
- Escalating difficulty based on score
- Audio system with background music and sound effects
- User profile management
- Leaderboard data structure (display pending)
- Complete project documentation and setup guides
- Security improvements with environment-based configuration

### Fixed
- Security issue: Moved hardcoded Supabase credentials to environment variables
- Lint warnings and code quality issues

### Known Issues
- Audio file loading may fail silently on some devices (gracefully handled)
- Anonymous user data may clear after 30 days of Supabase inactivity
- Offline sync requires active internet connection

## Planned Features (v0.2.0+)

- [ ] Multiplayer leaderboards with rankings
- [ ] Daily challenges with bonus rewards
- [ ] Power-ups and special items (x2 scores, invulnerability, etc.)
- [ ] Sound and music volume controls
- [ ] Dark mode support
- [ ] Accessibility features (screen readers, larger buttons)
- [ ] Seasonal events and themed bins
- [ ] Tutorial/onboarding flow
- [ ] Achievement system
- [ ] Custom player profiles/avatars
- [ ] Clan/team competitions
- [ ] Battle pass system

---

For detailed setup and contribution information, see:
- [README.md](README.md) - Project overview
- [SETUP.md](SETUP.md) - Installation guide
- [CONTRIBUTING.md](CONTRIBUTING.md) - Contribution guidelines
