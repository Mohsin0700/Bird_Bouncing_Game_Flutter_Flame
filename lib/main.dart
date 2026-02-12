// import 'dart:ui';

// import 'package:flame/components.dart';
// import 'package:flame/events.dart';
// import 'package:flame/game.dart';
// import 'package:flutter/material.dart';

// void main() {
//   runApp(MyGameWidget(game: MyGame()));
// }

// class MyGame extends FlameGame with TapCallbacks, DragCallbacks {
//   late SpriteComponent player;

//   @override
//   Future<void> onLoad() async {
//     await super.onLoad();
//     // simple colored square as player (no external asset required)
//     player = SpriteComponent()
//       ..sprite = await generateSquareSprite(size: Vector2.all(64))
//       ..size = Vector2.all(64)
//       ..position = size / 2;
//     add(player);
//   }

//   // helper to make simple colored sprite (for demo)
//   Future<Sprite> generateSquareSprite({required Vector2 size}) async {
//     final recorder = PictureRecorder();
//     final canvas = Canvas(recorder);
//     final paint = Paint()..color = Colors.blue;
//     canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), paint);
//     final picture = recorder.endRecording();
//     final image = await picture.toImage(size.x.toInt(), size.y.toInt());
//     return Sprite(image);
//   }

//   @override
//   void update(double dt) {
//     super.update(dt);
//     // simple automatic movement: move right and wrap
//     player.x += 100 * dt;
//     if (player.x > size.x) player.x = -player.width;
//   }
// }

// // Flutter overlay for score / pause
// class MyGameWidget extends StatelessWidget {
//   final MyGame game;
//   const MyGameWidget({required this.game, Key? key}) : super(key: key);

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: Scaffold(
//         body: Stack(
//           children: [
//             GameWidget(game: game),
//             Positioned(
//               top: 40,
//               right: 16,
//               child: ElevatedButton(
//                 onPressed: () {
//                   if (game.paused) {
//                     game.resumeEngine();
//                   } else {
//                     game.pauseEngine();
//                   }
//                 },
//                 child: const Text('Pause/Resume'),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      home: Scaffold(body: GameWidget(game: FlappyGame())),
    ),
  );
}

class FlappyGame extends FlameGame with TapCallbacks {
  late Bird bird;
  late TextComponent scoreText;
  int score = 0;
  bool gameOver = false;
  double pipeSpawnTimer = 0;
  final double pipeSpawnInterval = 2.0;

