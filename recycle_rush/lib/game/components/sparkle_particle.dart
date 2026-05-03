import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import '../recycle_rush_game.dart';

/// Animated particle that floats upward and fades out.
class SparkleParticle extends CircleComponent
    with HasGameReference<RecycleRushGame> {
  final Color color;
  final double speed;
  final double driftX;

  SparkleParticle({
    required Vector2 position,
    required this.color,
    required this.speed,
    required this.driftX,
    double radius = 3.0,
  }) : super(
          radius: radius,
          position: position,
          anchor: Anchor.center,
          paint: Paint()..color = color,
        );

  @override
  Future<void> onLoad() async {
    // Fade out and shrink
    add(OpacityEffect.to(
      0.0,
      EffectController(duration: 0.6),
      onComplete: removeFromParent,
    ));
    add(ScaleEffect.to(
      Vector2.all(0.0),
      EffectController(duration: 0.6),
    ));
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= speed * dt;
    position.x += driftX * dt;
  }
}
