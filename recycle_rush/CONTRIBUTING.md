# Contributing to Recycle Rush

Thank you for your interest in contributing to Recycle Rush! This guide will help you get started.

## Code of Conduct

Please be respectful and inclusive. We welcome contributors of all experience levels.

## Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork**: `git clone https://github.com/yourusername/recycle-rush.git`
3. **Create a feature branch**: `git checkout -b feature/your-feature-name`
4. **Follow setup instructions** in SETUP.md

## Development Guidelines

### Code Style
- Follow Dart style guide: https://dart.dev/guides/language/effective-dart/style
- Use `dart format` to format code: `dart format lib/`
- Use `flutter analyze` to check for issues

### Commit Messages
- Use clear, descriptive commit messages
- Format: `type: description` (e.g., `fix: resolve null pointer in WasteItem`)
- Types: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`

### Pull Requests
- Write a clear title describing the change
- Include detailed description of what changed and why
- Link related issues with "Fixes #123"
- Ensure all tests pass
- Keep PR scope focused (one feature/fix per PR)

### Testing
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

### Code Review
- Be open to feedback
- Test changes thoroughly before submitting
- Update documentation if needed

## Project Structure

```
lib/
├── config/           # Configuration files
├── game/             # Game engine and logic
├── models/           # Data models
├── screens/          # UI screens
├── services/         # Business logic and API calls
└── widgets/          # Reusable UI components
```

## Development Commands

```bash
# Hot reload during development
flutter run --hot

# Run with profiling
flutter run --profile

# Build for release
flutter build apk --release

# Check for issues
flutter analyze
flutter test
dart format lib/
```

## Reporting Issues

When reporting bugs, include:
- Clear title and description
- Steps to reproduce
- Expected behavior
- Actual behavior
- Device and Flutter version info (`flutter doctor`)
- Error messages or logs

## Feature Requests

Describe:
- What you want to add
- Why it would be useful
- How it should work
- Any alternative solutions

## License

By contributing, you agree your code will be licensed under the same license as the project.

## Questions?

- Open an issue for discussion
- Review existing issues and PRs
- Check documentation in the repo

Thank you for contributing! 🚀
