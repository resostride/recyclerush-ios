import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/eco_colors.dart';
import '../game/managers/audio_manager.dart';
import '../models/subscription_status.dart';
import '../services/auth_service.dart';
import '../services/leaderboard_service.dart';
import '../services/offline_queue.dart';
import '../services/subscription_service.dart';
import 'first_launch_login_screen.dart';
import 'subscription_screen.dart';

/// Settings screen with audio controls.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.isAuthenticatedOverride,
    this.onSignOut,
    this.signOutDestinationBuilder,
    this.enablePremiumLoading = true,
    this.enableHaptics = true,
  });

  final bool? isAuthenticatedOverride;
  final Future<void> Function()? onSignOut;
  final WidgetBuilder? signOutDestinationBuilder;
  final bool enablePremiumLoading;
  final bool enableHaptics;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _musicEnabled;
  late bool _sfxEnabled;

  // ── Subscription state (additive — does not affect existing audio settings) ──
  SubscriptionStatus? _premiumStatus;
  
  final TextEditingController _nameController = TextEditingController();
  bool _isUpdatingName = false;
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    final audio = AudioManager();
    _musicEnabled = audio.musicEnabled;
    _sfxEnabled = audio.sfxEnabled;
    if (widget.enablePremiumLoading) {
      _loadPremiumStatus();
    }
  }

  bool get _isAuthenticated =>
      widget.isAuthenticatedOverride ?? AuthService.instance.isAuthenticated;

  Future<void> _loadPremiumStatus() async {
    if (!_isAuthenticated) return;
    _nameController.text = AuthService.instance.currentUser?.displayName ?? '';
    final status = await SubscriptionService.instance.getStatus();
    if (mounted) setState(() => _premiumStatus = status);
  }

  Future<void> _updateDisplayName() async {
    final newName = _nameController.text.trim();
    
    // Validation
    if (newName.isEmpty) return;
    
    if (newName.length < 3 || newName.length > 12) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name must be between 3 and 12 characters'),
          backgroundColor: EC.heartRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final nameRegex = RegExp(r'^[a-zA-Z0-9 ]+$');
    if (!nameRegex.hasMatch(newName)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name can only contain letters, numbers, and spaces'),
          backgroundColor: EC.heartRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (newName == AuthService.instance.currentUser?.displayName) return;

    setState(() => _isUpdatingName = true);
    try {
      await AuthService.instance.currentUser?.updateDisplayName(newName);
      await LeaderboardService.instance.updateDisplayNameOnLeaderboards(newName);
      
      // Haptic feedback on success
      await HapticFeedback.mediumImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: EC.leafGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: EC.heartRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingName = false);
    }
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;

    setState(() => _isSigningOut = true);

    try {
      if (widget.enableHaptics) {
        await HapticFeedback.mediumImpact();
      }
      if (widget.onSignOut != null) {
        await widget.onSignOut!.call();
      } else {
        await AuthService.instance.signOutAndClearLocalState();
        await OfflineQueue.clear();
        await LeaderboardService.instance.clearLocalCache();
      }

      if (!mounted) return;

      final destination =
          widget.signOutDestinationBuilder?.call(context) ??
          const FirstLaunchLoginScreen();

      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (ctx, a, b) => destination,
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (ctx, a, b, child) =>
              FadeTransition(opacity: a, child: child),
        ),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign out failed: $e'),
            backgroundColor: EC.heartRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  void _openSubscriptionScreen() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, a, b) => const SubscriptionScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (ctx, a, b, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: EC.forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'SETTINGS',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 32),

              // Audio settings section
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: EC.leafGreen.withValues(alpha: 0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: EC.leafGreen.withValues(alpha: 0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section title
                    Row(
                      children: [
                        const Text(
                          '🔊',
                          style: TextStyle(fontSize: 28),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Audio',
                          style: TextStyle(
                            color: EC.forestGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Music toggle
                    _buildToggleTile(
                      icon: '🎵',
                      label: 'Background Music',
                      value: _musicEnabled,
                      onChanged: (newValue) {
                        setState(() => _musicEnabled = newValue);
                        AudioManager().toggleMusic();
                      },
                    ),
                    const SizedBox(height: 16),

                    // SFX toggle
                    _buildToggleTile(
                      icon: '🔔',
                      label: 'Sound Effects',
                      value: _sfxEnabled,
                      onChanged: (newValue) {
                        setState(() => _sfxEnabled = newValue);
                        AudioManager().toggleSfx();
                        // Play a sound to confirm SFX is on
                        if (newValue) {
                          AudioManager().playUiClick();
                        }
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Profile / Name section
              if (_isAuthenticated)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: EC.skyBlue.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: EC.skyBlue.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('👤', style: TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Text(
                            'Profile',
                            style: TextStyle(
                              color: EC.forestGreen,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Display Name',
                          labelStyle: const TextStyle(color: EC.textMed),
                          hintText: 'Enter your name',
                          prefixIcon: const Icon(Icons.person_outline, color: EC.leafGreen),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: EC.leafGreen),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: EC.forestGreen, width: 2),
                          ),
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isUpdatingName ? null : _updateDisplayName,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EC.forestGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isUpdatingName
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : const Text(
                                  'SAVE CHANGES',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_isAuthenticated) ...[
                const SizedBox(height: 24),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: EC.sandBeige,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: EC.sandBeige.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🚪', style: TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Text(
                            'Account',
                            style: TextStyle(
                              color: EC.forestGreen,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'You can sign in again later to restore your progress sync.',
                        style: TextStyle(
                          color: EC.textMed,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: const ValueKey('signOutButton'),
                          onPressed: _isSigningOut ? null : _signOut,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: EC.heartRed,
                            disabledBackgroundColor: EC.cardBg,
                            disabledForegroundColor:
                                EC.heartRed.withValues(alpha: 0.55),
                            side: BorderSide(
                              color: EC.heartRed.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: _isSigningOut
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      EC.heartRed,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.logout_rounded),
                          label: Text(
                            _isSigningOut ? 'Signing Out...' : 'SIGN OUT',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // Game info section
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: EC.skyBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: EC.skyBlue.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'ℹ️',
                          style: TextStyle(fontSize: 28),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'About',
                          style: TextStyle(
                            color: EC.forestGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Recycle Rush v1.0.0',
                      style: TextStyle(
                        color: EC.textDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sort waste, save the world! 🌍\n\nPart of the VRcoin Ecosystem',
                      style: TextStyle(
                        color: EC.textMed,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // ── Subscription section (additive) ──────────────────────────
              _buildSubscriptionSection(),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ── Subscription section ──────────────────────────────────────────────────

  Widget _buildSubscriptionSection() {
    final isPremium = _premiumStatus?.isPremium ?? false;
    final expiresAt = _premiumStatus?.premiumExpiresAt;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isPremium
            ? EC.forestGreen.withValues(alpha: 0.06)
            : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPremium
              ? EC.leafGreen.withValues(alpha: 0.4)
              : EC.sandBeige,
          width: isPremium ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: EC.leafGreen.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Row(
            children: [
              Text(
                isPremium ? '⭐' : '🌿',
                style: const TextStyle(fontSize: 28),
              ),
              const SizedBox(width: 12),
              Text(
                'Subscription',
                style: TextStyle(
                  color: EC.forestGreen,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: EC.grassLight.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EC.grassLight.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  isPremium
                      ? Icons.verified_rounded
                      : Icons.workspace_premium_outlined,
                  color: isPremium ? EC.leafGreen : EC.textMed,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPremium ? 'Premium Active' : 'Free Plan',
                        style: TextStyle(
                          color: EC.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (isPremium && expiresAt != null)
                        Text(
                          'Renews ${_formatDate(expiresAt)}',
                          style: const TextStyle(
                            color: EC.textMed,
                            fontSize: 12,
                          ),
                        )
                      else if (!isPremium)
                        const Text(
                          'Ads shown during gameplay',
                          style: TextStyle(color: EC.textMed, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Manage / Upgrade CTA
          GestureDetector(
            onTap: _openSubscriptionScreen,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isPremium
                    ? EC.forestGreen.withValues(alpha: 0.1)
                    : EC.sunYellow.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isPremium
                      ? EC.leafGreen.withValues(alpha: 0.4)
                      : EC.coinGold.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPremium
                        ? Icons.settings_rounded
                        : Icons.star_rounded,
                    color: isPremium ? EC.leafGreen : EC.coinGold,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isPremium
                        ? 'Manage My Subscription'
                        : 'Upgrade to Premium',
                    style: TextStyle(
                      color: isPremium ? EC.forestGreen : EC.earthBrown,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right,
                    color: EC.textLight,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  Widget _buildToggleTile({
    required String icon,
    required String label,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: EC.grassLight.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: EC.grassLight.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: EC.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: EC.leafGreen,
            activeTrackColor: EC.leafGreen.withValues(alpha: 0.3),
            inactiveThumbColor: EC.textMed,
            inactiveTrackColor: EC.textMed.withValues(alpha: 0.2),
          ),
        ],
      ),
    );
  }
}
