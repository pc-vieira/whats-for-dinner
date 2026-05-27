import 'package:cloud_firestore/cloud_firestore.dart';

class Food {
  Food({
    this.id,
    required this.name,
    required this.description,
    this.photoPath,
    this.userId,
    DateTime? createdAt,
    this.expirationDate,
    this.quantity,
    this.totalQuantity,
    this.unit,
    this.minThreshold,
    this.category,
    this.servingSize,
    this.dinnerPrep,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Food.fromMap(String docId, Map<String, dynamic> map) {
    DateTime createdAt;
    final dynamic rawDate = map['createdAt'];
    if (rawDate is Timestamp) {
      createdAt = rawDate.toDate();
    } else if (rawDate is String) {
      createdAt = DateTime.parse(rawDate);
    } else {
      createdAt = DateTime.now();
    }

    DateTime? expirationDate;
    final dynamic expRaw = map['expirationDate'];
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
      totalQuantity:
          (map['totalQuantity'] as num?)?.toDouble() ??
          (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'] as String?,
      minThreshold: (map['minThreshold'] as num?)?.toDouble(),
      category: map['category'] as String?,
      servingSize: (map['servingSize'] as num?)?.toDouble(),
      dinnerPrep: (map['dinnerPrep'] as num?)?.toDouble(),
    );
  }
  final String? id;
  final String name;
  final String description;
  final String? photoPath;
  final String? userId;
  final DateTime createdAt;
  final DateTime? expirationDate;
  final double? quantity;
  final double? totalQuantity;
  final String? unit;
  final double? minThreshold;
  final String? category;
  final double? servingSize;
  final double? dinnerPrep;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'description': description,
      'photoPath': photoPath,
      'userId': userId,
      'createdAt': createdAt.toIso8601String(),
      'expirationDate': expirationDate?.toIso8601String(),
      'quantity': quantity,
      'totalQuantity': totalQuantity ?? quantity,
      'unit': unit,
      'minThreshold': minThreshold,
      'category': category,
      'servingSize': servingSize,
      'dinnerPrep': dinnerPrep,
    };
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
    double? totalQuantity,
    String? unit,
    double? minThreshold,
    String? category,
    double? servingSize,
    double? dinnerPrep,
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
      totalQuantity: totalQuantity ?? this.totalQuantity,
      unit: unit ?? this.unit,
      minThreshold: minThreshold ?? this.minThreshold,
      category: category ?? this.category,
      servingSize: servingSize ?? this.servingSize,
      dinnerPrep: dinnerPrep ?? this.dinnerPrep,
    );
  }
}
