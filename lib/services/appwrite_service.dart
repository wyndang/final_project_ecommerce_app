import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:appwrite/enums.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:developer' as developer;

// Import models
import 'package:final_project/models/appwrite_category.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_review.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_user_profile.dart';
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'package:final_project/models/appwrite_tour.dart'; // THÊM IMPORT TOUR
// THÊM IMPORT NÀY:
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/models/appwrite_tour_availability.dart';
// Import constants from main.dart
import 'package:final_project/main.dart' as main_constants;

const String SPECIFIC_ADMIN_USER_ID = "682600e02e725e694e8b";

// Thêm hàm helper này nếu nó chưa có (hoặc đã có ở file khác)
String _normalizeTextForSearch(String text) {
  String normalizedText = text.toLowerCase();
  normalizedText = normalizedText.replaceAll(RegExp(r'[àáạảãâầấậẩẫăằắặẳẵ]'), 'a');
  normalizedText = normalizedText.replaceAll(RegExp(r'[èéẹẻẽêềếệểễ]'), 'e');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ìíịỉĩ]'), 'i');
  normalizedText = normalizedText.replaceAll(RegExp(r'[òóọỏõôồốộổỗơờớợởỡ]'), 'o');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ùúụủũưừứựửữ]'), 'u');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ỳýỵỷỹ]'), 'y');
  normalizedText = normalizedText.replaceAll(RegExp(r'[đ]'), 'd');
  return normalizedText.trim();
}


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
  final String databaseId;
  final String bookingsCollectionId;

  AppwriteService({
    required aw.Databases databases,
    required aw.Account account,
    required aw.Storage storage,
    required aw.Functions functions,
    required aw.Teams teams,
    required this.databaseId,
    required this.bookingsCollectionId,
  })  : _databases = databases,
        _account = account,
        _storage = storage,
        _functions = functions,
        _teams = teams;

  static const String YOUR_CONSOLIDATED_FUNCTION_ID = '68298013000a6e469fbc';

  String _getErrorMessage(dynamic e) {
    if (e is aw.AppwriteException) {
      return "AppwriteException: ${e.message} (Code: ${e.code}, Type: ${e.type}, Response: ${e.response})";
    }
    return e.toString();
  }

  // =======================================================================
  // === BẮT ĐẦU PHẦN TỐI ƯU HIỆU SUẤT ======================================
  // =======================================================================

  /// Fetches all order items for a given list of order IDs in a single batched request.
  /// This is much more efficient than fetching items for each order individually.
  Future<List<AppwriteOrderItem>> getOrderItemsForOrderList(List<String> orderIds) async {
    if (orderIds.isEmpty) return [];
    try {
      List<AppwriteOrderItem> allItems = [];
      // Appwrite's 'equal' query supports up to 100 values in the array.
      // We process the order IDs in chunks of 100 to handle any number of orders.
      for (var i = 0; i < orderIds.length; i += 100) {
        final chunk = orderIds.sublist(i, i + 100 > orderIds.length ? orderIds.length : i + 100);

        final response = await _databases.listDocuments(
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.ORDER_ITEMS_COLLECTION_ID,
          queries: [
            aw.Query.equal('orderId', chunk),
            // Fetch up to the maximum limit per call for efficiency.
            // Appwrite's default limit is 25, so we must increase it.
            aw.Query.limit(5000)
          ],
        );
        allItems.addAll(response.documents.map((doc) => AppwriteOrderItem.fromAppwrite(doc)));
      }
      return allItems;
    } catch (e) {
      developer.log('AppwriteService: Error fetching batch order items: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return []; // Return empty list on error to prevent crashes.
    }
  }

  /// Marks an order as having loyalty points awarded via a direct database update.
  /// This replaces the previous cloud function call.
  Future<void> markOrderAsPointsAwarded(String orderId) async {
    try {
      await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: orderId,
        data: {'loyaltyPointsAwarded': true},
      );
      developer.log('Order $orderId marked as loyaltyPointsAwarded=true via direct DB update.', name: 'AppwriteService.Info');
    } catch (e) {
      developer.log('AppwriteService: Error marking order $orderId as points awarded via DB update: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      // We rethrow the exception so the calling provider can handle it if necessary.
      rethrow;
    }
  }

  // =======================================================================
  // === KẾT THÚC PHẦN TỐI ƯU HIỆU SUẤT =====================================
  // =======================================================================

  Future<Map<String, dynamic>> adminListProducts({
    int offset = 0,
    int limit = 25,
    String? searchQuery,
    String? categoryIdFilter,
  }) async {
    try {
      List<String> finalQueries = [];

      if (searchQuery != null && searchQuery.isNotEmpty) {
        if (searchQuery.length >= 2) {
          final normalizedQuery = _normalizeTextForSearch(searchQuery);
          finalQueries.add(aw.Query.search('name', normalizedQuery));
        }
      }

      if (categoryIdFilter != null && categoryIdFilter.isNotEmpty) {
        finalQueries.add(aw.Query.equal('categoryId', categoryIdFilter));
      }

      finalQueries.add(aw.Query.orderDesc('\$createdAt'));
      finalQueries.add(aw.Query.limit(limit));
      finalQueries.add(aw.Query.offset(offset));

      developer.log('AppwriteService.adminListProducts: Querying with: ${finalQueries.join(", ")}', name: 'AppwriteService.Admin');

      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        queries: finalQueries,
      );
      final products = response.documents
          .map((doc) => AppwriteProduct.fromAppwrite(doc))
          .toList();

      return {'products': products, 'total': response.total};
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy danh sách sản phẩm (Admin): ${e.message}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<aw_models.Execution> callCloudFunction(String functionIdToCall, String action, Map<String, dynamic> dataPayload) async {
    try {
      developer.log('Gọi cloud function $functionIdToCall với action $action và payload: ${jsonEncode({'action': action, 'data': dataPayload})}', name: 'AppwriteService.CloudFunction');
      final execution = await _functions.createExecution(
        functionId: functionIdToCall,
        body: jsonEncode({'action': action, 'data': dataPayload}),
        method: ExecutionMethod.pOST,
      );
      developer.log('Cloud function $functionIdToCall ($action) status: ${execution.status}, statusCode: ${execution.responseStatusCode}, responseBody: ${execution.responseBody}, errors: ${execution.errors}, logs: ${execution.logs}', name: 'AppwriteService.CloudFunction');
      if (execution.status == 'failed') {
        throw Exception('Cloud function execution failed: ${execution.errors.isNotEmpty ? execution.errors : execution.responseBody}');
      }
      if (execution.responseBody.isNotEmpty) {
        try {
          final responseBodyJson = jsonDecode(execution.responseBody);
          if (responseBodyJson is Map && responseBodyJson.containsKey('success') && responseBodyJson['success'] == false) {
            throw Exception('Cloud function returned error: ${responseBodyJson['error'] ?? execution.responseBody}');
          }
        } catch (e) {
          developer.log('Cloud function responseBody parsing error or non-standard response: $e. Full responseBody: ${execution.responseBody}', name: 'AppwriteService.CloudFunction.Response');
        }
      }
      return execution;
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteException khi gọi cloud function $functionIdToCall ($action): ${e.message}', name: 'AppwriteService.CloudFunction.Error');
      throw Exception('Lỗi Appwrite Cloud Function: ${e.message ?? "Lỗi không xác định từ Appwrite"}');
    } catch (e) {
      developer.log('Lỗi gọi cloud function $functionIdToCall ($action): $e', name: 'AppwriteService.CloudFunction.Error');
      throw Exception('Không thể thực thi cloud function: ${e.toString()}');
    }
  }

  Future<AppwriteUserProfile?> getUserProfile(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_PROFILES_COLLECTION_ID,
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_PROFILES_COLLECTION_ID,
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
        ],
      );
      developer.log('UserProfile đã tạo với ID: ${document.$id} cho User: $userId', name: 'AppwriteService.Info');
      return AppwriteUserProfile.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi tạo user profile cho User $userId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      if (e.code == 409) {
        developer.log('UserProfile cho User $userId có thể đã tồn tại (lỗi 409). Thử lấy thông tin hiện có.', name: 'AppwriteService.Info');
        final existingProfile = await getUserProfile(userId);
        if (existingProfile != null) {
          developer.log('Tìm thấy profile đã tồn tại cho user $userId sau lỗi 409.', name: 'AppwriteService.Info');
          return existingProfile;
        } else {
          developer.log('Không tìm thấy profile nào cho user $userId sau lỗi 409. Có thể có vấn đề logic.', name: 'AppwriteService.Warning');
          throw Exception('Hồ sơ người dùng có thể đã tồn tại nhưng không thể truy xuất sau lỗi 409.');
        }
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_PROFILES_COLLECTION_ID,
        documentId: profileDocumentId,
      );
      return AppwriteUserProfile.fromAppwrite(currentProfileDoc);
    }
    try {
      final document = await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_PROFILES_COLLECTION_ID,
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
    return uploadImageToBucket(imageFile, main_constants.AVATARS_BUCKET_ID);
  }

  String getImageViewUrl(String bucketId, String fileId) {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId;
    }
    return "${main_constants.APPWRITE_ENDPOINT}/storage/buckets/$bucketId/files/$fileId/view?project=${main_constants.APPWRITE_PROJECT_ID}";
  }

  String getAvatarViewUrl(String fileId) {
    return getImageViewUrl(main_constants.AVATARS_BUCKET_ID, fileId);
  }

  String getProductImageViewUrl(String fileIdOrUrl) {
    if (fileIdOrUrl.startsWith('http://') || fileIdOrUrl.startsWith('https://')) {
      return fileIdOrUrl;
    }
    return getImageViewUrl(main_constants.PRODUCT_IMAGES_BUCKET_ID, fileIdOrUrl);
  }

  Future<void> deleteImageFromBucket(String bucketId, String fileId) async {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      developer.log("Skipping deletion of full URL ($fileId) from bucket $bucketId.", name: "AppwriteService.DeleteImage");
      return;
    }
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
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.CATEGORIES_COLLECTION_ID,
          queries: [aw.Query.orderAsc('name')]
      );
      return response.documents
          .map((doc) => AppwriteCategory.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy danh mục: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải danh mục: ${_getErrorMessage(e)}');
    }
  }

  Future<List<AppwriteProduct>> getProducts({List<String>? queries}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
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

  Future<Map<String, dynamic>> getProductsWithTotal({List<String>? queriesFromProvider}) async {
    try {
      List<String> finalQueries = queriesFromProvider ?? [];
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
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


  Future<AppwriteProduct?> getProductByAppwriteId(String documentId) async {
    try {
      final response = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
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

  // =======================================================================
  // === ALIAS VÀ CÁC PHƯƠNG THỨC LIÊN QUAN ĐẾN TOUR (Product) =============
  // =======================================================================

  // NEW CORE FUNCTION FOR TOURS
  Future<Map<String, dynamic>> getTourDocumentsAndTotal({List<String>? queriesFromProvider}) async {
    try {
      List<String> finalQueries = queriesFromProvider ?? [];
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID, // Vẫn sử dụng PRODUCTS_COLLECTION_ID
        queries: finalQueries.isNotEmpty ? finalQueries : null,
      );

      // SỬA: Map trực tiếp sang AppwriteTour để đảm bảo kiểu trả về đúng
      final tours = response.documents
          .map((doc) => AppwriteTour.fromAppwrite(doc))
          .toList();

      return {'tours': tours, 'total': response.total}; // Trả về key 'tours' và total
    } catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy Tour (with total): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải Tour: ${_getErrorMessage(e)}');
    }
  }


  // ALIAS for getProductsWithTotal
  Future<Map<String, dynamic>> getToursWithTotal({List<String>? queriesFromProvider}) async {
    // SỬA LỖI: Gọi hàm fetch documents riêng cho Tour để đảm bảo mapping đúng
    return getTourDocumentsAndTotal(queriesFromProvider: queriesFromProvider);
  }

  // ALIAS for getProductByAppwriteId
  // SỬA LỖI: Cần trả về AppwriteTour? để phù hợp với luồng Tour
  Future<AppwriteTour?> getTourByAppwriteId(String documentId) async {
    try {
      final response = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        documentId: documentId,
      );
      // Sử dụng AppwriteTour.fromAppwrite
      return AppwriteTour.fromAppwrite(response);
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) {
        developer.log('AppwriteService: Tour not found ID $documentId', name: 'AppwriteService.Info');
        return null;
      }
      developer.log('AppwriteService: Error fetching tour by ID $documentId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not load tour details: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error fetching tour ID $documentId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Could not load tour details: ${e.toString()}');
    }
  }

  // ALIAS Admin - List Tours
  Future<Map<String, dynamic>> adminListTours({
    int offset = 0,
    int limit = 25,
    String? searchQuery,
    String? categoryId, // FIX: Thêm tham số categoryId bị thiếu
  }) async {
    // SỬ DỤNG LẠI logic của adminListProducts, nhưng fetch tài liệu và map sang Tour
    try {
      List<String> finalQueries = [];

      if (searchQuery != null && searchQuery.isNotEmpty) {
        if (searchQuery.length >= 2) {
          final normalizedQuery = _normalizeTextForSearch(searchQuery);
          finalQueries.add(aw.Query.search('name', normalizedQuery));
        }
      }

      if (categoryId != null && categoryId.isNotEmpty) {
        finalQueries.add(aw.Query.equal('categoryId', categoryId)); // FIX: Dùng 'categoryId'
      }

      finalQueries.add(aw.Query.orderDesc('\$createdAt'));
      finalQueries.add(aw.Query.limit(limit));
      finalQueries.add(aw.Query.offset(offset));

      developer.log('AppwriteService.adminListTours: Querying with: ${finalQueries.join(", ")}', name: 'AppwriteService.Admin');

      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        queries: finalQueries,
      );
      final tours = response.documents
          .map((doc) => AppwriteTour.fromAppwrite(doc)) // FIX: Map sang AppwriteTour
          .toList();

      return {'tours': tours, 'total': response.total};
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi khi lấy danh sách Tour (Admin): ${e.message}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  // ALIAS Admin - Create Tour
  Future<aw_models.Document?> adminCreateTour(Map<String, dynamic> tourData) async {
    // SỬ DỤNG LẠI adminCreateProduct
    return adminCreateProduct(tourData);
  }

  // ALIAS Admin - Update Tour
  Future<aw_models.Document?> adminUpdateTour(String tourDocumentId, Map<String, dynamic> tourUpdateData) async {
    // SỬ DỤNG LẠI adminUpdateProduct
    return adminUpdateProduct(tourDocumentId, tourUpdateData);
  }

  // ALIAS Admin - Delete Tour
  Future<bool> adminDeleteTour(String tourDocumentId) async {
    // SỬ DỤNG LẠI adminDeleteProduct (đã được sửa để dùng getTourByAppwriteId)
    return adminDeleteProduct(tourDocumentId);
  }

  // =======================================================================
  // === KẾT THÚC ALIAS VÀ CÁC PHƯƠNG THỨC LIÊN QUAN ĐẾN TOUR (Product) ====
  // =======================================================================

  Future<List<AppwriteReview>> getReviewsForProduct(String appwriteProductId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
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

  // === THÊM HÀM MỚI (FIX LỖI) ===
  Future<List<AppwriteReview>> getReviewsForProductPaginated(String tourId, int limit, int offset) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
        queries: [
          aw.Query.equal('productId', tourId),
          aw.Query.orderDesc('\$createdAt'),
          aw.Query.limit(limit),
          aw.Query.offset(offset),
        ],
      );
      return response.documents.map((doc) => AppwriteReview.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy reviews (paginated): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải reviews: ${_getErrorMessage(e)}');
    }
  }
  // === KẾT THÚC HÀM MỚI ===


  Future<AppwriteReview?> addReview({
    required String appwriteProductId,
    required String userId,
    required String userName,
    required String comment,
    double? rating,
    String? orderItemId,
  }) async {
    try {
      // Step 1: Create the review as before
      final reviewDocument = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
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

      // Step 2: If an orderItemId is provided, update the 'isReviewed' status for that item
      if (orderItemId != null && orderItemId.isNotEmpty) {
        await _databases.updateDocument(
            databaseId: main_constants.APPWRITE_DATABASE_ID,
            collectionId: main_constants.ORDER_ITEMS_COLLECTION_ID,
            documentId: orderItemId,
            data: {
              'isReviewed': true,
            }
        );
        developer.log('AppwriteService: Updated isReviewed=true for order item $orderItemId', name: 'AppwriteService.Info');
      }

      return AppwriteReview.fromAppwrite(reviewDocument);
    } catch (e) {
      developer.log('AppwriteService: Lỗi thêm review: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not add review: ${_getErrorMessage(e)}');
    }
  }
  Future<AppwriteReview> getReviewById(String reviewId) async {
    try {
      // Sử dụng hằng số từ main.dart mà bạn đã cung cấp
      final document = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
        documentId: reviewId,
      );
      return AppwriteReview.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) {
        developer.log('AppwriteService: Review không tồn tại ID $reviewId', name: 'AppwriteService.Info');
        throw Exception('Review không tìm thấy.');
      }
      developer.log('Lỗi lấy review bằng ID: ${_getErrorMessage(e)}', name: 'AppwriteService');
      throw Exception('Không thể tải review: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('Lỗi không xác định khi lấy review $reviewId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Không thể tải review: ${e.toString()}');
    }
  }
  Future<List<AppwriteAddress>> getUserAddresses(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
        queries: [aw.Query.equal('userId', userId), aw.Query.orderDesc('\$createdAt')],
      );
      return response.documents.map((doc) => AppwriteAddress.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Error fetching addresses: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not load address list: ${_getErrorMessage(e)}');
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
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
      throw Exception('Could not add address: ${_getErrorMessage(e)}');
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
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
      developer.log('AppwriteService: Error updating address: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not update address: ${_getErrorMessage(e)}');
    }
  }

  Future<void> deleteAddress(String addressDocumentId, String userId) async {
    try {
      final profile = await getUserProfile(userId);
      bool wasDefaultInProfile = profile?.defaultShippingAddressId == addressDocumentId;
      await _databases.deleteDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
        documentId: addressDocumentId,
      );
      if (wasDefaultInProfile) {
        await _updateDefaultShippingAddressIdInProfile(userId, null, explicitlySetToNull: true);
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi xóa địa chỉ: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not delete address: ${_getErrorMessage(e)}');
    }
  }

  Future<void> setDefaultAddress(String userId, String addressDocumentId) async {
    try {
      await _clearOtherDefaultAddresses(userId, exceptAddressId: addressDocumentId);
      await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
        documentId: addressDocumentId,
        data: {'isDefault': true},
      );
      await _updateDefaultShippingAddressIdInProfile(userId, addressDocumentId);
    } catch (e) {
      developer.log('AppwriteService: Error setting default address: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not set default address: ${_getErrorMessage(e)}');
    }
  }

  Future<void> _clearOtherDefaultAddresses(String userId, {String? exceptAddressId}) async {
    final addresses = await getUserAddresses(userId);
    for (var addr in addresses) {
      if (addr.id != exceptAddressId && addr.isDefault) {
        await _databases.updateDocument(
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.USER_ADDRESSES_COLLECTION_ID,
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
      developer.log("UserProfile not found to update defaultShippingAddressId for user $userId.", name: 'AppwriteService.Warning');
    }
  }

  Future<List<AppwriteCartItem>> getUserCart(String userId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_CARTS_COLLECTION_ID,
        queries: [aw.Query.equal('userId', userId), aw.Query.orderDesc('addedAt')],
      );
      return response.documents
          .map((doc) => AppwriteCartItem.fromAppwrite(doc))
          .toList();
    } catch (e) {
      developer.log('AppwriteService: Error fetching cart: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not load cart: ${_getErrorMessage(e)}');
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_CARTS_COLLECTION_ID,
        queries: queries,
      );
      if (existingItemsResponse.documents.isNotEmpty) {
        final existingItem = AppwriteCartItem.fromAppwrite(existingItemsResponse.documents.first);
        int newQuantity = existingItem.quantity + quantity;
        final updatedDoc = await _databases.updateDocument(
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.USER_CARTS_COLLECTION_ID,
          documentId: existingItem.id,
          data: {'quantity': newQuantity},
        );
        return AppwriteCartItem.fromAppwrite(updatedDoc);
      } else {
        final newDoc = await _databases.createDocument(
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.USER_CARTS_COLLECTION_ID,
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
      developer.log('AppwriteService: Error adding to cart: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not add to cart: ${_getErrorMessage(e)}');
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_CARTS_COLLECTION_ID,
        documentId: cartItemId,
        data: {'quantity': newQuantity},
      );
      return AppwriteCartItem.fromAppwrite(updatedDoc);
    } catch (e) {
      developer.log('AppwriteService: Error updating cart quantity: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not update quantity: ${_getErrorMessage(e)}');
    }
  }

  // === SỬA HÀM NÀY (FIX LỖI) ===
  Future<AppwriteReview> addTourReview({
    required String tourId,         // ID của tour ($id từ collection PRODUCTS)
    required String bookingId,      // ID của booking ($id từ collection ORDERS)
    required String userId,
    required String userName,
    required String comment,
    double? rating,
    List<String>? images, // <-- THÊM THAM SỐ NÀY
  }) async {
    try {
      // Step 1: Xác thực Booking
      developer.log('Đang xác thực booking $bookingId để review tour $tourId...', name: 'AppwriteService.AddTourReview');

      final bookingDoc = await _databases.getDocument(
        databaseId: databaseId, // Dùng databaseId từ constructor
        collectionId: bookingsCollectionId, // Dùng collectionId từ constructor (trỏ đến ORDERS_COLLECTION_ID)
        documentId: bookingId,
      );

      // Check 1: Booking phải thuộc về người dùng này
      if (bookingDoc.data['user_id'] != userId) {
        developer.log('Lỗi: User $userId không sở hữu booking $bookingId.', name: 'AppwriteService.AddTourReview.AuthError');
        throw Exception('Bạn không có quyền đánh giá booking này.');
      }

      // Check 2: Booking phải ở trạng thái "đã hoàn thành"
      final String currentStatus = (bookingDoc.data['status'] as String? ?? "").toLowerCase().trim();

      // === SỬA LỖI QUAN TRỌNG: Chấp nhận cả 4 biến thể ===
      if (currentStatus != 'đã hoàn thành' &&
          currentStatus != 'hoàn thành' &&
          currentStatus != 'completed' &&
          currentStatus != 'delivered') {
        developer.log('Lỗi: Booking $bookingId chưa hoàn thành (trạng thái DB: "${bookingDoc.data['status']}").', name: 'AppwriteService.AddTourReview.Error');
        throw Exception('Chuyến đi chưa hoàn thành, không thể đánh giá.');
      }
      // === KẾT THÚC SỬA LỖI ===

      // Check 3: SỬA: Kiểm tra xem booking này đã có review ID chưa
      final String? existingReviewId = bookingDoc.data['relatedReviewId'] as String?;
      if (existingReviewId != null && existingReviewId.isNotEmpty) {
        developer.log('Phát hiện Booking $bookingId đã được review (Review ID: $existingReviewId). Tự động chuyển sang logic UPDATE.', name: 'AppwriteService.AddTourReview.Info');

        // *** FIX CHẮC CHẮN: Gọi hàm update thay vì ném ra Exception ***
        return updateTourReview(
          reviewId: existingReviewId,
          userId: userId,
          comment: comment,
          rating: rating,
          images: images, // <-- TRUYỀN HÌNH ẢNH
        );
      }

      // Step 2: Tạo Review
      developer.log('Xác thực thành công. Đang tạo review cho tour $tourId...', name: 'AppwriteService.AddTourReview');

      final reviewDocument = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID, // Vẫn dùng collection review chung
        documentId: aw.ID.unique(),
        data: {
          'productId': tourId, // Quan trọng: Liên kết review với Tour ID
          'userId': userId,
          'userName': userName,
          'comment': comment,
          if (rating != null) 'rating': rating,
          'bookingId': bookingId, // THÊM: Liên kết ngược lại booking
          if (images != null) 'images': images, // <-- THÊM DỮ LIỆU HÌNH ẢNH
        },
        permissions: [
          aw.Permission.read(aw.Role.any()), // Cho phép mọi người đọc review
          aw.Permission.update(aw.Role.user(userId)), // Chỉ chủ sở hữu được sửa
          aw.Permission.delete(aw.Role.user(userId)), // Chỉ chủ sở hữu được xóa
        ],
      );

      // Step 3: Đánh dấu Booking là "đã đánh giá" VÀ LƯU ID REVIEW
      await _databases.updateDocument(
          databaseId: databaseId,
          collectionId: bookingsCollectionId, // Cập nhật collection ORDERS
          documentId: bookingId,
          data: {
            'isReviewed': true, // Đặt cờ đã review
            'relatedReviewId': reviewDocument.$id, // <-- THÊM: Lưu ID của review mới
          }
      );
      developer.log('Đã đánh dấu booking $bookingId là isReviewed=true và lưu reviewId ${reviewDocument.$id}.', name: 'AppwriteService.AddTourReview');

      // Step 4: Trả về đối tượng AppwriteReview đã tạo
      return AppwriteReview.fromAppwrite(reviewDocument);

    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi Appwrite khi thêm đánh giá tour: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      // Ném lại lỗi để provider/UI có thể xử lý
      throw Exception('Không thể gửi đánh giá: ${e.message ?? "Lỗi không xác định"}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi thêm đánh giá tour: ${e.toString()}', name: 'AppwriteService.Error');
      // Ném lại các lỗi (ví dụ: Exception từ các bước xác thực)
      rethrow;
    }
  }

  // === SỬA HÀM NÀY (FIX LỖI) ===
  Future<AppwriteReview> updateTourReview({
    required String reviewId, // ID của review cần sửa
    required String userId, // Để xác thực
    required String comment,
    double? rating,
    List<String>? images, // <-- THÊM THAM SỐ NÀY
  }) async {
    try {
      developer.log('Đang cập nhật review $reviewId...', name: 'AppwriteService.UpdateTourReview');

      // Step 1: Lấy review hiện tại để kiểm tra quyền VÀ ngày tạo
      final currentReviewDoc = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
        documentId: reviewId,
      );

      // Step 2: Xác thực người dùng
      if (currentReviewDoc.data['userId'] != userId) {
        developer.log('Lỗi: User $userId không sở hữu review $reviewId.', name: 'AppwriteService.UpdateTourReview.AuthError');
        throw Exception('Bạn không có quyền sửa đánh giá này.');
      }

      // === THÊM LOGIC 30 NGÀY ===
      // Step 2a: Kiểm tra thời gian chỉnh sửa (30 ngày)
      try {
        final createdAt = DateTime.parse(currentReviewDoc.$createdAt);
        if (DateTime.now().difference(createdAt).inDays > 30) {
          developer.log('Lỗi: Review $reviewId đã quá 30 ngày, không thể sửa.', name: 'AppwriteService.UpdateTourReview.AuthError');
          throw Exception('Đã quá 30 ngày, không thể chỉnh sửa đánh giá này.');
        }
      } catch(e) {
        // SỬA LỖI: Dùng currentReviewDoc.$createdAt thay vì biến createdAt
        developer.log('Lỗi parse ngày ${currentReviewDoc.$createdAt} của review: $e', name: 'AppwriteService.UpdateTourReview.Error');
      }
      // === KẾT THÚC LOGIC 30 NGÀY ===

      // Step 3: Tiến hành cập nhật
      final updatedDocument = await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCT_REVIEWS_COLLECTION_ID,
        documentId: reviewId,
        data: {
          'comment': comment,
          'rating': rating,
          if (images != null) 'images': images, // <-- THÊM DỮ LIỆU HÌNH ẢNH
        },
      );

      developer.log('Đã cập nhật review $reviewId.', name: 'AppwriteService.UpdateTourReview');
      return AppwriteReview.fromAppwrite(updatedDocument);

    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi Appwrite khi cập nhật đánh giá tour: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật đánh giá: ${e.message ?? "Lỗi không xác định"}');
    } catch (e) {
      developer.log('AppwriteService: Lỗi không xác định khi cập nhật đánh giá tour: ${e.toString()}', name: 'AppwriteService.Error');
      rethrow;
    }
  }

  Future<void> removeItemFromCart(
      {required String cartItemId, required String userId}) async {
    try {
      await _databases.deleteDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.USER_CARTS_COLLECTION_ID,
        documentId: cartItemId,
      );
    } catch (e) {
      developer.log('AppwriteService: Error removing from cart: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not remove from cart: ${_getErrorMessage(e)}');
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
            databaseId: main_constants.APPWRITE_DATABASE_ID,
            collectionId: main_constants.USER_CARTS_COLLECTION_ID,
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
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.USER_CARTS_COLLECTION_ID,
          documentId: itemDoc.$id,
        );
      }
    } catch (e) {
      developer.log('AppwriteService: Error clearing cart: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not clear cart: ${_getErrorMessage(e)}');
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
      if (appwriteUserId != null && finalOrderData['user_id'] == null) {
        finalOrderData['user_id'] = appwriteUserId;
      }
      List<String> docPermissions = [];
      // SỬA: Key 'userId' không nhất quán, dùng 'user_id' từ model
      if (finalOrderData['user_id'] != null) {
        docPermissions.addAll([
          aw.Permission.read(aw.Role.user(finalOrderData['user_id'])),
          aw.Permission.update(aw.Role.user(finalOrderData['user_id'])),
        ]);
      }
      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: finalOrderData,
        permissions: docPermissions.isNotEmpty ? docPermissions : null,
      );
      developer.log('Order created: ${document.$id} for email ${customerEmail} (User ID: ${finalOrderData['user_id'] ?? "Guest"})', name: 'AppwriteService.CreateOrder');

      // SỬA: Dùng 'status' (cho booking) hoặc 'orderStatus' (cho order)
      String statusKey = finalOrderData.containsKey('status') ? 'status' : 'orderStatus';

      await createOrderStatusHistoryRecord(
          orderId: document.$id,
          status: finalOrderData[statusKey] ?? 'pending_confirmation',
          description: 'Đơn hàng/Booking đã được tạo.',
          userIdForPermission: finalOrderData['user_id']
      );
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
      }
      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDER_ITEMS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: orderItemData,
        permissions: docPermissions.isNotEmpty ? docPermissions : null,
      );
      developer.log('OrderItem created: ${document.$id} for order ${orderItemData['orderId']}', name: 'AppwriteService.CreateOrderItem');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Lỗi tạo chi tiết đơn hàng: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể tạo chi tiết đơn hàng: ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.DocumentList> getOrdersForUserPaginated(String userId, int limit, int offset, {String? statusFilter}) async {
    try {
      List<String> queries = [
        aw.Query.equal('user_id', userId), // SỬA: Key là 'user_id'
        aw.Query.orderDesc('\$createdAt'),
        aw.Query.limit(limit),
        aw.Query.offset(offset),
      ];

      if (statusFilter != null && statusFilter.isNotEmpty) {
        if (statusFilter == 'return_pending') {
          queries.add(aw.Query.equal('returnRequestStatus', 'pending'));
        } else {
          // SỬA: Key là 'status' (cho booking) hoặc 'orderStatus'
          // Vì cả hai đều dùng chung collection này, ta phải query cả hai
          // Hoặc tốt hơn là chuẩn hóa, nhưng hiện tại ta query 'status' (dùng cho booking)
          queries.add(aw.Query.equal('status', statusFilter));
        }
      }

      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        queries: queries,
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
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: orderId,
      );
      if (userId != null && orderDoc.data['user_id'] != userId) { // SỬA: key 'user_id'
        bool isAdmin = false;
        try {
          final currentUserAccount = await account.get();
          isAdmin = currentUserAccount.labels.contains('admin');
        } catch (_) { /* Ignore error if account cannot be fetched (e.g., guest) */ }

        if (!isAdmin) {
          developer.log("User $userId does not have permission to view order $orderId.", name: "AppwriteService.AuthError");
          throw Exception("You do not have permission to view this order.");
        }
      }
      final items = await getOrderItemsForOrder(orderId);
      return AppwriteOrder.fromAppwrite(orderDoc, orderItems: items);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error fetching order details for $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      if (e.code == 404) return null;
      throw Exception('Could not load order details: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error fetching order details for $orderId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Could not load order details: ${e.toString()}');
    }
  }

  // #### HÀM MỚI ĐƯỢC THÊM VÀO ####
  // Hàm này được 'booking_provider.dart' gọi.
  // Nó lấy tài liệu từ collection 'Orders' nhưng map sang 'AppwriteBooking'.
  Future<AppwriteBooking?> getBookingDetails(String bookingId, {String? userId}) async {
    try {
      final doc = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID, // Vẫn dùng collection 'Orders'
        documentId: bookingId,
      );

      // Kiểm tra quyền (giữ nguyên logic từ getSpecificOrderDetails)
      if (userId != null && doc.data['user_id'] != userId) { // SỬA: key 'user_id'
        bool isAdmin = false;
        try {
          final currentUserAccount = await account.get();
          isAdmin = currentUserAccount.labels.contains('admin');
        } catch (_) {}
        if (!isAdmin) {
          developer.log("User $userId does not have permission to view booking $bookingId.", name: "AppwriteService.AuthError");
          throw Exception("You do not have permission to view this booking.");
        }
      }

      // SỬA QUAN TRỌNG: Map sang AppwriteBooking
      return AppwriteBooking.fromAppwrite(doc);

    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error fetching booking details for $bookingId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      if (e.code == 404) return null;
      throw Exception('Could not load booking details: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error fetching booking details for $bookingId: ${e.toString()}', name: 'AppwriteService.Error');
      throw Exception('Could not load booking details: ${e.toString()}');
    }
  }
  // #### KẾT THÚC HÀM MỚI ####

  Future<List<AppwriteOrderItem>> getOrderItemsForOrder(String orderId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDER_ITEMS_COLLECTION_ID,
        queries: [aw.Query.equal('orderId', orderId), aw.Query.limit(100)],
      );
      return response.documents.map((doc) => AppwriteOrderItem.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Error fetching order items for order $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return [];
    }
  }

  Future<List<AppwriteOrderStatusHistory>> getOrderStatusHistory(String orderId, {String? userId}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDER_STATUS_HISTORY_COLLECTION_ID,
        queries: [
          aw.Query.equal('orderId', orderId),
          aw.Query.orderDesc('timestamp')
        ],
      );
      return response.documents.map((doc) => AppwriteOrderStatusHistory.fromAppwrite(doc)).toList();
    } catch (e) {
      developer.log('AppwriteService: Error fetching order status history for $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Could not load order status history: ${_getErrorMessage(e)}');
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
      if (userIdForPermission != null) {
        permissions.add(aw.Permission.read(aw.Role.user(userIdForPermission)));
      }
      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDER_STATUS_HISTORY_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: {
          'orderId': orderId,
          'status': status,
          if (description != null) 'description': description,
          'timestamp': DateTime.now().toIso8601String(),
        },
        permissions: permissions.isNotEmpty ? permissions : null,
      );
      developer.log('OrderStatusHistory record created for order $orderId, status $status', name: 'AppwriteService.Info');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Error creating status history record for order $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return null;
    }
  }

  Future<aw_models.Document> updateOrder(String orderId, Map<String, dynamic> data) async {
    try {
      final document = await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: orderId,
        data: data,
      );
      return document;
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật đơn hàng $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật đơn hàng: ${_getErrorMessage(e)}');
    }
  }

  // =======================================================================
  // === ALIAS VÀ CÁC PHƯƠNG THỨC LIÊN QUAN ĐẾN BOOKING (Order) ============
  // =======================================================================

  // ALIAS for createOrder (Used by CheckoutScreen)
  Future<aw_models.Document> createBooking({
    String? appwriteUserId,
    required String customerEmail,
    required Map<String, dynamic> orderData,
  }) async {
    return createOrder(
      appwriteUserId: appwriteUserId,
      customerEmail: customerEmail,
      orderData: orderData,
    );
  }

  // ALIAS for getOrdersForUserPaginated (Used by OrderProvider)
  Future<aw_models.DocumentList> getBookingsForUserPaginated(String userId, int limit, int offset, {String? statusFilter}) async {
    return getOrdersForUserPaginated(userId, limit, offset, statusFilter: statusFilter);
  }

  // #### HÀM ALIAS ĐƯỢC SỬA ####
  // ALIAS for getSpecificOrderDetails (Used by OrderProvider)
  // Sửa kiểu trả về thành AppwriteBooking? và gọi hàm mới 'getBookingDetails'
  Future<AppwriteBooking?> getSpecificBookingDetails(String orderId, {String? userId}) async {
    return getBookingDetails(orderId, userId: userId);
  }

  // ALIAS for updateOrder (Used by OrderProvider/AdminBookingProvider)
  Future<aw_models.Document> updateBooking(String orderId, Map<String, dynamic> data) async {
    // SỬA: Không gọi updateOrder.
    // Gọi updateDocument trực tiếp và trỏ vào 'bookingsCollectionId'
    // mà provider đã nạp vào.
    try {
      developer.log("Calling updateBooking on correct collection: $bookingsCollectionId", name: "AppwriteService");
      final document = await _databases.updateDocument(
        databaseId: databaseId, // Dùng ID từ constructor
        collectionId: bookingsCollectionId, // Dùng ID từ constructor
        documentId: orderId,
        data: data,
      );
      return document;
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật booking $orderId: ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      throw Exception('Không thể cập nhật booking: ${_getErrorMessage(e)}');
    }
  }

  // ALIAS Admin - List Bookings (Dùng lại logic Order)
  Future<Map<String, dynamic>> adminListBookings({
    int offset = 0,
    int limit = 20,
    String? statusFilter,
  }) async {
    // SỬ DỤNG LẠI logic của adminListOrders, chỉ thay đổi key trả về (nếu cần)
    final response = await adminListOrders(offset: offset, limit: limit, statusFilter: statusFilter);
    // Lưu ý: Đang trả về Order, AdminBookingProvider sẽ cần map sang AppwriteBooking
    return {'bookings': response['orders'], 'total': response['total']};
  }

  // =======================================================================
  // === KẾT THÚC ALIAS VÀ CÁC PHƯƠNG THỨC LIÊN QUAN ĐẾN BOOKING (Order) ===
  // =======================================================================

  Future<aw_models.Document?> validateDiscountCode(String code) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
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
            developer.log("Discount code '$code' has expired.", name: 'AppwriteService.Info');
            return null;
          }
        }
        final usageLimitTotal = (discountDoc.data['usageLimitTotal'] as num?)?.toInt() ?? 0;
        final currentUsageTotal = (discountDoc.data['currentUsageTotal'] as num?)?.toInt() ?? 0;
        if (usageLimitTotal > 0 && currentUsageTotal >= usageLimitTotal) {
          developer.log("Discount code '$code' has reached its usage limit.", name: 'AppwriteService.Info');
          return null;
        }
        return discountDoc;
      }
      return null;
    } catch (e) {
      developer.log('AppwriteService: Error validating discount code "$code": ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
      return null;
    }
  }

  Future<void> incrementDiscountCodeUsage(String documentId) async {
    try {
      final aw_models.Document discountDoc = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
        documentId: documentId,
      );
      final int currentUsage = (discountDoc.data['currentUsageTotal'] as num?)?.toInt() ?? 0;
      final int newUsage = currentUsage + 1;
      await _databases.updateDocument(
          databaseId: main_constants.APPWRITE_DATABASE_ID,
          collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
          documentId: documentId,
          data: {'currentUsageTotal': newUsage}
      );
      developer.log('AppwriteService: Updated usage count for discount code (ID: $documentId) to $newUsage', name: 'AppwriteService.Info');
    } catch (e) {
      developer.log('AppwriteService: Error incrementing discount code usage (ID: $documentId): ${_getErrorMessage(e)}', name: 'AppwriteService.Error');
    }
  }

  Future<Map<String, dynamic>> adminListCoupons({int limit = 25, int offset = 0}) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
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
      developer.log('AppwriteService: Error listing admin coupons: ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<AppwriteCoupon?> adminGetCouponDetails(String couponId) async {
    try {
      final document = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
        documentId: couponId,
      );
      return AppwriteCoupon.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      if (e.code == 404) return null;
      developer.log('AppwriteService: Error getting admin coupon details for $couponId: ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    } catch (e) {
      developer.log('AppwriteService: Unknown error getting admin coupon $couponId: ${e.toString()}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<AppwriteCoupon?> adminCreateCoupon(Map<String, dynamic> couponData) async {
    try {
      if (couponData.containsKey('code') && couponData['code'] is String) {
        couponData['code'] = (couponData['code'] as String).toUpperCase();
      }

      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: couponData,
        permissions: [
          aw.Permission.read(aw.Role.any()),
        ],
      );
      developer.log('Admin: Coupon created with ID: ${document.$id}', name: 'AppwriteService.Admin');
      return AppwriteCoupon.fromAppwrite(document);
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error creating admin coupon: ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      if (e.type == 'document_already_exists' || (e.message?.toLowerCase().contains('code') == true && e.message?.toLowerCase().contains('already exists') == true)) {
        throw Exception('Discount code "${couponData['code']}" already exists.');
      }
      throw Exception('Error creating discount code: ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error creating admin coupon: ${e.toString()}', name: 'AppwriteService.AdminError');
      throw Exception('Error creating discount code: ${e.toString()}');
    }
  }

  Future<bool> adminUpdateCoupon(String couponId, Map<String, dynamic> updateData) async {
    try {
      if (updateData.containsKey('code') && updateData['code'] is String) {
        updateData['code'] = (updateData['code'] as String).toUpperCase();
      }
      await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.DISCOUNT_CODES_COLLECTION_ID,
        documentId: couponId,
        data: updateData,
      );
      developer.log('Admin: Coupon $couponId updated.', name: 'AppwriteService.Admin');
      return true;
    } catch (e) {
      developer.log('AppwriteService: Error updating coupon $couponId: ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Error updating discount code: ${_getErrorMessage(e)}');
    }
  }
  Future<aw_models.DocumentList> adminListBookingsDirect({
    int limit = 25,
    int offset = 0,
    String? search,
    String? status,
    String? startDate,
    String? endDate,
    String orderField = '\$createdAt', // Sắp xếp theo trường system
    String orderType = 'DESC',
  }) async {
    final List<String> queries = [];

    // 1. Lọc theo trạng thái
    if (status != null && status.isNotEmpty && status != 'all') {
      queries.add(aw.Query.equal('status', status));
    }

    // 2. Lọc theo ngày (dựa trên trường $createdAt của Appwrite)
    // Đảm bảo bạn đã tạo Index cho $createdAt (hoặc 'create_at' nếu bạn dùng trường tùy chỉnh)
    if (startDate != null && startDate.isNotEmpty) {
      try {
        final startIso = DateTime.parse(startDate).toIso8601String();
        queries.add(aw.Query.greaterThanEqual(orderField, startIso));
      } catch (e) {
        developer.log('Invalid start date format: $startDate', name: 'AppwriteService.Query');
      }
    }
    if (endDate != null && endDate.isNotEmpty) {
      try {
        // Thêm 1 ngày để bao gồm cả ngày kết thúc
        final endDateTime = DateTime.parse(endDate).add(const Duration(days: 1));
        final endIso = endDateTime.toIso8601String();
        queries.add(aw.Query.lessThan(orderField, endIso));
      } catch (e) {
        developer.log('Invalid end date format: $endDate', name: 'AppwriteService.Query');
      }
    }

    // 3. Lọc tìm kiếm
    // (Ví dụ: tìm theo tourName hoặc customerEmail)
    // Quan trọng: Bạn phải tạo Index trong Appwrite cho các trường này
    if (search != null && search.trim().isNotEmpty) {
      queries.add(aw.Query.search('tourName', search.trim()));
      // Nếu muốn tìm cả email:
      // queries.add(aw.Query.search('customerEmail', search.trim()));
    }

    try {
      // THAY THẾ ID CỦA BẠN VÀO ĐÂY
      final response = await _databases.listDocuments(
        databaseId: databaseId,           // Sửa từ APPWRITE_DATABASE_ID
        collectionId: bookingsCollectionId,
        queries: [
          ...queries,
          aw.Query.limit(limit),
          aw.Query.offset(offset),
          orderType == 'DESC'
              ? aw.Query.orderDesc(orderField)
              : aw.Query.orderAsc(orderField),
        ],
      );
      return response;
    } catch (e) {
      developer.log('Lỗi adminListBookingsDirect: $e', name: 'AppwriteService.AdminError');
      throw Exception('Lỗi lấy danh sách bookings (direct): ${e.toString()}');
    }
  }
  Future<aw_models.File> uploadChatImage(XFile imageFile) async {
    try {
      return uploadImageToBucket(imageFile, main_constants.CHAT_IMAGES_BUCKET_ID);
    } catch (e) {
      developer.log('Error uploading chat image: ${_getErrorMessage(e)}', name: 'AppwriteService.UploadChatImage.Error');
      throw Exception('Could not upload image: ${_getErrorMessage(e)}');
    }
  }

  String getChatImageViewUrl(String fileId) {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId;
    }
    return getImageViewUrl(main_constants.CHAT_IMAGES_BUCKET_ID, fileId);
  }

  Future<void> markConversationAsReadByAdmin(String conversationId) async {
    try {
      await callCloudFunction(
          YOUR_CONSOLIDATED_FUNCTION_ID,
          'chat_markAsReadByAdmin',
          {'conversationId': conversationId}
      );
      developer.log("Cloud function called to mark conversation $conversationId as read by admin.", name: "AppwriteService.MarkReadCF");
    } catch (e) {
      developer.log("Error calling cloud function to mark conversation $conversationId as read: ${e.toString()}", name: "AppwriteService.MarkReadCF.Error");
    }
  }

  Future<aw_models.Document?> adminCreateProduct(Map<String, dynamic> productData) async {
    try {
      // START-XOÁ
      // double discountPercentage = (productData['discountPercentage'] as num?)?.toDouble() ?? 0.0;
      // bool isPromotional = discountPercentage > 0 && discountPercentage <= 50;
      // productData['isPromotional'] = isPromotional;
      // if (!isPromotional) {
      //   productData['discountTag'] = null;
      // }
      // END-XOÁ

      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: productData,
        permissions: [
          aw.Permission.read(aw.Role.any()),
        ],
      );
      developer.log('Admin: Product created directly in DB with ID: ${document.$id}', name: 'AppwriteService.Admin.CreateProductDirect');
      return document;

    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error creating product directly in DB (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.Admin.CreateProductDirect.Error');
      if (e.code == 409 && (e.message?.toLowerCase().contains('app_productid') == true || e.message?.toLowerCase().contains('unique') == true) ) {
        throw Exception('Product code (App ID) "${productData['app_productId']}" already exists.');
      }
      throw Exception('Error creating product (admin DB): ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error creating product directly in DB (admin): ${e.toString()}', name: 'AppwriteService.Admin.CreateProductDirect.Error');
      throw Exception('Error creating product (admin DB): ${e.toString()}');
    }
  }

  Future<aw_models.Document?> adminUpdateProduct(String productDocumentId, Map<String, dynamic> productUpdateData) async {
    try {
      // START-XOÁ
      // if (productUpdateData.containsKey('discountPercentage')) {
      //   double discountPercentage = (productUpdateData['discountPercentage'] as num?)?.toDouble() ?? 0.0;
      //   productUpdateData['isPromotional'] = discountPercentage > 0 && discountPercentage <= 50;
      //   if (!(discountPercentage > 0 && discountPercentage <= 50)) {
      //     productUpdateData['discountTag'] = null;
      //   }
      // }
      // END-XOÁ

      final document = await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        documentId: productDocumentId,
        data: productUpdateData,
      );
      developer.log('Admin: Product $productDocumentId updated directly in DB.', name: 'AppwriteService.Admin.UpdateProductDirect');
      return document;

    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error updating product $productDocumentId directly in DB (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.Admin.UpdateProductDirect.Error');
      if (productUpdateData.containsKey('app_productId') && e.code == 409 && (e.message?.toLowerCase().contains('app_productid') == true || e.message?.toLowerCase().contains('unique') == true)) {
        throw Exception('Product code (App ID) "${productUpdateData['app_productId']}" already exists for another product.');
      }
      throw Exception('Error updating product (admin DB): ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error updating product $productDocumentId directly in DB (admin): ${e.toString()}', name: 'AppwriteService.Admin.UpdateProductDirect.Error');
      throw Exception('Error updating product (admin DB): ${e.toString()}');
    }
  }

  Future<bool> adminDeleteProduct(String productDocumentId) async {
    try {
      final productDetails = await getTourByAppwriteId(productDocumentId); // Dùng getTourByAppwriteId
      if (productDetails != null) {
        if (productDetails.images.isNotEmpty) {
          for (String imgUrlOrId in productDetails.images) {
            await deleteImageFromBucket(main_constants.PRODUCT_IMAGES_BUCKET_ID, imgUrlOrId);
          }
        }
      }

      await _databases.deleteDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        documentId: productDocumentId,
      );
      developer.log('Admin: Product $productDocumentId deleted directly from DB.', name: 'AppwriteService.Admin.DeleteProductDirect');
      return true;
    } catch (e) {
      developer.log('AppwriteService: Error deleting product $productDocumentId directly from DB (admin): ${_getErrorMessage(e)}', name: 'AppwriteService.Admin.DeleteProductDirect.Error');
      throw Exception('Error deleting product (admin DB): ${_getErrorMessage(e)}');
    }
  }

  Future<aw_models.Document?> adminCreateCategory(String name, String? iconIdentifier) async {
    try {
      String categoryId = name.toLowerCase().replaceAll(' ', '_').replaceAll(RegExp(r'[^\w-]'), '');
      if(categoryId.length > 36) categoryId = categoryId.substring(0,36);

      final Map<String, dynamic> categoryData = {
        'name': name,
        'categoryId': categoryId,
        if (iconIdentifier != null && iconIdentifier.isNotEmpty) 'iconIdentifier': iconIdentifier,
      };

      final document = await _databases.createDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.CATEGORIES_COLLECTION_ID,
        documentId: aw.ID.unique(),
        data: categoryData,
        permissions: [aw.Permission.read(aw.Role.any())],
      );
      developer.log('Admin: Category created directly with ID: ${document.$id}', name: 'AppwriteService.Admin');
      return document;
    } on aw.AppwriteException catch (e) {
      developer.log('AppwriteService: Error creating category (admin DB): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      if (e.code == 409 && (e.message?.toLowerCase().contains('categoryid') == true || e.message?.toLowerCase().contains('unique') == true)){
        throw Exception('Category code (Custom ID) "$name" already exists.');
      }
      throw Exception('Error creating category (admin DB): ${_getErrorMessage(e)}');
    } catch (e) {
      developer.log('AppwriteService: Unknown error creating category (admin DB): ${e.toString()}', name: 'AppwriteService.AdminError');
      throw Exception('Error creating category (admin DB): ${e.toString()}');
    }
  }

  Future<aw_models.Document?> adminUpdateCategory(String categoryDocumentId, {String? name, String? iconIdentifier}) async {
    Map<String, dynamic> dataToUpdate = {};
    if (name != null) {
      dataToUpdate['name'] = name;
      String newCategoryId = name.toLowerCase().replaceAll(' ', '_').replaceAll(RegExp(r'[^\w-]'), '');
      if(newCategoryId.length > 36) newCategoryId = newCategoryId.substring(0,36);
      dataToUpdate['categoryId'] = newCategoryId;
    }
    if (iconIdentifier != null) dataToUpdate['iconIdentifier'] = iconIdentifier;

    if (dataToUpdate.isEmpty) {
      try {
        return await _databases.getDocument(databaseId: main_constants.APPWRITE_DATABASE_ID, collectionId: main_constants.CATEGORIES_COLLECTION_ID, documentId: categoryDocumentId);
      } catch (e) { return null;}
    }

    try {
      final document = await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.CATEGORIES_COLLECTION_ID,
        documentId: categoryDocumentId,
        data: dataToUpdate,
      );
      developer.log('Admin: Category $categoryDocumentId updated directly.', name: 'AppwriteService.Admin');
      return document;
    } catch (e) {
      developer.log('AppwriteService: Error updating category $categoryDocumentId (admin DB): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Error updating category (admin DB): ${_getErrorMessage(e)}');
    }
  }

  Future<bool> adminDeleteCategory(String categoryDocumentId) async {
    try {
      await _databases.deleteDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.CATEGORIES_COLLECTION_ID,
        documentId: categoryDocumentId,
      );
      developer.log('Admin: Category $categoryDocumentId deleted directly.', name: 'AppwriteService.Admin');
      return true;
    } catch (e) {
      developer.log('AppwriteService: Error deleting category $categoryDocumentId (admin DB): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      throw Exception('Error deleting category (admin DB): ${_getErrorMessage(e)}');
    }
  }

  Future<Map<String, dynamic>> adminListOrders({ int offset = 0, int limit = 20, String? startDate, String? endDate, String? statusFilter}) async {
    try {
      final execution = await callCloudFunction(
          YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_listOrders',
          {
            'offset': offset,
            'limit': limit,
            if (startDate != null) 'startDate': startDate,
            if (endDate != null) 'endDate': endDate,
            if (statusFilter != null && statusFilter.isNotEmpty) 'statusFilter': statusFilter,
          }
      );
      final responseBody = jsonDecode(execution.responseBody);
      if (responseBody['success'] == true && responseBody['data'] != null) {
        return responseBody['data'] as Map<String, dynamic>;
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to list orders via CF');
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy danh sách đơn hàng (admin CF): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> adminGetOrderDetail(String orderId) async {
    try {
      final execution = await callCloudFunction(
          YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_getOrderDetail',
          {'orderId': orderId}
      );
      final responseBody = jsonDecode(execution.responseBody);
      if (responseBody['success'] == true && responseBody['data'] != null) {
        return responseBody['data'] as Map<String, dynamic>;
      } else if (responseBody['error'] != null && responseBody['error'].toString().contains('not_found')) {
        return null;
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to get order detail via CF');
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy chi tiết đơn hàng $orderId (admin CF): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }

  Future<bool> adminUpdateOrderStatus({
    required String orderId,
    required String newStatus,
    String? adminNotes,
    String? executorAdminId
  }) async {
    try {
      final execution = await callCloudFunction(
          YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_updateOrderStatus',
          {
            'orderId': orderId,
            'newStatus': newStatus,
            if (adminNotes != null && adminNotes.isNotEmpty) 'adminNotes': adminNotes,
            if (executorAdminId != null) 'executorAdminId': executorAdminId,
          }
      );
      final responseBody = jsonDecode(execution.responseBody);
      if (responseBody['success'] == true) {
        return true;
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to update order status via CF');
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi cập nhật trạng thái đơn hàng $orderId (admin CF): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      return false;
    }
  }

  Future<Map<String, dynamic>> adminGetSimpleDashboardMetrics() async {
    try {
      final execution = await callCloudFunction(
          YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_getSimpleDashboardMetrics',
          {}
      );
      final responseBody = jsonDecode(execution.responseBody);
      if (responseBody['success'] == true && responseBody['data'] != null) {
        return responseBody['data'] as Map<String, dynamic>;
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to get simple dashboard metrics via CF');
      }
    } catch (e) {
      developer.log('AppwriteService: Lỗi lấy simple dashboard metrics (admin CF): ${_getErrorMessage(e)}', name: 'AppwriteService.AdminError');
      rethrow;
    }
  }
  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      await databases.updateDocument(
        databaseId: databaseId,
        collectionId: bookingsCollectionId,
        documentId: bookingId,
        data: {'status': status},
      );
    } catch (e) {
      throw Exception("Lỗi cập nhật trạng thái booking: $e");
    }
  }
  // DÁN HÀM NÀY VÀO BÊN TRONG CLASS AppwriteService (lib/services/appwrite_service.dart)

  /// Cập nhật số lượng slot đã đặt cho một tour vào một ngày cụ thể.
  /// Hàm này thực hiện logic Read-Modify-Write một cách an toàn.
  Future<void> updateTourAvailability({
    required String tourId,
    required String bookingDate, // Định dạng: "YYYY-MM-DD"
    required int peopleToBook,
  }) async {
    developer.log(
        "Bắt đầu cập nhật availability cho Tour $tourId, ngày $bookingDate, số lượng: $peopleToBook người.",
        name: "AppwriteService.updateTourAvailability"
    );

    try {
      // BƯỚC 1: Đọc (Fetch) tài liệu Tour hiện tại
      final aw_models.Document tourDoc = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID, // Collection 'Tours'
        documentId: tourId,
      );

      // Chuyển đổi sang model AppwriteTour
      final AppwriteTour tour = AppwriteTour.fromAppwrite(tourDoc);

      // BƯỚC 2: Sửa (Modify)
      // Lấy danh sách ngày khả dụng hiện tại
      List<AppwriteTourAvailability> updatedDates = List.from(tour.availableDates);

      // Tìm index của ngày cần cập nhật
      final int index = updatedDates.indexWhere((avail) => avail.date == bookingDate);

      if (index == -1) {
        developer.log(
            "LỖI NGHIÊM TRỌNG: Không tìm thấy availability cho ngày $bookingDate trên tour $tourId.",
            name: "AppwriteService.updateTourAvailability.Error"
        );
        throw Exception("Availability for date $bookingDate not found on tour $tourId.");
      }

      // Lấy thông tin slot của ngày đó
      final AppwriteTourAvailability oldAvail = updatedDates[index];
      final int currentBooked = oldAvail.slotsBooked;
      final int totalSlots = oldAvail.slots;
      final int newBooked = currentBooked + peopleToBook;

      // Kiểm tra an toàn để tránh overbooking
      if (newBooked > totalSlots) {
        developer.log(
            "LỖI OVERBOOKING: Tour $tourId ngày $bookingDate. "
                "Hiện tại: $currentBooked, Đang đặt: $peopleToBook, Tổng: $totalSlots",
            name: "AppwriteService.updateTourAvailability.Warning"
        );
        throw Exception(
            "Overbooking detected for tour $tourId on $bookingDate. "
                "Current: $currentBooked, Trying to add: $peopleToBook, Total: $totalSlots"
        );
      }

      // Tạo đối tượng availability mới với số slot đã đặt được cập nhật
      final AppwriteTourAvailability newAvail = AppwriteTourAvailability(
        date: oldAvail.date,
        slots: oldAvail.slots,
        slotsBooked: newBooked, // Đây là phép tính quan trọng
      );

      // Thay thế đối tượng cũ trong danh sách
      updatedDates[index] = newAvail;

      // =================================================================
      // #### SỬA LỖI DUY NHẤT NẰM Ở ĐÂY ####
      //
      // Lỗi cũ:
      // final List<Map<String, dynamic>> datesAsMaps =
      //   updatedDates.map((avail) => avail.toMap()).toList();
      //
      // Sửa thành:
      // Chúng ta cần gửi lại một List<String>, không phải List<Map>
      final List<String> datesAsJsonStrings =
      updatedDates.map((avail) => avail.toJson()).toList();
      // =================================================================


      // BƯỚC 3: Ghi (Write)
      // Cập nhật lại tài liệu Tour với danh sách 'availableDates' mới
      await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.PRODUCTS_COLLECTION_ID,
        documentId: tourId,
        data: {
          'availableDates': datesAsJsonStrings, // <-- Sử dụng biến đã sửa
        },
      );

      developer.log(
          "Thành công: Cập nhật availability cho Tour $tourId, ngày $bookingDate. "
              "Slots đã đặt thay đổi từ $currentBooked thành $newBooked.",
          name: "AppwriteService.updateTourAvailability"
      );

    } catch (e) {
      developer.log(
          "Lỗi khi đang thực thi updateTourAvailability: ${e.toString()}",
          name: "AppwriteService.updateTourAvailability.Error"
      );
      rethrow;
    }
  }
  Future<bool> checkIfUserCanReviewProduct(String userId, String appwriteProductId) async {
    try {
      final orderItemsResponse = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDER_ITEMS_COLLECTION_ID,
        queries: [
          aw.Query.equal('productId', appwriteProductId),
          aw.Query.limit(100)
        ],
      );

      if (orderItemsResponse.documents.isEmpty) {
        return false;
      }

      final orderIds = orderItemsResponse.documents.map((doc) => doc.data['orderId'] as String).toSet().toList();
      if(orderIds.isEmpty) return false;

      final ordersResponse = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        queries: [
          aw.Query.equal('user_id', userId), // SỬA: key 'user_id'
          aw.Query.equal('orderStatus', 'delivered'),
          aw.Query.equal('\$id', orderIds),
          aw.Query.limit(1)
        ],
      );

      return ordersResponse.documents.isNotEmpty;

    } catch (e) {
      developer.log('Lỗi khi kiểm tra quyền review sản phẩm $appwriteProductId cho user $userId: ${_getErrorMessage(e)}', name: 'AppwriteService.ReviewCheck');
      return false;
    }
  }

}