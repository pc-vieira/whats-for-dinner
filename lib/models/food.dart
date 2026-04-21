import 'package:cloud_firestore/cloud_firestore.dart';

class Food {
  final String? id;
  final String name;
  final String description;
  final String? photoPath;
  final String? userId;
  final DateTime createdAt;
  final DateTime? expirationDate;
  final double? quantity;
  final String? unit;

  Food({
    this.id,
    required this.name,
    required this.description,
    this.photoPath,
    this.userId,
    DateTime? createdAt,
    this.expirationDate,
    this.quantity,
    this.unit,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'photoPath': photoPath,
      'userId': userId,
      'createdAt': createdAt.toIso8601String(),
      'expirationDate': expirationDate?.toIso8601String(),
      'quantity': quantity,
      'unit': unit,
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

    DateTime? expirationDate;
    final expRaw = map['expirationDate'];
    if (expRaw != null) {
      if (expRaw is Timestamp) {
        expirationDate = expRaw.toDate();
      } else if (expRaw is String) {
        expirationDate = DateTime.tryParse(expRaw);
      }
    }

    return Food(
      id: docId,
      name: map['name'] as String? ?? 'Unknown',
      description: map['description'] as String? ?? '',
      photoPath: map['photoPath'] as String?,
      userId: map['userId'] as String?,
      createdAt: createdAt,
      expirationDate: expirationDate,
      quantity: (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'] as String?,
    );
  }

  Food copyWith({
    String? id,
    String? name,
    String? description,
    String? photoPath,
    String? userId,
    DateTime? createdAt,
    DateTime? expirationDate,
    double? quantity,
    String? unit,
  }) {
    return Food(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      photoPath: photoPath ?? this.photoPath,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      expirationDate: expirationDate ?? this.expirationDate,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
    );
  }
}
