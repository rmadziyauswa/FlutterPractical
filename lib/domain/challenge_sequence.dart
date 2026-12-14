import 'dart:math';

import '../core/models/face_observation.dart';

List<LivenessChallengeKind> buildChallengeSequence(int seed) {
  final pool = [
    LivenessChallengeKind.blink,
    LivenessChallengeKind.turnLeft,
    LivenessChallengeKind.turnRight,
    LivenessChallengeKind.smile,
  ];
  final random = Random(seed);
  for (var index = pool.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = pool[index];
    pool[index] = pool[swap];
    pool[swap] = current;
  }
  return [LivenessChallengeKind.align, ...pool.take(3)];
}
