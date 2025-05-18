// final_project/lib/services/appwrite_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:image_picker/image_picker.dart';
import 'dart:developer' as developer;
import 'package:final_project/models/appwrite_coupon.dart';

import 'package:final_project/main.dart' show
APPWRITE_DATABASE_ID,
USER_PROFILES_COLLECTION_ID,
CATEGORIES_COLLECTION_ID,
PRODUCTS_COLLECTION_ID,
USER_CARTS_COLLECTION_ID,
PRODUCT_REVIEWS_COLLECTION_ID,
USER_ADDRESSES_COLLECTION_ID,
ORDERS_COLLECTION_ID,
ORDER_ITEMS_COLLECTION_ID,
DISCOUNT_CODES_COLLECTION_ID,
ORDER_STATUS_HISTORY_COLLECTION_ID,
AVATARS_BUCKET_ID,
PRODUCT_IMAGES_BUCKET_ID,
APPWRITE_ENDPOINT,
APPWRITE_PROJECT_ID,
SUPPORT_MESSAGES_COLLECTION_ID,
CHAT_IMAGES_BUCKET_ID;

import 'package:final_project/models/appwrite_category.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_review.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_user_profile.dart';
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
// TEAM_ID_ADMINS không còn được dùng trực tiếp trong createSupportMessage nữa
// nhưng AuthProvider vẫn dùng nó, nên import AuthProvider vẫn cần thiết nếu các hàm khác dùng
import 'package:final_project/providers/auth_provider.dart';


const String SPECIFIC_ADMIN_USER_ID = "682600e02e725e694e8b";
const String EFFECTIVE_ADMIN_TARGET_ID = SPECIFIC_ADMIN_USER_ID;


class AppwriteService {
  final aw.Databases _databases;
  final aw.Account _account;
  final aw.Storage _storage;
  final aw.Functions _functions;
  final aw.Teams _teams;

  aw.Databases get databases => _databases;
  aw.Account get account => _account;
  aw.Storage get storage => _storage;
  aw.Functions get functions => _functions;
  aw.Teams get teams => _teams;

  AppwriteService({
    required aw.Databases databases,
    required aw.Account account,
    required aw.Storage storage,
    required aw.Functions functions,
    required aw.Teams teams,
  })  : _databases = databases,
        _account = account,
        _storage = storage,
        _functions = functions,
        _teams = teams;

  String _getErrorMessage(dynamic e) {
    if (e is aw.AppwriteException) {
      return "AppwriteException: ${e.message} (Code: ${e.code}, Type: ${e.type}, Response: ${e.response})";
    }
    return e.toString();
  }

