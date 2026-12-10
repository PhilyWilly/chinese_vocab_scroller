import 'package:yaml/yaml.dart';

class CourseConfig {
  final String name;
  final String path;
  final String description;
  final String language;
  final String translationLanguage;
  final String languageIcon;
  final String translatedLanguageIcon;
  final bool debug;
  final String difficultyName;
  final int downloadSize;

  const CourseConfig({
    required this.name,
    required this.path,
    required this.description,
    required this.language,
    required this.translationLanguage,
    required this.languageIcon,
    required this.translatedLanguageIcon,
    required this.debug,
    required this.difficultyName,
    required this.downloadSize,
  });

  factory CourseConfig.fromJson(String path, Map<String, dynamic> json) {
    return CourseConfig(
      name: json['name'] ?? '',
      path: path,
      description: json['description'] ?? '',
      language: json['language'] ?? '',
      translationLanguage: json['translation_language'] ?? '',
      languageIcon: json['language_icon'] ?? '',
      translatedLanguageIcon: json['translated_language_icon'] ?? '',
      debug: json['debug'] ?? false,
      difficultyName: json['difficulty_name'] ?? '',
      downloadSize: json['download_size'] ?? 0,
    );
  }
}

List<CourseConfig> parseCourseList(String content) {
  final doc = loadYaml(content);
  final List<CourseConfig> courseList = [];
  if (doc == null) {
    return courseList;
  }
  for (final course in doc.entries) {
    final path = course.key.toString();
    final courseConfig = CourseConfig.fromJson(
      path,
      Map<String, dynamic>.from(course.value),
    );
    courseList.add(courseConfig);
  }
  return courseList;
}
