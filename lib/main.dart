// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'dart:developer' as developer;
import 'package:final_project/generated/app_localizations.dart';
import 'package:final_project/providers/locale_provider.dart';
// Localization
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Providers
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/providers/product_provider.dart';
import 'package:final_project/providers/chat_provider.dart';
import 'package:final_project/features/admin/providers/admin_dashboard_provider.dart';
import 'package:final_project/features/admin/providers/admin_user_management_provider.dart';
import 'package:final_project/features/admin/providers/admin_product_provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:final_project/features/admin/providers/admin_order_provider.dart';
// THÊM: Các Providers liên quan đến Tour/Booking
import 'package:final_project/providers/tour_provider.dart';
import 'package:final_project/providers/booking_provider.dart';
import 'package:final_project/features/admin/providers/admin_tour_provider.dart';
import 'package:final_project/features/admin/providers/admin_booking_provider.dart';
// ======================================================
// #### THÊM IMPORT CHO MOCK BOOKING PROVIDER ####
// ======================================================
import 'package:final_project/providers/mock_booking_provider.dart';

// Screens
import 'package:final_project/features/partnership/screens/partnership_screen.dart';
import 'package:final_project/models/appwrite_booking.dart'; // Import Model
import 'package:final_project/features/admin/screens/bookings/admin_booking_detail_screen.dart'; // Import Screen
import 'package:final_project/features/admin/screens/tours/add_edit_tour_screen.dart'; // Đừng quên import này!
import 'package:final_project/features/admin/screens/admin_layout_screen.dart';
import 'package:final_project/features/splash/splash_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/auth/screens/register_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/features/profiles/screens/profile_screen.dart';
import 'package:final_project/features/profiles/screens/address_list_screen.dart';
import 'package:final_project/features/profiles/screens/add_edit_address_list_screen.dart';
import 'package:final_project/features/auth/screens/reset_password_screen.dart';
import 'package:final_project/features/checkout/screens/checkout_screen.dart';
import 'package:final_project/features/checkout/screens/order_success_screen.dart';
import 'package:final_project/features/orders/screens/order_history_screen.dart';
import 'package:final_project/features/orders/screens/order_detail_screen_user.dart';
import 'package:final_project/features/product_catalog/screens/product_list_screen.dart';
import 'package:final_project/features/admin/screens/products/add_edit_product_screen.dart';
import 'package:final_project/features/support/screens/support_chat_screen.dart';

// ======================================================
// #### THÊM 2 IMPORTS CHO BLOG ####
// ======================================================
import 'package:final_project/features/blog/screens/blog_list_screen.dart';
import 'package:final_project/features/blog/screens/blog_detail_screen.dart';

// #### BẮT ĐẦU: THÊM IMPORT CHO REVIEW LIST SCREEN ####
import 'package:final_project/features/reviews/screens/review_list_screen.dart';
// #### KẾT THÚC: THÊM IMPORT CHO REVIEW LIST SCREEN ####

// =Example of screens - We don't import them here anymore
// import 'package:final_project/features/flights/screens/flight_search_screen.dart';
// import 'package:final_project/features/flights/screens/flight_results_screen.dart';
// import 'package:final_project/features/hotels/screens/hotel_search_screen.dart';
// import 'package:final_project/features/hotels/screens/hotel_results_screen.dart';
// import 'package:final_project/features/hotels/screens/hotel_detail_screen.dart';
// import 'package:final_project/features/hotels/models/hotel_model.dart';

// Models
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_product.dart';

// Services
import 'package:final_project/services/appwrite_service.dart';

// --- APPWRITE CLIENT & SERVICES INSTANCES ---
late aw.Client client;
late aw.Account account;
late aw.Databases databases;
late aw.Storage storage;
late aw.Functions functions;
late aw.Teams teams; // Đã khai báo

// --- APPWRITE CONFIGURATION CONSTANTS ---
const String APPWRITE_ENDPOINT = 'https://cloud.appwrite.io/v1';
const String APPWRITE_PROJECT_ID = '6825fc4a0016e8f531a2';
const String APPWRITE_DATABASE_ID = 'tech_store_db';

