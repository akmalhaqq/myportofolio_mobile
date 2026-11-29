import 'package:json_annotation/json_annotation.dart';
import 'package:myportofolio_mobile/validators/experience_validators.dart';

part 'experience.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    this.order = 0,
    required this.title,
    required this.company,
    required this.period,
    this.category = experienceDefaultCategory,
    required this.description,
    required this.tags,
    this.starCount = 0,
    this.isStarred = false,
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  @JsonKey(includeToJson: false)
  final int order;
  final String title;
  final String company;
  final String period;
  final String category;
  final String description;
  final String tags;
  @JsonKey(includeToJson: false)
  final int starCount;
  @JsonKey(includeToJson: false)
  final bool isStarred;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
