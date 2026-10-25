String tutorialProgressKey(int userId) => 'tutorial_v1_$userId';

class TutorialProgress {
  final String status, step;
  final Set<String> lessons;
  const TutorialProgress(
      {this.status = 'pending', this.step = 'home', this.lessons = const {}});
  bool get shouldOffer => status == 'pending' || status == 'active';
  Map<String, Object> toJson() => {
        'version': 1,
        'status': status,
        'step': step,
        'lessons': lessons.toList()
      };
  factory TutorialProgress.fromJson(Map<String, dynamic> value) {
    if (value['version'] != 1 ||
        !['pending', 'active', 'skipped', 'completed']
            .contains(value['status']) ||
        value['step'] is! String ||
        value['lessons'] is! List ||
        (value['lessons'] as List).any((v) => v is! String)) {
      throw const FormatException('Unsupported tutorial progress');
    }
    return TutorialProgress(
        status: value['status'] as String,
        step: value['step'] as String,
        lessons: (value['lessons'] as List).cast<String>().toSet());
  }
}