// --- COLLECTION IDs ---
const String CATEGORIES_COLLECTION_ID = 'categories';
const String PRODUCTS_COLLECTION_ID = 'tours';
const String USER_PROFILES_COLLECTION_ID = 'user_profiles';
const String USER_CARTS_COLLECTION_ID = 'user_carts';
const String PRODUCT_REVIEWS_COLLECTION_ID = 'product_reviews';
const String USER_ADDRESSES_COLLECTION_ID = 'user_addresses';
const String ORDERS_COLLECTION_ID = 'bookings';
const String ORDER_ITEMS_COLLECTION_ID = 'order_items';
const String DISCOUNT_CODES_COLLECTION_ID = 'discount_codes';
const String ORDER_STATUS_HISTORY_COLLECTION_ID = 'order_status_history';
const String SUPPORT_MESSAGES_COLLECTION_ID = 'support_messages';
// BẠN CÓ THỂ BỎ QUA CONST NÀY NẾU DÙNG BLOG GẮN CỨNG
// const String ARTICLES_COLLECTION_ID = 'articles';

// --- STORAGE BUCKET IDs ---
const String AVATARS_BUCKET_ID = 'AVATARS_BUCKET_ID';
const String PRODUCT_IMAGES_BUCKET_ID = 'AVATARS_BUCKET_ID';
const String CHAT_IMAGES_BUCKET_ID = 'AVATARS_BUCKET_ID';

