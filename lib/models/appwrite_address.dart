// final_project/lib/models/appwrite_address.dart
import 'package:appwrite/models.dart' as aw_models;

class AppwriteAddress {
  final String id; // Document $id
  final String userId;
  final String recipientName;
  final String streetAddress;
  final String ward;
  final String district;
  final String city;
  final String phone;
  bool isDefault;
  final String? label;
  final DateTime createdAt;
  final DateTime updatedAt;

  AppwriteAddress({
    required this.id,
    required this.userId,
    required this.recipientName,
    required this.streetAddress,
    required this.ward,
    required this.district,
    required this.city,
    required this.phone,
    this.isDefault = false,
    this.label,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppwriteAddress.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    return AppwriteAddress(
      id: document.$id,
      userId: data['userId'],
      recipientName: data['recipientName'],
      streetAddress: data['streetAddress'],
      ward: data['ward'],
      district: data['district'],
      city: data['city'],
      phone: data['phone'],
      isDefault: data['isDefault'] ?? false,
      label: data['label'],
      createdAt: DateTime.tryParse(document.$createdAt) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(document.$updatedAt) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'recipientName': recipientName,
      'streetAddress': streetAddress,
      'ward': ward,
      'district': district,
      'city': city,
      'phone': phone,
      'isDefault': isDefault,
      if (label != null) 'label': label,
    };
  }
}