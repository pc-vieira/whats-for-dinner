import 'package:cloud_firestore/cloud_firestore.dart';

class Food {
  final String? id;
  final String name;
  final String description;
  final String? photoPath;
  final String? userId;
  final DateTime createdAt;

  Food({
    this.id,
    required this.name,
    required this.description,
    this.photoPath,
    this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'photoPath': photoPath,
      'userId': userId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Food.fromMap(String docId, Map<String, dynamic> map) {
    DateTime createdAt;
    final rawDate = map['createdAt'];
    if (rawDate is Timestamp) {
      createdAt = rawDate.toDate();
    } else if (rawDate is String) {
      createdAt = DateTime.parse(rawDate);
    } else {
      createdAt = DateTime.now();
    }

    return Food(
      id: docId,
      name: map['name'] as String,
      description: map['description'] as String,
      photoPath: map['photoPath'] as String?,
      userId: map['userId'] as String?,
      createdAt: createdAt,
    );
  }

  Food copyWith({
    String? id,
    String? name,
    String? description,
    String? photoPath,
    String? userId,
    DateTime? createdAt,
  }) {
    return Food(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      photoPath: photoPath ?? this.photoPath,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