// --- FUNCTION IDs ---
const String YOUR_EMAIL_FUNCTION_ID = 'sendOrderConfirmationEmail';
const String YOUR_MIGRATE_GUEST_ORDERS_FUNCTION_ID = 'migrateGuestOrdersToUser'; // <<< THAY THẾ ID CỦA BẠN VÀO ĐÂY
const String AWARD_LOYALTY_POINTS_FUNCTION_ID = 'awardPointsOnOrderCompletion';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('vi_VN', null);
    developer.log("Date formatting for 'vi_VN' initialized.", name: "main");
  } catch (e) {
    developer.log("Error initializing date formatting for 'vi_VN': $e",
        name: "main.Error");
  }

  client = aw.Client();
  client
      .setEndpoint(APPWRITE_ENDPOINT)
      .setProject(APPWRITE_PROJECT_ID);
  //.setSelfSigned(status: true); // CHỈ DÙNG CHO DEVELOPMENT, TẮT CHO PRODUCTION

  account = aw.Account(client);
  databases = aw.Databases(client);
  storage = aw.Storage(client);
  functions = aw.Functions(client);
  teams = aw.Teams(client); // Khởi tạo teams

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Widget _getInitialScreen() {
    bool showSplashScreen = false;
    if (!kIsWeb) {
      try {
        if (Platform.isAndroid || Platform.isIOS) {
          showSplashScreen = true;
        }
      } catch (e) {
        developer.log(
            "Error checking Platform (expected on web): $e. Defaulting to no splash screen.",
            name: "MyAppInitialScreen");
        showSplashScreen = false;
      }
    }
    if (showSplashScreen) {
      return const SplashScreen();
    } else {
      return const LandingScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appwriteService = AppwriteService(
      databases: databases,
      account: account,
      storage: storage,
      functions: functions,
      teams: teams,
      databaseId: APPWRITE_DATABASE_ID, // Lấy hằng số từ file main
      bookingsCollectionId: ORDERS_COLLECTION_ID,
    );

    // ================== ĐỊNH NGHĨA MÀU SẮC CHÍNH ==================
    const Color kPastelPink = Color(0xFFE6A4B4);
    const Color kPastelBlue = Color(0xFF1DC3F3);
    // ========================================================

    return MultiProvider(
      providers: [
        // 1. SERVICES VÀ AUTH
        // SỬA LỖI: Truyền `functions` vào AuthProvider
        ChangeNotifierProvider(create: (ctx) => AuthProvider(account, functions)),
        Provider<AppwriteService>.value(value: appwriteService),

        // 2. PROVIDERS DỮ LIỆU CƠ SỞ (Đảm bảo có trước khi các màn hình truy cập)
        // FIX LỖI: Thêm TourProvider (Cần cho LandingScreen header)
        ChangeNotifierProvider(
            create: (ctx) => TourProvider(appwriteService: appwriteService)),

        ChangeNotifierProvider(
            create: (ctx) =>
                ProductProvider(appwriteService: appwriteService)),

        // BỎ QUA: ArticleProvider (vì dùng dữ liệu gắn cứng)
        // ChangeNotifierProvider(create: (ctx) => ArticleProvider(appwriteService: appwriteService)),

        // 3. PROVIDERS CHỨC NĂNG (Dựa trên Auth/Service)
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          // BookingProvider cần AuthProvider và AppwriteService
          return BookingProvider(
              appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return CartProvider(
              appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return UserProfileProvider(
              appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return OrderProvider(
              appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return ChatProvider(
              appwriteService: appwriteService, authProvider: authProvider);
        }),

        // ======================================================
        // #### THÊM MOCK BOOKING PROVIDER ####
        // ======================================================
        ChangeNotifierProvider(create: (_) => MockBookingProvider()),

        // 4. ADMIN PROVIDERS
        ChangeNotifierProvider(
            create: (ctx) => AdminDashboardProvider(appwriteService)),
        ChangeNotifierProvider(
            create: (ctx) => AdminUserManagementProvider(appwriteService)),
        ChangeNotifierProvider(
            create: (ctx) => AdminProductProvider(appwriteService)),
        ChangeNotifierProvider(
            create: (ctx) => AdminOrderProvider(appwriteService)),
        ChangeNotifierProvider(
            create: (ctx) => AdminCouponProvider(appwriteService)),
        // FIX LỖI: Thêm AdminTourProvider (Cần cho TourManagementScreen)
        ChangeNotifierProvider(
            create: (ctx) => AdminTourProvider(appwriteService: appwriteService)),
        // FIX LỖI: Thêm AdminBookingProvider (Cần cho BookingManagementScreen)
        ChangeNotifierProvider(
            create: (ctx) => AdminBookingProvider(appwriteService: appwriteService)),

        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'GoLoca',
        debugShowCheckedModeBanner: false,
        // ================== THAY ĐỔI THEME MODE ==================
        themeMode: ThemeMode.light, // Chuyển sang theme sáng
        // ========================================================

        // ======================================================
        // ▼▼▼▼▼▼▼▼▼▼▼ PHẦN SỬA LỖI NẰM Ở ĐÂY ▼▼▼▼▼▼▼▼▼▼▼
        // ======================================================
        // Đảm bảo bạn có đủ 4 delegates này để hỗ trợ
        // AppLocalizations: cho ngôn ngữ của riêng bạn (app_vi.arb, app_en.arb)
        // GlobalMaterialLocalizations: cho các widget Material (như showDatePicker)
        // GlobalWidgetsLocalizations: cho hướng viết (trái-sang-phải)
        // GlobalCupertinoLocalizations: cho các widget kiểu iOS
        localizationsDelegates: const [
          AppLocalizations.delegate, // Delegate của bạn
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // ======================================================
        // ▲▲▲▲▲▲▲▲▲▲▲ KẾT THÚC PHẦN SỬA LỖI ▲▲▲▲▲▲▲▲▲▲▲
        // ======================================================

        supportedLocales: const [
          Locale('en', ''),
          Locale('vi', 'VN'),
        ],
        locale: const Locale('vi', 'VN'),

        // ==================================================================
        // THAY ĐỔI: Builder để hiển thị gradient "TƯƠI SÁNG"
        // ==================================================================
        builder: (context, child) {
          return Stack(
            children: [
              // Lớp nền gradient TƯƠI SÁNG
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.0,
                    colors: [
                      Colors.white, // Bắt đầu từ màu trắng ở tâm
                      kPastelPink.withOpacity(0.5), // Loang ra hồng
                      kPastelBlue.withOpacity(0.5), // Loang ra xanh
                    ],
                    stops: [0.0, 0.5, 1.0], // Phân bổ màu
                  ),
                ),
              ),
              // Lớp nội dung (toàn bộ ứng dụng)
              child!,
            ],
          );
        },
        // ================== KẾT THÚC THAY ĐỔI ==================

        // ==================================================================
        // THAY ĐỔI: Định nghĩa `theme` (Light Theme)
        // ==================================================================
        theme: ThemeData(
          brightness: Brightness.light, // Đổi thành Brightness.light
          // Nền scaffold VẪN TRONG SUỐT để thấy gradient từ builder
          scaffoldBackgroundColor: Colors.transparent,
          fontFamily: 'Caudex',
          colorScheme: ColorScheme.light(
            // ================== MÀU SẮC CHÍNH ==================
            primary: kPastelBlue,   // XANH BẦU TRỜI PASTEL
            secondary: kPastelPink, // HỒNG PASTEL
            // ===================================================
            background: Colors.transparent,
            surface: Colors.white.withOpacity(0.7), // Nền mờ cho card (SÁNG)
            error: const Color(0xFFB00020), // Màu lỗi chuẩn cho theme sáng
            onPrimary: Colors.black,    // Chữ trên nền Xanh (SÁNG)
            onSecondary: Colors.black,  // Chữ trên nền Hồng (SÁNG)
            onSurface: Colors.black87,  // Chữ chính trên card (SÁNG)
            onError: Colors.white,      // Chữ trên nền Lỗi
            onBackground: Colors.black87, // Chữ chính trên nền (SÁNG)
            surfaceContainerHighest: Colors.white.withOpacity(0.9),
            surfaceContainer: Colors.white.withOpacity(0.7),
            onSurfaceVariant: Colors.black54, // Chữ mờ
          ).copyWith(
              background: Colors.transparent,
              onBackground: Colors.black87),
          cardTheme: CardTheme(
            color: Colors.white.withOpacity(0.7), // Nền card mờ (SÁNG)
            elevation: 1,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.0)),
            margin: const EdgeInsets.symmetric(vertical: 5.0, horizontal: 8.0),
          ),
          appBarTheme: AppBarTheme(
            elevation: 0,
            backgroundColor: Colors.transparent, // Nền AppBar CHÍNH TRONG SUỐT
            // ================== THAY ĐỔI ICON/TEXT APPBAR ==================
            iconTheme: const IconThemeData(color: Colors.black87, size: 22), // Đổi sang ĐEN
            titleTextStyle: const TextStyle( // Đổi sang ĐEN
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Caudex'),
            // ===========================================================
          ),
          textTheme: TextTheme(
            // ================== ĐỔI MÀU CHỮ SANG ĐEN ==================
            bodyLarge:
            TextStyle(color: Colors.black.withOpacity(0.9), fontSize: 13, height: 1.5, fontFamily: 'Caudex'),
            bodyMedium:
            TextStyle(color: Colors.black.withOpacity(0.8), fontSize: 11, height: 1.4, fontFamily: 'Caudex'),
            titleLarge: TextStyle(
                color: Colors.black,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                fontFamily: 'Caudex'),
            titleMedium: TextStyle(
                color: Colors.black,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                fontFamily: 'Caudex'),
            headlineSmall: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Caudex'),
            labelLarge: TextStyle(
                color: Colors.black,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'Caudex'),
            labelSmall: TextStyle(
                color: Colors.black54, // Chữ mờ
                fontSize: 10.5,
                fontFamily: 'Caudex'),
          ).apply(
            bodyColor: Colors.black.withOpacity(0.9),
            displayColor: Colors.black,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  fontFamily: 'Caudex'),
              elevation: 2, // Thêm chút bóng đổ nhẹ cho theme sáng
              minimumSize: const Size(0, 40),
              backgroundColor: Colors.transparent, // Nền trong suốt để Gradient hoạt động
              shadowColor: Colors.transparent,
              foregroundColor: Colors.black, // Chữ màu ĐEN
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: kPastelBlue, // Giữ màu XANH
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Caudex'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white.withOpacity(0.5), // Nền trắng mờ
            hintStyle: TextStyle(color: Colors.black54, fontSize: 11), // Chữ mờ
            prefixIconColor: Colors.black54, // Icon mờ
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50.0),
                borderSide: BorderSide(color: Colors.black12, width: 1.0) // Viền mờ
            ),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50.0),
                borderSide: BorderSide(color: Colors.black12, width: 1.0) // Viền mờ
            ),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50.0),
                borderSide: BorderSide(color: kPastelBlue, width: 2.0) // Viền XANH khi focus
            ),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50.0),
                borderSide: BorderSide(color: const Color(0xFFB00020), width: 1.0) // Viền Lỗi
            ),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50.0),
                borderSide: BorderSide(color: const Color(0xFFB00020), width: 1.5) // Viền Lỗi
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
            isDense: false,
          ),
          iconTheme: IconThemeData(
            color: Colors.black.withOpacity(0.85), // Icon màu ĐEN
            size: 20,
          ),
          dividerColor: Colors.black12, // Dải phân cách mờ
          useMaterial3: true,
        ),
        // ==================================================================

        initialRoute: _getInitialScreen() is SplashScreen
            ? SplashScreen.routeName
            : LandingScreen.routeName,

        // ======================================================
        // #### THÊM ROUTE BLOG VÀO ĐÂY ####
        // ======================================================
        routes: {
          SplashScreen.routeName: (ctx) => const SplashScreen(),
          LoginScreen.routeName: (ctx) => const LoginScreen(),
          RegisterScreen.routeName: (ctx) => const RegisterScreen(),
          CartScreen.routeName: (ctx) => const CartScreen(),
          ProfileScreen.routeName: (ctx) => const ProfileScreen(),
          AddressListScreen.routeName: (ctx) => const AddressListScreen(),
          AddEditAddressScreen.routeName: (ctx) {
            final args =
            ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            return AddEditAddressScreen(
                addressToEdit: args?['addressToEdit'] as AppwriteAddress?);
          },
          CheckoutScreen.routeName: (ctx) => const CheckoutScreen(),
          OrderSuccessScreen.routeName: (ctx) => const OrderSuccessScreen(),
          OrderHistoryScreen.routeName: (ctx) => const OrderHistoryScreen(),
          OrderDetailScreenUser.routeName: (ctx) {
            final args =
            ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            final orderId = args?['orderId'] as String?;
            final AppwriteOrder? order = args?['order'] as AppwriteOrder?;
            final bookingId = args?['bookingId'] as String?; // Lấy bookingId
            if (orderId != null || order != null || bookingId != null) {
              return OrderDetailScreenUser(
                  orderId: orderId, order: order, bookingId: bookingId);
            }
            return const OrderHistoryScreen();
          },
          AdminLayoutScreen.routeName: (ctx) => const AdminLayoutScreen(),
          AddEditProductScreen.routeName: (ctx) {
            final productToEdit =
            ModalRoute.of(ctx)?.settings.arguments as AppwriteProduct?;
            return AddEditProductScreen(productToEdit: productToEdit);
          },
          AdminBookingDetailScreen.routeName: (ctx) {
            // Nhận ID (String) từ arguments
            final bookingId = ModalRoute.of(ctx)!.settings.arguments as String;
            return AdminBookingDetailScreen(bookingId: bookingId);
          },
          ProductListScreen.routeName: (ctx) {
            final args =
            ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            return ProductListScreen(
              categoryId: args?['initialCategoryId'] as String?,
              categoryName: args?['initialCategoryName'] as String?,
              sectionTitle: args?['sectionTitle'] as String?,
              searchQuery: args?['initialSearchQuery'] as String?,
            );
          },
          SupportChatScreen.routeName: (ctx) => const SupportChatScreen(),
          AddEditTourScreen.routeName: (context) => const AddEditTourScreen(),

          // THÊM ROUTE CHO BLOG LIST
          BlogListScreen.routeName: (ctx) => const BlogListScreen(),

          // #### BẮT ĐẦU: THÊM ROUTE CHO REVIEW LIST SCREEN ####
          ReviewListScreen.routeName: (ctx) => const ReviewListScreen(),
          PartnershipScreen.routeName: (ctx) => const PartnershipScreen(),
          // #### KẾT THÚC: THÊM ROUTE CHO REVIEW LIST SCREEN ####

          // ======================================================
          // #### XÓA BỎ CÁC ROUTES GÂY LỖI ####
          // Các route cho /flight-search, /flight-results,
          // /hotel-search, /hotel-results, và HotelDetailScreen.routeName
          // đã được XÓA BỎ khỏi đây.
          // `LandingScreen` sẽ quản lý chúng.
          // ======================================================
        },

        // ======================================================
        // #### THÊM LOGIC XỬ LÝ ROUTE BLOG DETAIL VÀO ĐÂY ####
        // ======================================================
        onGenerateRoute: (settings) {
          developer.log(
              "onGenerateRoute for: ${settings.name} with args: ${settings.arguments}",
              name: "MyApp.Routing");

          final args = settings.arguments; // Lấy arguments

          // --- LOGIC CHO BLOG DETAIL ---
          if (settings.name == BlogDetailScreen.routeName) {
            if (args is String) { // Mong đợi articleId là String
              return MaterialPageRoute(
                builder: (context) => BlogDetailScreen(articleId: args),
              );
            }
            // Fallback nếu args sai
            developer.log(
                "Error onGenerateRoute: Invalid arguments for BlogDetailScreen. Expected String.",
                name: "MyApp.Routing.Error");
            return MaterialPageRoute(builder: (_) => const BlogListScreen());
          }

          // --- LOGIC CŨ (GIỮ NGUYÊN) ---
          if (settings.name == ProductDetailScreen.routeName) {
            final argsMap = args as Map<String, dynamic>?;
            final productId = argsMap?['appwriteProductId'] as String?;

            if (productId != null && productId.isNotEmpty) {
              return MaterialPageRoute(
                builder: (context) => ProductDetailScreen(
                  appwriteProductId: productId,
                  appwriteTour: argsMap?['appwriteTour'], // Thêm tham số này
                  isAdminView: argsMap?['isAdminView'] as bool? ?? false,
                  allowReview: argsMap?['allowReview'] as bool? ?? false,
                  orderId: argsMap?['orderId'] as String?,
                  orderItemId: argsMap?['orderItemId'] as String?,
                  relatedReviewId: argsMap?['relatedReviewId'] as String?, // Thêm tham số này
                ),
              );
            }

            developer.log(
                "Error onGenerateRoute: appwriteProductId is null or empty for ProductDetailScreen.",
                name: "MyApp.Routing.Error");
            return MaterialPageRoute(builder: (_) => const LandingScreen());
          }

          if (settings.name == ResetPasswordScreen.routeName) {
            Map<String, String>? routeArgs =
            args as Map<String, String>?;
            String? userIdFromArgs, secretFromArgs;

            if (routeArgs != null) {
              userIdFromArgs = routeArgs['userId'];
              secretFromArgs = routeArgs['secret'];
            }
            if (kIsWeb && (userIdFromArgs == null || secretFromArgs == null)) {
              final currentUri = Uri.base;
              String pathToCheck = currentUri.path;
              final expectedRouteName =
              ResetPasswordScreen.routeName.startsWith('/')
                  ? ResetPasswordScreen.routeName.substring(1)
                  : ResetPasswordScreen.routeName;

              if (currentUri.hasFragment) {
                pathToCheck = (currentUri.fragment.startsWith('/')
                    ? currentUri.fragment.substring(1)
                    : currentUri.fragment)
                    .split('?')
                    .first;
              } else {
                pathToCheck = currentUri.path.startsWith('/')
                    ? currentUri.path.substring(1)
                    : currentUri.path;
              }

              if (pathToCheck == expectedRouteName) {
                userIdFromArgs =
                    currentUri.queryParameters['userId'] ?? userIdFromArgs;
                secretFromArgs =
                    currentUri.queryParameters['secret'] ?? secretFromArgs;
              }
            }

            if (userIdFromArgs != null &&
                userIdFromArgs.isNotEmpty &&
                secretFromArgs != null &&
                secretFromArgs.isNotEmpty) {
              return MaterialPageRoute(
                builder: (context) => ResetPasswordScreen(
                  userId: userIdFromArgs!,
                  secret: secretFromArgs!,
                ),
              );
            }
            developer.log(
                "Error onGenerateRoute: Missing userId or secret for ResetPasswordScreen. Args: ${settings.arguments}, URI: ${Uri.base}",
                name: "MyApp.Routing.Error");
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          }

          if (settings.name == LandingScreen.routeName) {
            final argsMap = args as Map<String, dynamic>?;
            return MaterialPageRoute(
              builder: (context) => LandingScreen(
                initialSearchQuery: argsMap?['initialSearchQuery'] as String?,
                initialCategoryId: argsMap?['initialCategoryId'] as String?,
                initialCategoryName: argsMap?['initialCategoryName'] as String?,
                initialMobileTabIndex:
                argsMap?['initialMobileTabIndex'] as int? ?? 0,
              ),
            );
          }

          developer.log(
              "Warning: Route not handled in onGenerateRoute: ${settings.name}. Falling back.",
              name: "MyApp.Routing.Warning");
          // Nếu không có route nào khớp, trả về màn hình ban đầu
          return MaterialPageRoute(builder: (_) => _getInitialScreen());
        },
      ),
    );
  }
}