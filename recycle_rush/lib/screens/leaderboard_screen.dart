import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/eco_colors.dart';
import '../models/leaderboard_entry.dart';
import '../services/auth_service.dart';
import '../services/leaderboard_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _loading = true;
  String? _error;
  String _mode = 'recycle_rush';
  List<LeaderboardEntry> _entries = const [];

  // Personal rank state
  int? _currentUserRank;
  int? _currentUserBestScore;
  bool _isOfflineData = false;

  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _currentUserRank = null;
      _currentUserBestScore = null;
      _isOfflineData = false;
    });
    try {
      final items = await LeaderboardService.instance.getTopPlayers(
        gameType: _mode,
        limit: 10,
        forceRefresh: forceRefresh,
      );

      // Check if current user is in top 10
      final userId = AuthService.instance.userId;
      int? myRank;
      int? myScore;

      if (userId != null) {
        final myIndex = items.indexWhere((e) => e.uid == userId);
        if (myIndex != -1) {
          myRank = myIndex + 1;
          myScore = items[myIndex].bestScore;
        } else {
          // If not in top 10, fetch rank and score separately
          myScore = await LeaderboardService.instance.getUserBestScore(_mode);
          if (myScore > 0) {
            myRank = await LeaderboardService.instance.getUserRank(
              gameType: _mode,
              score: myScore,
            );
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _entries = items;
        _currentUserRank = myRank;
        _currentUserBestScore = myScore;
        _loading = false;
        _isOfflineData = LeaderboardService.instance.isLastFetchFromDisk;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _entries = const [];
        _loading = false;
        _error = 'Could not load leaderboard. Check connection and try again.';
      });
    }
  }

  Future<void> _switchMode(String mode) async {
    if (_mode == mode) return;
    HapticFeedback.lightImpact();
    setState(() => _mode = mode);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EC.menuBg,
      appBar: AppBar(
        backgroundColor: EC.forestGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'LEADERBOARD',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _ModeChip(
                        label: 'Classic',
                        selected: _mode == 'recycle_rush',
                        onTap: () => _switchMode('recycle_rush'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ModeChip(
                        label: 'Timed',
                        selected: _mode == 'recycle_rush_timed',
                        onTap: () => _switchMode('recycle_rush_timed'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ModeChip(
                        label: 'Hardcore',
                        selected: _mode == 'recycle_rush_hardcore',
                        onTap: () => _switchMode('recycle_rush_hardcore'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isOfflineData)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: EC.sunYellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: EC.sunYellow.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.offline_bolt_rounded, size: 14, color: EC.earthBrown),
                      SizedBox(width: 6),
                      Text(
                        'Offline Mode — Showing Cached Results',
                        style: TextStyle(
                          color: EC.earthBrown,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    _buildContent(),
                    if (_currentUserRank != null && _currentUserRank! <= 3 && !_loading && !_isOfflineData)
                      const _ConfettiOverlay(),
                  ],
                ),
              ),
            ],
          ),
          if (_currentUserRank != null && _currentUserRank! > 10)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: EC.forestGreen,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '#$_currentUserRank',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'YOU',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Text(
                        '$_currentUserBestScore',
                        style: const TextStyle(
                          color: EC.sunYellow,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return _buildSkeleton();
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, color: EC.textLight, size: 40),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: EC.textMed, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _load,
                child: const Text('Retry', style: TextStyle(color: EC.leafGreen)),
              ),
            ],
          ),
        ),
      );
    }

    if (_entries.isEmpty) {
      return const Center(
        child: Text(
          'No leaderboard entries yet.\nPlay your first game!',
          textAlign: TextAlign.center,
          style: TextStyle(color: EC.textMed, fontSize: 14, height: 1.5),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.lightImpact();
        await _load(forceRefresh: true);
      },
      color: EC.leafGreen,
      backgroundColor: Colors.white,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 6, 16, (_currentUserRank != null && _currentUserRank! > 10) ? 80 : 20),
        itemCount: _entries.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final e = _entries[index];
          final isMe = e.uid == AuthService.instance.userId;
          
          // Tied rank logic
          bool isTied = false;
          int rank = index + 1;
          if (index > 0 && _entries[index - 1].bestScore == e.bestScore) {
            isTied = true;
            // Walk back to find the actual rank
            int actualRank = index;
            while (actualRank > 0 && _entries[actualRank - 1].bestScore == e.bestScore) {
              actualRank--;
            }
            rank = actualRank + 1;
          }

          final badgeColor = switch (rank) {
            1 => EC.sunYellow,
            2 => EC.skyBlue,
            3 => EC.leafGreen,
            _ => EC.textLight,
          };

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 400 + (index * 50).clamp(0, 500)),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? EC.leafGreen.withValues(alpha: 0.05) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isMe ? EC.leafGreen : EC.leafGreen.withValues(alpha: 0.2),
                  width: isMe ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Avatar + Rank
                  Stack(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Color(LeaderboardEntry.getColor(e.uid)),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            e.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            isTied ? '$rank=' : '$rank',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            isMe ? '${e.displayName} (YOU)' : e.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isMe ? EC.forestGreen : EC.textDark,
                              fontSize: 15,
                              fontWeight: isMe ? FontWeight.w900 : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (rank <= 3) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.emoji_events,
                            size: 16,
                            color: badgeColor,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${e.bestScore}',
                    style: TextStyle(
                      color: isMe ? EC.forestGreen : EC.forestGreen.withValues(alpha: 0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      itemCount: 8,
      physics: const NeverScrollableScrollPhysics(),
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, __) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: EC.textLight.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 120,
              height: 14,
              decoration: BoxDecoration(
                color: EC.textLight.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Spacer(),
            Container(
              width: 40,
              height: 16,
              decoration: BoxDecoration(
                color: EC.textLight.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? EC.leafGreen : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? EC.forestGreen : EC.leafGreen.withValues(alpha: 0.3),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : EC.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfettiOverlay extends StatefulWidget {
  const _ConfettiOverlay();

  @override
  State<_ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<_ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Particle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    // Create particles
    for (int i = 0; i < 50; i++) {
      _particles.add(_Particle(_random));
    }

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(_particles, _controller),
      ),
    );
  }
}

class _Particle {
  late double x, y, vx, vy, size;
  late Color color;
  late double angle;
  late double rotation;

  _Particle(Random r) {
    x = r.nextDouble(); // Percent of width
    y = -0.1 - r.nextDouble() * 0.2;
    vx = (r.nextDouble() - 0.5) * 0.01;
    vy = r.nextDouble() * 0.015 + 0.005;
    size = r.nextDouble() * 8 + 4;
    angle = r.nextDouble() * 2 * pi;
    rotation = (r.nextDouble() - 0.5) * 0.2;
    
    final colors = [
      const Color(0xFF4CAF50), // Leaf Green
      const Color(0xFF81C784), // Light Green
      const Color(0xFFCDDC39), // Lime
      const Color(0xFFFFD54F), // Gold
    ];
    color = colors[r.nextInt(colors.length)];
  }

  void update() {
    x += vx;
    y += vy;
    angle += rotation;
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final AnimationController controller;
  
  _ConfettiPainter(this.particles, this.controller);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in particles) {
      p.update();
      if (p.y > 1.2) continue;
      
      paint.color = p.color.withValues(alpha: (1.0 - controller.value).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(p.x * size.width, p.y * size.height);
      canvas.rotate(p.angle);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