  // --- User Profile ---
  Future<AppwriteUserProfile?> getUserProfile(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_PROFILES_COLLECTION_ID,
        queries: [aw.Query.equal('userId', userId), aw.Query.limit(1)],
      );
      if (response.documents.isNotEmpty) {
        return AppwriteUserProfile.fromAppwrite(response.documents.first);
      }
      return null;
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy user profile cho User $userId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return null;
    }
  }

  Future<AppwriteUserProfile?> createUserProfile({
    required String userId,
    required String fullName,
    String? address,
    String? phone,
    String? avatarUrl,
    String? defaultShippingAddressId,
    int loyaltyPoints = 0,
  }) async {
    try {
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_PROFILES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {
          'userId': userId,
          'fullName': fullName,
          if (address != null && address.isNotEmpty) 'address': address,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
          if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
          if (defaultShippingAddressId != null && defaultShippingAddressId.isNotEmpty)
            'defaultShippingAddressId': defaultShippingAddressId,
          'loyaltyPoints': loyaltyPoints,
        },
        permissions: [
          aw.Permission.read(aw.Role.user(userId)),
          aw.Permission.update(aw.Role.user(userId)),
          aw.Permission.delete(aw.Role.user(userId)),
          // Team admin vẫn có thể có quyền ở đây nếu team tồn tại
          // aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)),
          // aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)),
        ],
      );
      developer.log('UserProfile đã tạo với ID: ${document.$id} cho User: $userId', name: 'AppwriteService.Info');
      return AppwriteUserProfile.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi tạo user profile cho User $userId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      if (e.code == 409) {
        developer.log('UserProfile cho User $userId đã tồn tại. Thử lấy thông tin hiện có.', name: 'AppwriteService.Info');
        return getUserProfile(userId);
      }
      throw Exception('Không thể tạo thông tin người dùng: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi tạo user profile cho User $userId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Không thể tạo thông tin người dùng: ${e.toString()}');
    }
  }

  Future<AppwriteUserProfile?> updateUserProfile({
    required String profileDocumentId,
    String? fullName,
    String? address,
    String? phone,
    String? avatarUrl,
    String? defaultShippingAddressId,
    bool explicitlySetDefaultShippingAddressToNull = false,
    int? loyaltyPoints,
  }) async {
    Map<String, dynamic> dataToUpdate = {};
    if (fullName != null) dataToUpdate['fullName'] = fullName;
    if (address != null) dataToUpdate['address'] = address.isNotEmpty ? address : null;
    if (phone != null) dataToUpdate['phone'] = phone.isNotEmpty ? phone : null;
    if (avatarUrl != null) dataToUpdate['avatarUrl'] = avatarUrl;
    if (loyaltyPoints != null) dataToUpdate['loyaltyPoints'] = loyaltyPoints;

    if (explicitlySetDefaultShippingAddressToNull) {
      dataToUpdate['defaultShippingAddressId'] = null;
    } else if (defaultShippingAddressId != null) {
      dataToUpdate['defaultShippingAddressId'] = defaultShippingAddressId;
    }

    if (dataToUpdate.isEmpty && !explicitlySetDefaultShippingAddressToNull) {
      final currentProfileDoc = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_PROFILES_COLLECTION_ID,
        documentId: profileDocumentId,
      );
      return AppwriteUserProfile.fromAppwrite(currentProfileDoc);
    }

    try {
      final document = await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_PROFILES_COLLECTION_ID,
        documentId: profileDocumentId,
        data: dataToUpdate,
      );
      return AppwriteUserProfile.fromAppwrite(document);
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật user profile $profileDocumentId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật thông tin người dùng: ${_getErrorMessage(e)}');
    }
  }

  Future<void> updateUserNameOnAccount(String newName) async {
    try {
      await _account.updateName(name: newName);
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật tên người dùng (Account): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật tên (Account): ${_getErrorMessage(e)}');
    }
  }

  Future<void> updateUserPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _account.updatePassword(
        password: newPassword,
        oldPassword: oldPassword,
      );
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật mật khẩu: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Cập nhật mật khẩu thất bại: ${_getErrorMessage(e)}');
    }
  }

  Future<void> createPasswordRecovery(String email, String url) async {
    try {
      await _account.createRecovery(email: email, url: url);
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo yêu cầu khôi phục mật khẩu: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể gửi yêu cầu: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Token> confirmPasswordRecovery({
    required String userId,
    required String secret,
    required String newPassword,
  }) async {
    try {
      final token = await _account.updateRecovery(
        userId: userId,
        secret: secret,
        password: newPassword,
      );
      return token;
    } catch (e) {
      developer.log('AppwriteService: Lỗi xác nhận khôi phục mật khẩu: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể đặt lại mật khẩu: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.File> uploadImageToBucket(XFile imageFile, String bucketId) async {
    try {
      aw.InputFile inputFile;
      if (kIsWeb) {
        final fileBytes = await imageFile.readAsBytes();
        inputFile = aw.InputFile.fromBytes(bytes: fileBytes, filename: imageFile.name);
      } else {
        inputFile = aw.InputFile.fromPath(path: imageFile.path, filename: imageFile.name);
      }

      final file = await _storage.createFile(
        bucketId: bucketId,
        fileId: aw.ID.unique(),
        file: inputFile,
        permissions: [aw.Permission.read(aw.Role.any())],
      );
      developer.log("Ảnh đã được tải lên bucket $bucketId với File ID: ${file.$id}", name: 'AppwriteService.ImageUpload');
      return file;
    } catch (e) {
      developer.log('AppwriteService: Lỗi upload ảnh lên bucket $bucketId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải lên ảnh: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.File> uploadAvatar(XFile imageFile) async {
    return uploadImageToBucket(imageFile, AVATARS_BUCKET_ID);
  }

  String getImageViewUrl(String bucketId, String fileId) {
    return "$APPWRITE_ENDPOINT/storage/buckets/$bucketId/files/$fileId/view?project=$APPWRITE_PROJECT_ID";
  }

  String getAvatarViewUrl(String fileId) {
    return getImageViewUrl(AVATARS_BUCKET_ID, fileId);
  }

  String getProductImageViewUrl(String fileId) {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId;
    }
    return getImageViewUrl(PRODUCT_IMAGES_BUCKET_ID, fileId);
  }

  Future<void> deleteImageFromBucket(String bucketId, String fileId) async {
    try {
      await _storage.deleteFile(bucketId: bucketId, fileId: fileId);
      developer.log('Đã xóa ảnh $fileId từ bucket $bucketId', name: 'AppwriteService.ImageDelete');
    } catch (e) {
      developer.log('Lỗi xóa ảnh $fileId từ bucket $bucketId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
    }
  }

  Future<List<AppwriteCategory>> getCategories() async {
    try {
      final response = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: CATEGORIES_COLLECTION_ID,
          queries: [aw.Query.orderAsc('name')]);
      return response.documents
          .map((doc) => AppwriteCategory.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy danh mục: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải danh mục: ${_getErrorMessage(e)}');
    }
  }

  Future<Map<String, dynamic>> getProductsWithTotal({List<String>? queriesFromProvider}) async {
    try {
      List<String> finalQueries = queriesFromProvider ?? [];
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        queries: finalQueries.isNotEmpty ? finalQueries : null,
      );
      final products = response.documents
          .map((doc) => AppwriteProduct.fromAppwrite(doc))
          .toList();
      return {'products': products, 'total': response.total};
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy sản phẩm (with total): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải sản phẩm: ${_getErrorMessage(e)}');
    }
  }

  Future<List<AppwriteProduct>> getProducts({List<String>? queries}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        queries: queries,
      );
      return response.documents
          .map((doc) => AppwriteProduct.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy sản phẩm: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải sản phẩm: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteProduct?> getProductByAppwriteId(String documentId) async {
    try {
      final response = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        documentId: documentId,
      );
      return AppwriteProduct.fromAppwrite(response);
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) {
        developer.log('AppwriteService: Sản phẩm không tồn tại ID $documentId', name: 'AppwriteService.Info');
        return null;
      }
      developer.log('AppwriteService: Lỗi khi lấy sản phẩm theo ID $documentId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải chi tiết sản phẩm: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi lấy sản phẩm ID $documentId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải chi tiết sản phẩm: ${e.toString()}');
    }
  }

  Future<List<AppwriteReview>> getReviewsForProduct(String appwriteProductId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCT_REVIEWS_COLLECTION_ID,
        queries: [
          aw.Query.equal('productId', appwriteProductId),
          aw.Query.orderDesc('\$createdAt')
        ],
      );
      return response.documents
          .map((doc) => AppwriteReview.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy reviews: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải reviews: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteReview?> addReview({
    required String appwriteProductId,
    required String userId,
    required String userName,
    required String comment,
    double? rating,
  }) async {
    try {
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCT_REVIEWS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {
          'productId': appwriteProductId,
          'userId': userId,
          'userName': userName,
          'comment': comment,
          if (rating != null) 'rating': rating,
        },
        permissions: [
          aw.Permission.read(aw.Role.any()),
          aw.Permission.update(aw.Role.user(userId)),
          aw.Permission.delete(aw.Role.user(userId)),
        ],
      );
      return AppwriteReview.fromAppwrite(document);
    } catch (e) {
      developer.log('AppwriteService: Lỗi thêm review: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể thêm review: ${_getErrorMessage(e)}');
    }
  }

  Future<List<AppwriteAddress>> getUserAddresses(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_ADDRESSES_COLLECTION_ID,
        queries: [aw.Query.equal('userId', userId), aw.Query.orderDesc('\$createdAt')],
      );
      return response.documents.map((doc) => AppwriteAddress.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách địa chỉ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải danh sách địa chỉ: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteAddress?> addAddress({
    required String userId,
    required String recipientName,
    required String streetAddress,
    required String ward,
    required String district,
    required String city,
    required String phone,
    bool isDefault = false,
    String? label,
  }) async {
    try {
      if (isDefault) {
        await _clearOtherDefaultAddresses(userId);
      }
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_ADDRESSES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {
          'userId': userId,
          'recipientName': recipientName,
          'streetAddress': streetAddress,
          'ward': ward,
          'district': district,
          'city': city,
          'phone': phone,
          'isDefault': isDefault,
          'label': (label != null && label.isNotEmpty) ? label : null,
        },
        permissions: [
          aw.Permission.read(aw.Role.user(userId)),
          aw.Permission.update(aw.Role.user(userId)),
          aw.Permission.delete(aw.Role.user(userId)),
        ],
      );
      final newAddress = AppwriteAddress.fromAppwrite(document);
      if (newAddress.isDefault) {
        await _updateDefaultShippingAddressIdInProfile(userId, newAddress.id);
      }
      return newAddress;
    } catch (e) {
      developer.log('AppwriteService: Lỗi thêm địa chỉ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể thêm địa chỉ: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteAddress?> updateAddress({
    required String addressDocumentId,
    required String userId,
    String? recipientName,
    String? streetAddress,
    String? ward,
    String? district,
    String? city,
    String? phone,
    bool? isDefault,
    String? label,
    bool explicitlySetLabelToNull = false,
  }) async {
    Map<String, dynamic> dataToUpdate = {};
    if (recipientName != null) dataToUpdate['recipientName'] = recipientName;
    if (streetAddress != null) dataToUpdate['streetAddress'] = streetAddress;
    if (ward != null) dataToUpdate['ward'] = ward;
    if (district != null) dataToUpdate['district'] = district;
    if (city != null) dataToUpdate['city'] = city;
    if (phone != null) dataToUpdate['phone'] = phone;
    if (isDefault != null) dataToUpdate['isDefault'] = isDefault;
    if (explicitlySetLabelToNull) {
      dataToUpdate['label'] = null;
    } else if (label != null) {
      dataToUpdate['label'] = label.isNotEmpty ? label : null;
    }

    try {
      if (isDefault == true) {
        await _clearOtherDefaultAddresses(userId, exceptAddressId: addressDocumentId);
      }
      final document = await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_ADDRESSES_COLLECTION_ID,
        documentId: addressDocumentId,
        data: dataToUpdate,
      );
      final updatedAddress = AppwriteAddress.fromAppwrite(document);
      if (updatedAddress.isDefault) {
        await _updateDefaultShippingAddressIdInProfile(userId, updatedAddress.id);
      } else {
        final profile = await getUserProfile(userId);
        if (profile?.defaultShippingAddressId == updatedAddress.id) {
          await _updateDefaultShippingAddressIdInProfile(userId, null, explicitlySetToNull: true);
        }
      }
      return updatedAddress;
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật địa chỉ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật địa chỉ: ${_getErrorMessage(e)}');
    }
  }

  Future<void> deleteAddress(String addressDocumentId, String userId) async {
    try {
      final profile = await getUserProfile(userId);
      bool wasDefaultInProfile = profile?.defaultShippingAddressId == addressDocumentId;
      await _databases.deleteDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_ADDRESSES_COLLECTION_ID,
        documentId: addressDocumentId,
      );
      if (wasDefaultInProfile) {
        await _updateDefaultShippingAddressIdInProfile(userId, null, explicitlySetToNull: true);
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa địa chỉ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể xóa địa chỉ: ${_getErrorMessage(e)}');
    }
  }

  Future<void> setDefaultAddress(String userId, String addressDocumentId) async {
    try {
      await _clearOtherDefaultAddresses(userId, exceptAddressId: addressDocumentId);
      await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_ADDRESSES_COLLECTION_ID,
        documentId: addressDocumentId,
        data: {'isDefault': true},
      );
      await _updateDefaultShippingAddressIdInProfile(userId, addressDocumentId);
    } catch (e) {
      developer.log('AppwriteService: Lỗi đặt địa chỉ mặc định: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể đặt địa chỉ mặc định: ${_getErrorMessage(e)}');
    }
  }

  Future<void> _clearOtherDefaultAddresses(String userId, {String? exceptAddressId}) async {
    final addresses = await getUserAddresses(userId);
    for (var addr in addresses) {
      if (addr.id != exceptAddressId && addr.isDefault) {
        await _databases.updateDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: USER_ADDRESSES_COLLECTION_ID,
          documentId: addr.id,
          data: {'isDefault': false},
        );
      }
    }
  }

  Future<void> _updateDefaultShippingAddressIdInProfile(String userId, String? addressId, {bool explicitlySetToNull = false}) async {
    final userProfile = await getUserProfile(userId);
    if (userProfile != null) {
      await updateUserProfile(
        profileDocumentId: userProfile.id,
        defaultShippingAddressId: addressId,
        explicitlySetDefaultShippingAddressToNull: explicitlySetToNull || (addressId == null),
      );
    } else {
      developer.log("Không tìm thấy UserProfile để cập nhật defaultShippingAddressId cho user $userId.", name: 'AppwriteService.Warning');
    }
  }

  Future<List<AppwriteCartItem>> getUserCart(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_CARTS_COLLECTION_ID,
        queries: [aw.Query.equal('userId', userId), aw.Query.orderDesc('addedAt')],
      );
      return response.documents
          .map((doc) => AppwriteCartItem.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy giỏ hàng: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải giỏ hàng: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteCartItem?> addItemToCart({
    required String userId,
    required String appwriteProductId,
    int quantity = 1,
    String? selectedVariant,
  }) async {
    try {
      List<String> queries = [
        aw.Query.equal('userId', userId),
        aw.Query.equal('productId', appwriteProductId),
      ];
      if (selectedVariant != null && selectedVariant.isNotEmpty) {
        queries.add(aw.Query.equal('selectedVariant', selectedVariant));
      } else {
        queries.add(aw.Query.isNull('selectedVariant'));
      }
      final existingItemsResponse = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_CARTS_COLLECTION_ID,
        queries: queries,
      );
      if (existingItemsResponse.documents.isNotEmpty) {
        final existingItem = AppwriteCartItem.fromAppwrite(existingItemsResponse.documents.first);
        int newQuantity = existingItem.quantity + quantity;
        final updatedDoc = await _databases.updateDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: USER_CARTS_COLLECTION_ID,
          documentId: existingItem.id,
          data: {'quantity': newQuantity},
        );
        return AppwriteCartItem.fromAppwrite(updatedDoc);
      } else {
        final newDoc = await _databases.createDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: USER_CARTS_COLLECTION_ID,
          documentId: aw.ID.unique(),
          data: {
            'userId': userId,
            'productId': appwriteProductId,
            'quantity': quantity,
            if (selectedVariant != null && selectedVariant.isNotEmpty)
              'selectedVariant': selectedVariant,
            'addedAt': DateTime.now().toIso8601String(),
          },
          permissions: [
            aw.Permission.read(aw.Role.user(userId)),
            aw.Permission.update(aw.Role.user(userId)),
            aw.Permission.delete(aw.Role.user(userId)),
          ],
        );
        return AppwriteCartItem.fromAppwrite(newDoc);
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi thêm vào giỏ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể thêm vào giỏ: ${_getErrorMessage(e)}');
    }
  }

  Future<AppwriteCartItem?> updateCartItemQuantity({
    required String cartItemId,
    required String userId,
    required int newQuantity,
  }) async {
    if (newQuantity <= 0) {
      await removeItemFromCart(cartItemId: cartItemId, userId: userId);
      return null;
    }
    try {
      final updatedDoc = await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_CARTS_COLLECTION_ID,
        documentId: cartItemId,
        data: {'quantity': newQuantity},
      );
      return AppwriteCartItem.fromAppwrite(updatedDoc);
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật số lượng giỏ hàng: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật số lượng: ${_getErrorMessage(e)}');
    }
  }

  Future<void> removeItemFromCart(
      {required String cartItemId, required String userId}) async {
    try {
      await _databases.deleteDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: USER_CARTS_COLLECTION_ID,
        documentId: cartItemId,
      );
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa khỏi giỏ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể xóa khỏi giỏ: ${_getErrorMessage(e)}');
    }
  }

  Future<void> clearUserCart(String userId) async {
    try {
      List<aw_models.Document> cartItemDocuments = [];
      int offset = 0;
      const int limit = 100;
      aw_models.DocumentList response;
      do {
        response = await _databases.listDocuments(
            databaseId: APPWRITE_DATABASE_ID,
            collectionId: USER_CARTS_COLLECTION_ID,
            queries: [
              aw.Query.equal('userId', userId),
              aw.Query.limit(limit),
              aw.Query.offset(offset),
            ]);
        cartItemDocuments.addAll(response.documents);
        offset += limit;
      } while (response.documents.isNotEmpty && cartItemDocuments.length < response.total);

      for (var itemDoc in cartItemDocuments) {
        await _databases.deleteDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: USER_CARTS_COLLECTION_ID,
          documentId: itemDoc.$id,
        );
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa toàn bộ giỏ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể xóa toàn bộ giỏ: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Document> createOrder({
    String? appwriteUserId,
    required String customerEmail,
    required Map<String, dynamic> orderData,
  }) async {
    try {
      Map<String, dynamic> finalOrderData = {
        ...orderData,
        'customerEmail': customerEmail,
      };
      if (appwriteUserId != null && finalOrderData['userId'] == null) {
        finalOrderData['userId'] = appwriteUserId;
      }
      List<String> docPermissions = [];
      if (finalOrderData['userId'] != null) {
        docPermissions.addAll([
          aw.Permission.read(aw.Role.user(finalOrderData['userId'])),
          aw.Permission.update(aw.Role.user(finalOrderData['userId'])),
        ]);
      } else {
        docPermissions.add(aw.Permission.read(aw.Role.any()));
      }
      // Admin team luôn có quyền truy cập
      // Kiểm tra sự tồn tại của team trước khi gán quyền
      try {
        await _teams.get(teamId: TEAM_ID_ADMINS); // Sử dụng _teams.get
        docPermissions.addAll([
          aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)),
        ]);
      } catch (e) {
        developer.log("Team '$TEAM_ID_ADMINS' not found or not accessible when creating order, skipping team permissions. Error: ${_getErrorMessage(e)}", name: "AppwriteService.Permissions");
      }


      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: finalOrderData,
        permissions: docPermissions,
      );
      developer.log('Order created: ${document.$id} for email ${customerEmail} (User ID: ${finalOrderData['userId'] ?? "Guest"})', name: 'AppwriteService.CreateOrder');
      await createOrderStatusHistoryRecord(
          orderId: document.$id,
          status: finalOrderData['orderStatus'] ?? 'pending_confirmation',
          description: 'Đơn hàng đã được tạo.',
          userIdForPermission: finalOrderData['userId']);
      return document;
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi tạo đơn hàng: ${e.message ?? e.toString()} (Code: ${e.code}, Type: ${e.type}) \nPayload: $orderData', name: 'AppwriteService.Error');
      throw Exception('Không thể tạo đơn hàng: ${e.message ?? "Lỗi không xác định từ Appwrite."}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi tạo đơn hàng: ${e.toString()} \nPayload: $orderData', name: 'AppwriteService.Error');
      throw Exception('Không thể tạo đơn hàng: ${e.toString()}');
    }
  }

  Future<aw_models.Document> createOrderItemWithReturn({
    String? appwriteUserId,
    required Map<String, dynamic> orderItemData,
  }) async {
    try {
      List<String> docPermissions = [];
      if (appwriteUserId != null) {
        docPermissions.add(aw.Permission.read(aw.Role.user(appwriteUserId)));
      } else {
        docPermissions.add(aw.Permission.read(aw.Role.any()));
      }
      // Kiểm tra sự tồn tại của team trước khi gán quyền
      try {
        await _teams.get(teamId: TEAM_ID_ADMINS);
        docPermissions.add(aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)));
      } catch (e) {
        developer.log("Team '$TEAM_ID_ADMINS' not found or not accessible when creating order item, skipping team read permission. Error: ${_getErrorMessage(e)}", name: "AppwriteService.Permissions");
      }


      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDER_ITEMS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: orderItemData,
        permissions: docPermissions,
      );
      developer.log('OrderItem created: ${document.$id} for order ${orderItemData['orderId']}', name: 'AppwriteService.CreateOrderItem');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo chi tiết đơn hàng: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tạo chi tiết đơn hàng: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.DocumentList> getOrdersForUserPaginated(String userId, int limit, int offset) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        queries: [
          aw.Query.equal('userId', userId),
          aw.Query.orderDesc('\$createdAt'),
          aw.Query.limit(limit),
          aw.Query.offset(offset),
        ],
      );
      return response;
    } catch (e) {
      developer.log('Lỗi lấy đơn hàng (paginated) cho user $userId: ${_getErrorMessage(e)}', name: 'AppwriteService.GetOrdersPaginated');
      rethrow;
    }
  }

  Future<AppwriteOrder?> getSpecificOrderDetails(String orderId, {String? userId}) async {
    try {
      final orderDoc = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        documentId: orderId,
      );
      final items = await getOrderItemsForOrder(orderId);
      return AppwriteOrder.fromAppwrite(orderDoc, orderItems: items);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi lấy chi tiết đơn hàng $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      if (e.code == 404) return null;
      throw Exception('Không thể tải chi tiết đơn hàng: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi lấy chi tiết đơn hàng $orderId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải chi tiết đơn hàng: ${e.toString()}');
    }
  }

  Future<List<AppwriteOrderItem>> getOrderItemsForOrder(String orderId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDER_ITEMS_COLLECTION_ID,
        queries: [aw.Query.equal('orderId', orderId), aw.Query.limit(100)],
      );
      return response.documents.map((doc) => AppwriteOrderItem.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy chi tiết sản phẩm cho đơn hàng $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return [];
    }
  }

  Future<List<AppwriteOrderStatusHistory>> getOrderStatusHistory(String orderId, {String? userId}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDER_STATUS_HISTORY_COLLECTION_ID,
        queries: [
          aw.Query.equal('orderId', orderId),
          aw.Query.orderDesc('timestamp')
        ],
      );
      return response.documents.map((doc) => AppwriteOrderStatusHistory.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy lịch sử trạng thái đơn hàng $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải lịch sử trạng thái đơn hàng: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Document?> createOrderStatusHistoryRecord({
    required String orderId,
    required String status,
    String? description,
    String? userIdForPermission,
  }) async {
    try {
      List<String> permissions = [];
      // Kiểm tra sự tồn tại của team trước khi gán quyền
      try {
        await _teams.get(teamId: TEAM_ID_ADMINS);
        permissions.add(aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)));
      } catch (e) {
        developer.log("Team '$TEAM_ID_ADMINS' not found or not accessible when creating order status history, skipping team read permission. Error: ${_getErrorMessage(e)}", name: "AppwriteService.Permissions");
      }

      if (userIdForPermission != null) {
        permissions.add(aw.Permission.read(aw.Role.user(userIdForPermission)));
      }
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDER_STATUS_HISTORY_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {
          'orderId': orderId,
          'status': status,
          if (description != null) 'description': description,
          'timestamp': DateTime.now().toIso8601String(),
        },
        permissions: permissions.isNotEmpty ? permissions : null, // Chỉ truyền permissions nếu có
      );
      developer.log('OrderStatusHistory record created for order $orderId, status $status', name: 'AppwriteService.Info');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo bản ghi lịch sử trạng thái cho order $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return null;
    }
  }

  Future<aw_models.Document?> validateDiscountCode(String code) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        queries: [
          aw.Query.equal('code', code.toUpperCase()),
          aw.Query.equal('isActive', true),
          aw.Query.limit(1)
        ],
      );
      if (response.documents.isNotEmpty) {
        final discountDoc = response.documents.first;
        final expiryDateString = discountDoc.data['expiryDate'] as String?;
        if (expiryDateString != null) {
          final expiryDate = DateTime.tryParse(expiryDateString);
          if (expiryDate != null && expiryDate.isBefore(DateTime.now())) {
            developer.log("Mã giảm giá '$code' đã hết hạn.", name: 'AppwriteService.Info');
            return null;
          }
        }
        final usageLimitTotal = (discountDoc.data['usageLimitTotal'] as num?)?.toInt() ?? 0;
        final currentUsageTotal = (discountDoc.data['currentUsageTotal'] as num?)?.toInt() ?? 0;
        if (usageLimitTotal > 0 && currentUsageTotal >= usageLimitTotal) {
          developer.log("Mã giảm giá '$code' đã hết lượt sử dụng.", name: 'AppwriteService.Info');
          return null;
        }
        return discountDoc;
      }
      return null;
    } catch (e) {
      developer.log('AppwriteService: Lỗi kiểm tra mã giảm giá "$code": ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return null;
    }
  }

  Future<void> incrementDiscountCodeUsage(String documentId) async {
    try {
      final aw_models.Document discountDoc = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        documentId: documentId,
      );
      final int currentUsage = (discountDoc.data['currentUsageTotal'] as num?)?.toInt() ?? 0;
      final int newUsage = currentUsage + 1;
      await _databases.updateDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: DISCOUNT_CODES_COLLECTION_ID,
          documentId: documentId,
          data: {'currentUsageTotal': newUsage});
      developer.log('AppwriteService: Cập nhật lượt sử dụng mã giảm giá (ID: $documentId) thành $newUsage', name: 'AppwriteService.Info');
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật lượt sử dụng mã giảm giá (ID: $documentId): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
    }
  }

  Future<Map<String, dynamic>> adminListCoupons({int limit = 25, int offset = 0}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        queries: [
          aw.Query.limit(limit),
          aw.Query.offset(offset),
          aw.Query.orderDesc('\$createdAt'),
        ],
      );
      final coupons = response.documents
          .map((doc) => AppwriteCoupon.fromAppwrite(doc))
          .toList();
      return {'coupons': coupons, 'total': response.total};
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách coupons (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<AppwriteCoupon?> adminGetCouponDetails(String couponId) async {
    try {
      final document = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        documentId: couponId,
      );
      return AppwriteCoupon.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) return null;
      developer.log('AppwriteService: Lỗi lấy chi tiết coupon $couponId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi lấy coupon $couponId (admin): ${e.toString()}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<AppwriteCoupon?> adminCreateCoupon(Map<String, dynamic> couponData) async {
    try {
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: couponData,
        permissions: [
          aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.delete(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.read(aw.Role.any()),
        ],
      );
      developer.log('Admin: Coupon created with ID: ${document.$id}', name: 'AppwriteService.Admin');
      return AppwriteCoupon.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi tạo coupon (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      if (e.type == 'document_already_exists' || (e.message?.toLowerCase().contains('code') == true && e.message?.toLowerCase().contains('already exists') == true)) {
        throw Exception('Mã giảm giá "${couponData['code']}" đã tồn tại.');
      }
      throw Exception('Lỗi tạo mã giảm giá: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi tạo coupon (admin): ${e.toString()}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi tạo mã giảm giá: ${e.toString()}');
    }
  }

  Future<bool> adminUpdateCoupon(String couponId, Map<String, dynamic> updateData) async {
    try {
      await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: DISCOUNT_CODES_COLLECTION_ID,
        documentId: couponId,
        data: updateData,
      );
      developer.log('Admin: Coupon $couponId updated.', name: 'AppwriteService.Admin');
      return true;
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật coupon $couponId: ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi cập nhật mã giảm giá: ${_getErrorMessage(e)}');
    }
  }

  // --- Customer Support Chat Functions ---
  Future<aw_models.Document?> createSupportMessage({
    required String senderId,
    required String receiverId,
    required String conversationId,
    String? messageContent,
    String? imageFileId,
    required String messageType,
    String? senderName,
  }) async {
    try {
      final messageData = {
        'senderId': senderId,
        'receiverId': receiverId,
        'conversationId': conversationId,
        'timestamp': DateTime.now().toIso8601String(),
        'threadId': conversationId,
        'senderName': senderName ?? senderId,
        'isSentByAdmin': senderId == SPECIFIC_ADMIN_USER_ID,
        'messageText': messageType == 'text' ? messageContent : null,
        'imageUrl': messageType == 'image' ? imageFileId : null,
        'isReadByAdmin': receiverId == SPECIFIC_ADMIN_USER_ID ? false : true,
        'isReadByUser': receiverId != SPECIFIC_ADMIN_USER_ID ? false : true,
      };
      messageData.removeWhere((key, value) => value == null && (key == 'messageText' || key == 'imageUrl'));
      if (messageType == 'text' && (messageContent == null || messageContent.isEmpty) && (imageFileId == null || imageFileId.isEmpty) ) {
        developer.log('Attempting to send empty message for conversation $conversationId', name: 'AppwriteService.SupportChat.Warning');
        // return null; // Hoặc throw lỗi nếu muốn chặn gửi tin nhắn rỗng hoàn toàn
      }

      List<String> permissions = [
        aw.Permission.read(aw.Role.user(senderId)),
        aw.Permission.update(aw.Role.user(senderId)),
        aw.Permission.delete(aw.Role.user(senderId)),
      ];

      if (receiverId == SPECIFIC_ADMIN_USER_ID) {
        permissions.add(aw.Permission.read(aw.Role.user(SPECIFIC_ADMIN_USER_ID)));
        permissions.add(aw.Permission.update(aw.Role.user(SPECIFIC_ADMIN_USER_ID)));
      } else {
        permissions.add(aw.Permission.read(aw.Role.user(receiverId)));
      }
      // Tạm thời bỏ qua quyền team để debug lỗi 401
      // try {
      //   await _teams.get(teamId: TEAM_ID_ADMINS); // Kiểm tra team tồn tại
      //   permissions.add(aw.Permission.read(aw.Role.team(TEAM_ID_ADMINS)));
      //   permissions.add(aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)));
      // } catch (e) {
      //   developer.log("Team '$TEAM_ID_ADMINS' not found or not accessible, skipping team permissions for message. Error: ${_getErrorMessage(e)}", name: "AppwriteService.Permissions");
      // }

      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: messageData,
        permissions: permissions.isNotEmpty ? permissions : null, // Đảm bảo permissions không rỗng
      );
      developer.log('Support message created: ${document.$id} by $senderId to $receiverId in $conversationId', name: 'AppwriteService.SupportChat');
      return document;
    } catch (e) {
      developer.log('Lỗi tạo tin nhắn hỗ trợ: ${_getErrorMessage(e)}', name: 'AppwriteService.SupportChat.Error');
      throw Exception('Không thể gửi tin nhắn: ${_getErrorMessage(e)}');
    }
  }

  Future<List<aw_models.Document>> getSupportMessages(String conversationId, {int limit = 50, int offset = 0}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
        queries: [
          aw.Query.equal('conversationId', conversationId),
          aw.Query.orderAsc('timestamp'),
          aw.Query.limit(limit),
          aw.Query.offset(offset),
        ],
      );
      return response.documents;
    } catch (e) {
      developer.log('Lỗi lấy tin nhắn hỗ trợ cho $conversationId: ${_getErrorMessage(e)}', name: 'AppwriteService.SupportChat.Error');
      throw Exception('Không thể tải tin nhắn: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.File> uploadChatImage(XFile imageFile) async {
    try {
      return uploadImageToBucket(imageFile, CHAT_IMAGES_BUCKET_ID);
    } catch (e) {
      developer.log('Lỗi upload ảnh chat: ${_getErrorMessage(e)}', name: 'AppwriteService.UploadChatImage.Error');
      throw Exception('Không thể tải lên ảnh: ${_getErrorMessage(e)}');
    }
  }

  String getChatImageViewUrl(String fileId) {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId;
    }
    return getImageViewUrl(CHAT_IMAGES_BUCKET_ID, fileId);
  }

  Future<List<Map<String, dynamic>>> getAdminSupportConversationsSummary({int limit = 50, int offset = 0}) async {
    try {
      List<aw_models.Document> allRelatedMessages = [];

      final receivedMessagesResponse = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
        queries: [
          aw.Query.equal('receiverId', SPECIFIC_ADMIN_USER_ID),
          aw.Query.orderDesc('timestamp'),
          aw.Query.limit(1000)
        ],
      );
      allRelatedMessages.addAll(receivedMessagesResponse.documents);

      final sentMessagesResponse = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
        queries: [
          aw.Query.equal('senderId', SPECIFIC_ADMIN_USER_ID),
          aw.Query.orderDesc('timestamp'),
          aw.Query.limit(1000)
        ],
      );
      allRelatedMessages.addAll(sentMessagesResponse.documents);

      Map<String, Map<String, dynamic>> conversationsMap = {};
      for (var doc in allRelatedMessages) {
        final String convId = doc.data['conversationId'] ?? doc.data['threadId'] ?? doc.$id;

        if (!conversationsMap.containsKey(convId) ||
            (DateTime.tryParse(doc.data['timestamp'])?.isAfter(DateTime.tryParse(conversationsMap[convId]!['lastMessageTimestamp']) ?? DateTime.fromMicrosecondsSinceEpoch(0)) ?? false)) {

          String otherPartyId;
          if (doc.data['senderId'] == SPECIFIC_ADMIN_USER_ID) {
            otherPartyId = doc.data['receiverId'];
          } else {
            otherPartyId = doc.data['senderId'];
          }

          String otherPartyName = doc.data['senderId'] == SPECIFIC_ADMIN_USER_ID ? (doc.data['receiverName'] ?? otherPartyId) : (doc.data['senderName'] ?? otherPartyId);

          if (otherPartyName == otherPartyId || otherPartyName.isEmpty) {
            try {
              final userProfile = await getUserProfile(otherPartyId);
              if (userProfile != null) {
                otherPartyName = userProfile.fullName;
              }
            } catch (_) {}
          }

          bool adminHasUnread = false;
          if (doc.data['receiverId'] == SPECIFIC_ADMIN_USER_ID && !(doc.data['isReadByAdmin'] as bool? ?? true)){
            adminHasUnread = true;
          }

          conversationsMap[convId] = {
            'conversationId': convId,
            'lastMessage': doc.data['messageText'] ?? (doc.data['imageUrl'] != null && (doc.data['imageUrl'] as String).isNotEmpty ? '[Hình ảnh]' : '[Tin nhắn trống]'),
            'lastMessageTimestamp': doc.data['timestamp'],
            'otherUserId': otherPartyId,
            'otherUserName': otherPartyName,
            'adminUnreadCount': adminHasUnread ? 1 : 0,
          };
        } else if (conversationsMap.containsKey(convId)) {
          if (doc.data['receiverId'] == SPECIFIC_ADMIN_USER_ID && !(doc.data['isReadByAdmin'] as bool? ?? true)){
            conversationsMap[convId]!['adminUnreadCount'] = (conversationsMap[convId]!['adminUnreadCount'] as int? ?? 0) + 1;
          }
        }
      }

      List<Map<String, dynamic>> sortedConversations = conversationsMap.values.toList();
      sortedConversations.sort((a, b) => (b['lastMessageTimestamp'] as String).compareTo(a['lastMessageTimestamp'] as String));

      int endIndex = (offset + limit).clamp(0, sortedConversations.length);
      int startIndex = offset.clamp(0, endIndex);
      return sortedConversations.sublist(startIndex, endIndex);

    } catch (e) {
      developer.log('Lỗi lấy danh sách hội thoại (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminSupportChat');
      throw Exception('Không thể tải danh sách hội thoại: ${_getErrorMessage(e)}');
    }
  }

  Future<void> markConversationAsReadByAdmin(String conversationId) async {
    try {
      final unreadMessages = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
        queries: [
          aw.Query.equal('conversationId', conversationId),
          aw.Query.equal('receiverId', SPECIFIC_ADMIN_USER_ID),
          aw.Query.equal('isReadByAdmin', false),
          aw.Query.limit(100)
        ],
      );

      for (var messageDoc in unreadMessages.documents) {
        await _databases.updateDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: SUPPORT_MESSAGES_COLLECTION_ID,
          documentId: messageDoc.$id,
          data: {'isReadByAdmin': true},
        );
      }
      developer.log("Đã đánh dấu cuộc hội thoại $conversationId là đã đọc bởi admin.", name: "AppwriteService.MarkRead");
    } catch (e) {
      developer.log("Lỗi đánh dấu cuộc hội thoại $conversationId đã đọc: ${_getErrorMessage(e)}", name: "AppwriteService.MarkRead.Error");
    }
  }

  // --- Admin: User Management ---
  Future<Map<String, dynamic>> adminListUsers({int offset = 0, int limit = 25, String? searchQuery}) async {
    developer.log("AppwriteService: adminListUsers (direct SDK - not recommended for client). Search: $searchQuery", name: "AppwriteService.Admin");
    try {
      developer.log("AppwriteService: adminListUsers - Global user listing requires server-side SDK or Cloud Function.", name: "AppwriteService.Admin.Warning");
      return {'users': [], 'total': 0};
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi gọi cloud function listUsers: ${e.toString()}', name: 'AppwriteService.Error');
      return {'users': [], 'total': 0};
    }
  }

  Future<bool> adminUpdateUserStatus(String userId, bool newStatus) async {
    developer.log("AppwriteService: adminUpdateUserStatus for $userId (direct SDK - not recommended).", name: "AppwriteService.Admin");
    try {
      developer.log("AppwriteService: adminUpdateUserStatus - Requires server-side SDK or Cloud Function.", name: "AppwriteService.Admin.Warning");
      return false;
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi gọi cloud function updateUserStatus: ${e.toString()}', name: 'AppwriteService.Error');
      return false;
    }
  }

  Future<bool> adminUpdateUserInfo({ required String userId, String? newName, String? newEmail, String? newPhone, Map<String, dynamic>? newPrefs, List<String>? newLabels}) async {
    developer.log("AppwriteService: adminUpdateUserInfo for $userId (direct SDK - not recommended).", name: "AppwriteService.Admin");
    try {
      developer.log("AppwriteService: adminUpdateUserInfo - Requires server-side SDK or Cloud Function.", name: "AppwriteService.Admin.Warning");
      return false;
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi gọi cloud function updateUserInfo: ${e.toString()}', name: 'AppwriteService.Error');
      return false;
    }
  }

  // --- Admin: Product Management ---
  Future<Map<String, dynamic>> adminListProducts({ int offset = 0, int limit = 20, String? searchQuery, String? categoryIdFilter }) async {
    try {
      List<String> queries = [
        aw.Query.limit(limit),
        aw.Query.offset(offset),
        aw.Query.orderDesc('\$createdAt'),
      ];
      if (searchQuery != null && searchQuery.isNotEmpty) {
        queries.add(aw.Query.search('name', searchQuery));
      }
      if (categoryIdFilter != null && categoryIdFilter.isNotEmpty) {
        queries.add(aw.Query.equal('categoryId', categoryIdFilter));
      }
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        queries: queries,
      );
      final productsData = response.documents.map((doc) {
        final data = doc.data;
        data['\$id'] = doc.$id; data['\$createdAt'] = doc.$createdAt;
        data['\$updatedAt'] = doc.$updatedAt; data['\$permissions'] = doc.$permissions;
        return data;
      }).toList();
      return {'products': productsData, 'total': response.total};
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách products (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<aw_models.Document?> adminCreateProduct(Map<String, dynamic> productData) async {
    try {
      double discountPercentage = (productData['discountPercentage'] as num?)?.toDouble() ?? 0.0;
      productData['isPromotional'] = discountPercentage > 0 && discountPercentage <= 50;
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        documentId: productData['app_productId'] ?? aw.ID.unique(),
        data: productData,
        permissions: [
          aw.Permission.read(aw.Role.any()),
          aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.delete(aw.Role.team(TEAM_ID_ADMINS)),
        ],
      );
      developer.log('Admin: Product created with ID: ${document.$id}', name: 'AppwriteService.Admin');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo product (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi tạo sản phẩm (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Document?> adminUpdateProduct(String productDocumentId, Map<String, dynamic> productUpdateData) async {
    try {
      if (productUpdateData.containsKey('discountPercentage')) {
        double discountPercentage = (productUpdateData['discountPercentage'] as num?)?.toDouble() ?? 0.0;
        productUpdateData['isPromotional'] = discountPercentage > 0 && discountPercentage <= 50;
        if (!(discountPercentage > 0 && discountPercentage <= 50)) {
          productUpdateData['discountTag'] = null;
        }
      }
      final document = await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        documentId: productDocumentId,
        data: productUpdateData,
      );
      developer.log('Admin: Product updated for ID: ${document.$id}', name: 'AppwriteService.Admin');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật product $productDocumentId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi cập nhật sản phẩm (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<bool> adminDeleteProduct(String productDocumentId) async {
    try {
      final productDoc = await _databases.getDocument(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: PRODUCTS_COLLECTION_ID,
          documentId: productDocumentId);
      final imageUrlToDelete = productDoc.data['imageUrl'] as String?;
      final moreImageUrlsToDelete = List<String>.from(productDoc.data['moreImageUrls'] ?? []);
      await _databases.deleteDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: PRODUCTS_COLLECTION_ID,
        documentId: productDocumentId,
      );
      developer.log('Admin: Product document deleted for ID: $productDocumentId', name: 'AppwriteService.Admin');
      if (imageUrlToDelete != null && imageUrlToDelete.isNotEmpty && !(imageUrlToDelete.startsWith('http://') || imageUrlToDelete.startsWith('https://'))) {
        await deleteImageFromBucket(PRODUCT_IMAGES_BUCKET_ID, imageUrlToDelete);
      }
      for (String fileIdOrUrl in moreImageUrlsToDelete) {
        if (fileIdOrUrl.isNotEmpty && !(fileIdOrUrl.startsWith('http://') || fileIdOrUrl.startsWith('https://'))) {
          await deleteImageFromBucket(PRODUCT_IMAGES_BUCKET_ID, fileIdOrUrl);
        }
      }
      return true;
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa product $productDocumentId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi xóa sản phẩm (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<Map<String, dynamic>> adminListCategories() async {
    try {
      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: CATEGORIES_COLLECTION_ID,
        queries: [aw.Query.orderAsc('name')],
      );
      final categoriesData = response.documents.map((doc) {
        final data = doc.data;
        data['\$id'] = doc.$id;
        return data;
      }).toList();
      return {'categories': categoriesData, 'total': response.total};
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách categories (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<aw_models.Document?> adminCreateCategory(String name, String? iconIdentifier) async {
    try {
      String categoryId = name.toLowerCase().replaceAll(' ', '_').replaceAll(RegExp(r'[^\w-]'), '');
      final existingCategory = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: CATEGORIES_COLLECTION_ID,
          queries: [aw.Query.equal('categoryId', categoryId)]);
      if (existingCategory.documents.isNotEmpty) {
        throw Exception('Category ID "$categoryId" (tạo từ tên "$name") đã tồn tại.');
      }
      final document = await _databases.createDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: CATEGORIES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {'name': name, 'iconIdentifier': iconIdentifier, 'categoryId': categoryId},
        permissions: [
          aw.Permission.read(aw.Role.any()),
          aw.Permission.update(aw.Role.team(TEAM_ID_ADMINS)),
          aw.Permission.delete(aw.Role.team(TEAM_ID_ADMINS)),
        ],
      );
      developer.log('Admin: Category created with ID: ${document.$id}', name: 'AppwriteService.Admin');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo category (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi tạo danh mục (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Document?> adminUpdateCategory(String categoryDocumentId, {String? name, String? iconIdentifier}) async {
    Map<String, dynamic> dataToUpdate = {};
    if (name != null) dataToUpdate['name'] = name;
    if (iconIdentifier != null) dataToUpdate['iconIdentifier'] = iconIdentifier;
    if (dataToUpdate.isEmpty) {
      final doc = await _databases.getDocument(databaseId: APPWRITE_DATABASE_ID, collectionId: CATEGORIES_COLLECTION_ID, documentId: categoryDocumentId);
      return doc;
    }
    try {
      final document = await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: CATEGORIES_COLLECTION_ID,
        documentId: categoryDocumentId,
        data: dataToUpdate,
      );
      developer.log('Admin: Category updated for ID: ${document.$id}', name: 'AppwriteService.Admin');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật category $categoryDocumentId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi cập nhật danh mục (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<bool> adminDeleteCategory(String categoryDocumentId) async {
    try {
      await _databases.deleteDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: CATEGORIES_COLLECTION_ID,
        documentId: categoryDocumentId,
      );
      developer.log('Admin: Category deleted for ID: $categoryDocumentId', name: 'AppwriteService.Admin');
      return true;
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa category $categoryDocumentId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi xóa danh mục (admin): ${_getErrorMessage(e)}');
    }
  }

  Future<Map<String, dynamic>> adminListOrders({ int offset = 0, int limit = 20, String? startDate, String? endDate, String? statusFilter}) async {
    try {
      List<String> queries = [
        aw.Query.limit(limit),
        aw.Query.offset(offset),
        aw.Query.orderDesc('\$createdAt'),
      ];
      if (startDate != null) queries.add(aw.Query.greaterThanEqual('\$createdAt', DateTime.parse(startDate).toIso8601String()));
      if (endDate != null) queries.add(aw.Query.lessThanEqual('\$createdAt', DateTime.parse(endDate).add(const Duration(days: 1)).toIso8601String()));
      if (statusFilter != null && statusFilter.isNotEmpty) queries.add(aw.Query.equal('orderStatus', statusFilter));

      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        queries: queries,
      );
      final ordersData = response.documents.map((doc) {
        final data = doc.data;
        data['\$id'] = doc.$id; data['\$createdAt'] = doc.$createdAt;
        data['\$updatedAt'] = doc.$updatedAt; data['\$permissions'] = doc.$permissions;
        return data;
      }).toList();
      return {'orders': ordersData, 'total': response.total};
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách đơn hàng (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> adminGetOrderDetail(String orderId) async {
    try {
      final orderDoc = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        documentId: orderId,
      );
      final items = await getOrderItemsForOrder(orderId);
      final statusHistory = await getOrderStatusHistory(orderId);
      final orderDataMap = orderDoc.data;
      orderDataMap['\$id'] = orderDoc.$id; orderDataMap['\$createdAt'] = orderDoc.$createdAt;
      orderDataMap['\$updatedAt'] = orderDoc.$updatedAt; orderDataMap['\$permissions'] = orderDoc.$permissions;
      return {
        'order': orderDataMap,
        'items': items.map((item) => item.toJson()..['id'] = item.id ..['orderId'] = item.orderId).toList(),
        'statusHistory': statusHistory.map((sh) => {
          'id': sh.id, 'orderId': sh.orderId, 'status': sh.status,
          'description': sh.description, 'timestamp': sh.timestamp.toIso8601String(),
          'displayStatus': sh.displayStatus
        }).toList(),
      };
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) return null;
      developer.log('AppwriteService: Lỗi lấy chi tiết đơn hàng $orderId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi lấy chi tiết đơn hàng $orderId (admin): ${e.toString()}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<bool> adminUpdateOrderStatus({ required String orderId, required String newStatus, String? adminNotes, String? executorAdminId}) async {
    try {
      await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        documentId: orderId,
        data: {'orderStatus': newStatus},
      );
      String description = 'Admin ($executorAdminId) đã cập nhật trạng thái.';
      if (adminNotes != null && adminNotes.isNotEmpty) {
        description += ' Ghi chú: $adminNotes';
      }
      String? orderUserId;
      try {
        final orderDoc = await _databases.getDocument(databaseId: APPWRITE_DATABASE_ID, collectionId: ORDERS_COLLECTION_ID, documentId: orderId);
        orderUserId = orderDoc.data['userId'] as String?;
      } catch (e) {
        developer.log("Could not fetch order $orderId to get userId for status history: $e", name: "AppwriteService.Admin");
      }
      await createOrderStatusHistoryRecord(
          orderId: orderId, status: newStatus, description: description, userIdForPermission: orderUserId);
      return true;
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật trạng thái đơn hàng $orderId (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      return false;
    }
  }

  Future<Map<String, dynamic>> adminGetSimpleDashboardMetrics() async {
    try {
      final userProfilesResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: USER_PROFILES_COLLECTION_ID,
          queries: [aw.Query.limit(1)]);
      final totalUsers = userProfilesResponse.total;
      final ordersResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID,
          collectionId: ORDERS_COLLECTION_ID,
          queries: [aw.Query.limit(1)]);
      final totalOrders = ordersResponse.total;
      return {
        'totalUsers': totalUsers,
        'newUsersLast7Days': 0,
        'totalOrders': totalOrders,
        'totalRevenue': 0.0,
        'topSellingProducts': [],
      };
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy simple dashboard metrics (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<void> markOrderAsPointsAwarded(String orderId) async {
    try {
      await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        documentId: orderId,
        data: {'loyaltyPointsAwarded': true},
      );
      developer.log('Order $orderId marked as loyaltyPointsAwarded=true.', name: 'AppwriteService.Info');
    } catch (e) {
      developer.log('AppwriteService: Error marking order $orderId as points awarded: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
    }
  }
}
