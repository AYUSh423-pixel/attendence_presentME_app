/// Represents a university course or subject.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.code = '',
  });

  final String id;
  final String name;
  final String code;

  Subject copyWith({
    String? id,
    String? name,
    String? code,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
      };

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
        id: json['id'] as String,
        name: json['name'] as String,
        code: (json['code'] as String?) ?? '',
      );
}
