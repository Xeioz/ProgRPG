/// One source of truth for UI previews and persisted progression awards.
class ProgressionPolicy {
  static int questXp(String priority) => switch (priority) {
        'high' => 150,
        'low' => 30,
        _ => 75,
      };
  static int legacyGold(String priority) => switch (priority) {
        'high' => 300,
        'low' => 50,
        _ => 120,
      };
  static int focusXp(int milliseconds) {
    final minutes = milliseconds ~/ 60000;
    return minutes < 5 ? 0 : minutes * 5 ~/ 2;
  }

  static String title(int level) => level >= 10
      ? 'Adventurer'
      : level >= 5
          ? 'Quest Regular'
          : level >= 2
              ? 'Habit Initiate'
              : 'New Hero';
  static String nextTitle(int level) => level < 2
      ? 'Habit Initiate at level 2'
      : level < 5
          ? 'Quest Regular at level 5'
          : 'First avatar at level 10';
}