  @override
  Color backgroundColor() => const Color(0xFF87CEEB);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Add ground first (so it's in the back)
    add(Ground());

    // Create bird
    bird = Bird()..position = Vector2(size.x * 0.3, size.y / 2);
    add(bird);

    // Score text
    scoreText = TextComponent(
      text: 'Score: 0',
      position: Vector2(20, 50),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 3),
          ],
        ),
      ),
    );
    add(scoreText);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (gameOver) return;

    // Spawn pipes
    pipeSpawnTimer += dt;
    if (pipeSpawnTimer >= pipeSpawnInterval) {
      pipeSpawnTimer = 0;
      spawnPipe();
    }

    // Check collisions
    checkCollisions();
  }

  void spawnPipe() {
    final random = Random();
    final gapY = random.nextDouble() * (size.y * 0.4) + size.y * 0.2;
    add(Pipe(gapY: gapY, onScore: incrementScore));
  }

  void incrementScore() {
    score++;
    scoreText.text = 'Score: $score';
  }

  void checkCollisions() {
    // Check if bird hits ground or ceiling
    if (bird.position.y <= 0 || bird.position.y >= size.y - 100) {
      endGame();
      return;
    }

    // Check pipe collisions
    final pipes = children.whereType<Pipe>();
    for (final pipe in pipes) {
      if (pipe.collidesWith(bird)) {
        endGame();
        return;
      }
    }
  }

  void endGame() {
    gameOver = true;
    pauseEngine();

    // Show game over text
    add(
      TextComponent(
        text: 'Game Over!\nTap to restart',
        position: size / 2,
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Colors.red,
            fontSize: 48,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(color: Colors.black, offset: Offset(3, 3), blurRadius: 5),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (gameOver) {
      resetGame();
    } else {
      bird.flap();
    }
  }

  void resetGame() {
    // Remove all pipes
    children.whereType<Pipe>().toList().forEach(
      (pipe) => pipe.removeFromParent(),
    );

    // Reset bird
    bird.position = Vector2(size.x * 0.3, size.y / 2);
    bird.velocity = 0;

    // Reset score
    score = 0;
    scoreText.text = 'Score: 0';

    // Reset game state
    gameOver = false;
    pipeSpawnTimer = 0;

    // Remove game over text
    children.whereType<TextComponent>().toList().forEach((text) {
      if (text != scoreText) text.removeFromParent();
    });

    resumeEngine();
  }
}

class Bird extends PositionComponent {
  double velocity = 0;
  final double gravity = 1200;
  final double flapStrength = -400;
  late Sprite sprite;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = Vector2(40, 40);
    sprite = await _generateBirdSprite();
    anchor = Anchor.center;
  }

  Future<Sprite> _generateBirdSprite() async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..color = Colors.yellow;

    // Draw body
    canvas.drawCircle(const Offset(20, 20), 20, paint);

    // Draw eye
    final eyePaint = Paint()..color = Colors.black;
    canvas.drawCircle(const Offset(28, 15), 4, eyePaint);

    // Draw beak
    final beakPaint = Paint()..color = Colors.orange;
    final path = Path()
      ..moveTo(35, 20)
      ..lineTo(45, 18)
      ..lineTo(45, 22)
      ..close();
    canvas.drawPath(path, beakPaint);

    final picture = recorder.endRecording();
    final image = await picture.toImage(50, 40);
    return Sprite(image);
  }

  @override
  void update(double dt) {
    super.update(dt);
    velocity += gravity * dt;
    position.y += velocity * dt;
  }

  @override
  void render(Canvas canvas) {
    sprite.render(canvas, size: size);
  }

  void flap() {
    velocity = flapStrength;
  }
}

class Pipe extends PositionComponent {
  final double gapY;
  final VoidCallback onScore;
  final double gapSize = 180;
  final double pipeWidth = 80;
  bool scored = false;

  Pipe({required this.gapY, required this.onScore});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final game = findGame()!;
    position = Vector2(game.size.x, 0);
    size = Vector2(pipeWidth, game.size.y);
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.x -= 200 * dt;

    // Check if bird passed pipe
    final game = findGame() as FlappyGame;
    if (!scored && position.x + pipeWidth < game.bird.position.x) {
      scored = true;
      onScore();
    }

    // Remove if off screen
    if (position.x + pipeWidth < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = Colors.green;

    // Top pipe
    canvas.drawRect(Rect.fromLTWH(0, 0, pipeWidth, gapY - gapSize / 2), paint);

    // Bottom pipe
    final game = findGame()!;
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        gapY + gapSize / 2,
        pipeWidth,
        game.size.y - gapY - gapSize / 2 - 100,
      ),
      paint,
    );

    // Pipe caps (darker green)
    final capPaint = Paint()..color = const Color(0xFF2D5016);
    canvas.drawRect(
      Rect.fromLTWH(-5, gapY - gapSize / 2 - 20, pipeWidth + 10, 20),
      capPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(-5, gapY + gapSize / 2, pipeWidth + 10, 20),
      capPaint,
    );
  }

  bool collidesWith(Bird bird) {
    final birdRect = Rect.fromLTWH(
      bird.position.x - bird.size.x / 2,
      bird.position.y - bird.size.y / 2,
      bird.size.x,
      bird.size.y,
    );

    final topPipeRect = Rect.fromLTWH(
      position.x,
      0,
      pipeWidth,
      gapY - gapSize / 2,
    );

    final game = findGame()!;
    final bottomPipeRect = Rect.fromLTWH(
      position.x,
      gapY + gapSize / 2,
      pipeWidth,
      game.size.y - gapY - gapSize / 2,
    );

    return birdRect.overlaps(topPipeRect) || birdRect.overlaps(bottomPipeRect);
  }
}

class Ground extends PositionComponent {
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final game = findGame()!;
    position = Vector2(0, game.size.y - 100);
    size = Vector2(game.size.x, 100);
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFF8B4513);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), paint);

    // Add some grass on top
    final grassPaint = Paint()..color = const Color(0xFF228B22);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, 20), grassPaint);
  }
}
