// final_project/lib/models/appwrite_user_profile.dart
import 'package:appwrite/models.dart' as aw_models;

class AppwriteUserProfile {
  final String id; // Appwrite document $id
  final String userId;
  String fullName;
  String? address; // Địa chỉ chính/mặc định (có thể là một trong các địa chỉ giao hàng)
  String? phone;
  String? avatarUrl;
  String? defaultShippingAddressId; // $id của document trong user_addresses
  final int loyaltyPoints; // <<<< ADD THIS LINE
  final DateTime createdAt;
  final DateTime updatedAt;


  AppwriteUserProfile({
    required this.id,
    required this.userId,
    required this.fullName,
    this.address,
    this.phone,
    this.avatarUrl,
    this.defaultShippingAddressId,
    this.loyaltyPoints = 0, // <<<< ADD THIS WITH A DEFAULT VALUE
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppwriteUserProfile.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    return AppwriteUserProfile(
      id: document.$id,
      userId: data['userId'],
      fullName: data['fullName'],
      address: data['address'],
      phone: data['phone'],
      avatarUrl: data['avatarUrl'],
      defaultShippingAddressId: data['defaultShippingAddressId'],
      loyaltyPoints: (data['loyaltyPoints'] as num?)?.toInt() ?? 0, // <<<< ADD THIS LINE (handle potential null)
      createdAt: DateTime.tryParse(document.$createdAt) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(document.$updatedAt) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'fullName': fullName,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (defaultShippingAddressId != null) 'defaultShippingAddressId': defaultShippingAddressId,
      'loyaltyPoints': loyaltyPoints, // <<<< ADD THIS LINE
    };
  }
}