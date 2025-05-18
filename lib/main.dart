// final_project/lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'dart:developer' as developer;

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


// Screens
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
const String PRODUCTS_COLLECTION_ID = 'products';
const String USER_PROFILES_COLLECTION_ID = 'user_profiles';
const String USER_CARTS_COLLECTION_ID = 'user_carts';
const String PRODUCT_REVIEWS_COLLECTION_ID = 'product_reviews';
const String USER_ADDRESSES_COLLECTION_ID = 'user_addresses';
const String ORDERS_COLLECTION_ID = 'orders';
const String ORDER_ITEMS_COLLECTION_ID = 'order_items';
const String DISCOUNT_CODES_COLLECTION_ID = 'discount_codes';
const String ORDER_STATUS_HISTORY_COLLECTION_ID = 'order_status_history';
const String SUPPORT_MESSAGES_COLLECTION_ID = 'support_messages';

// --- STORAGE BUCKET IDs ---
const String AVATARS_BUCKET_ID = 'avatars';
const String PRODUCT_IMAGES_BUCKET_ID = 'product_images';
const String CHAT_IMAGES_BUCKET_ID = 'chat_images';

// --- FUNCTION IDs ---
const String YOUR_EMAIL_FUNCTION_ID = 'sendOrderConfirmationEmail';
const String YOUR_MIGRATE_GUEST_ORDERS_FUNCTION_ID = 'migrateGuestOrdersToUser';
const String AWARD_LOYALTY_POINTS_FUNCTION_ID = 'awardPointsOnOrderCompletion';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('vi_VN', null);
    developer.log("Date formatting for 'vi_VN' initialized.", name: "main");
  } catch (e) {
    developer.log("Error initializing date formatting for 'vi_VN': $e", name: "main.Error");
  }

  client = aw.Client();
  client
      .setEndpoint(APPWRITE_ENDPOINT)
      .setProject(APPWRITE_PROJECT_ID)
      .setSelfSigned(status: true); // CHỈ DÙNG CHO DEVELOPMENT, TẮT CHO PRODUCTION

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
        developer.log("Error checking Platform (expected on web): $e. Defaulting to no splash screen.", name: "MyAppInitialScreen");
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
      teams: teams, // << SỬA Ở ĐÂY: Truyền instance `teams` vào
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (ctx) => AuthProvider(account, teams)),
        ChangeNotifierProvider(create: (ctx) => ProductProvider(appwriteService: appwriteService)),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return CartProvider(appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return UserProfileProvider(appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) {
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return OrderProvider(appwriteService: appwriteService, authProvider: authProvider);
        }),
        ChangeNotifierProvider(create: (ctx) { // ChatProvider đã được thêm
          final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
          return ChatProvider(appwriteService: appwriteService, authProvider: authProvider);
        }),
        // Admin Providers
        ChangeNotifierProvider(create: (ctx) => AdminDashboardProvider(appwriteService)),
        ChangeNotifierProvider(create: (ctx) => AdminUserManagementProvider(appwriteService)),
        ChangeNotifierProvider(create: (ctx) => AdminProductProvider(appwriteService)),
        ChangeNotifierProvider(create: (ctx) => AdminOrderProvider(appwriteService)),
        ChangeNotifierProvider(create: (ctx) => AdminCouponProvider(appwriteService)),
        Provider<AppwriteService>.value(value: appwriteService),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'ChitsTech Store',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en', ''),
          Locale('vi', 'VN'),
        ],
        locale: const Locale('vi', 'VN'),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Colors.black,
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.dark(
            primary: const Color.fromRGBO(147,124,97,1),
            secondary: const Color.fromRGBO(187,161,132,1),
            surface: const Color(0xFF1C1C1E),
            error: const Color.fromRGBO(207,102,121,1),
            onPrimary: Colors.white,
            onSecondary: Colors.black,
            onSurface: Colors.white.withOpacity(0.9),
            onError: Colors.white,
            surfaceContainerHighest: const Color(0xFF3A3A3C),
            surfaceContainer: const Color(0xFF2C2C2E),
            onSurfaceVariant: Colors.grey[400],
          ).copyWith(background: Colors.black, onBackground: Colors.white.withOpacity(0.9)),
          cardTheme: CardTheme(
            color: const Color(0xFF1F1F1F),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
            margin: const EdgeInsets.symmetric(vertical: 5.0, horizontal: 8.0),
          ),
          appBarTheme: AppBarTheme(
            elevation: 0,
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white, size: 22),
            titleTextStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500, fontFamily: 'Roboto'),
          ),
          textTheme: TextTheme(
            bodyLarge: TextStyle(color: Colors.white.withOpacity(0.87), fontSize: 13, height: 1.5),
            bodyMedium: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11, height: 1.4),
            titleLarge: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 17, fontWeight: FontWeight.w600),
            titleMedium: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 13, fontWeight: FontWeight.w500),
            headlineSmall: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 20, fontWeight: FontWeight.bold),
            labelLarge: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
            labelSmall: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 10.5),
          ).apply(
            bodyColor: Colors.white.withOpacity(0.87),
            displayColor: Colors.white.withOpacity(0.95),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromRGBO(147,124,97,1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5, fontFamily: 'Roboto'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 3,
              minimumSize: const Size(0, 40),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor:  const Color.fromRGBO(187,161,132,1),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, fontFamily: 'Roboto'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF252525),
            hintStyle: TextStyle(color: Colors.grey[600], fontSize: 11),
            prefixIconColor: Colors.grey[500],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: BorderSide(color: Colors.white.withOpacity(0.15), width: 1.0)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: BorderSide(color: const Color.fromRGBO(147,124,97,1), width: 2.0)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: BorderSide(color: const Color.fromRGBO(207,102,121,1), width: 1.0)),
            focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: BorderSide(color: const Color.fromRGBO(207,102,121,1), width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
            isDense: false,
          ),
          iconTheme: IconThemeData(color: Colors.white.withOpacity(0.85), size: 20,),
          dividerColor: Colors.grey[850],
          useMaterial3: true,
        ),
        initialRoute: _getInitialScreen() is SplashScreen ? SplashScreen.routeName : LandingScreen.routeName,
        routes: {
          SplashScreen.routeName: (ctx) => const SplashScreen(),
          LandingScreen.routeName: (ctx) => const LandingScreen(),
          LoginScreen.routeName: (ctx) => const LoginScreen(),
          RegisterScreen.routeName: (ctx) => const RegisterScreen(),
          CartScreen.routeName: (ctx) => const CartScreen(),
          ProfileScreen.routeName: (ctx) => const ProfileScreen(),
          AddressListScreen.routeName: (ctx) => const AddressListScreen(),
          AddEditAddressScreen.routeName: (ctx) {
            final args = ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            return AddEditAddressScreen(addressToEdit: args?['addressToEdit'] as AppwriteAddress?);
          },
          CheckoutScreen.routeName: (ctx) => const CheckoutScreen(),
          OrderSuccessScreen.routeName: (ctx) => const OrderSuccessScreen(),
          OrderHistoryScreen.routeName: (ctx) => const OrderHistoryScreen(),
          OrderDetailScreenUser.routeName: (ctx) {
            final args = ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            final orderId = args?['orderId'] as String?;
            final AppwriteOrder? order = args?['order'] as AppwriteOrder?;
            if (orderId != null || order != null) {
              return OrderDetailScreenUser(orderId: orderId, order: order);
            }
            return const OrderHistoryScreen();
          },
          AdminLayoutScreen.routeName: (ctx) => const AdminLayoutScreen(),
          AddEditProductScreen.routeName: (ctx) {
            final productToEdit = ModalRoute.of(ctx)?.settings.arguments as AppwriteProduct?;
            return AddEditProductScreen(productToEdit: productToEdit);
          },
          ProductListScreen.routeName: (ctx) {
            final args = ModalRoute.of(ctx)?.settings.arguments as Map<String, dynamic>?;
            return ProductListScreen(
              categoryId: args?['initialCategoryId'] as String?,
              categoryName: args?['initialCategoryName'] as String?,
              sectionTitle: args?['sectionTitle'] as String?,
              searchQuery: args?['initialSearchQuery'] as String?,
            );
          },
          SupportChatScreen.routeName: (ctx) => const SupportChatScreen(),
        },
        onGenerateRoute: (settings) {
          developer.log("onGenerateRoute for: ${settings.name} with args: ${settings.arguments}", name: "MyApp.Routing");

          if (settings.name == ProductDetailScreen.routeName) {
            final args = settings.arguments as Map<String, dynamic>?;
            final productId = args?['appwriteProductId'] as String?;
            final bool isAdminView = args?['isAdminView'] as bool? ?? false;

            if (productId != null && productId.isNotEmpty) {
              return MaterialPageRoute(
                builder: (context) => ProductDetailScreen(
                  appwriteProductId: productId,
                  isAdminView: isAdminView,
                ),
              );
            }
            developer.log("Error onGenerateRoute: appwriteProductId is null or empty for ProductDetailScreen.", name: "MyApp.Routing.Error");
            return MaterialPageRoute(builder: (_) => const LandingScreen());
          }
          if (settings.name == ResetPasswordScreen.routeName) {
            Map<String, String>? routeArgs = settings.arguments as Map<String, String>?;
            String? userIdFromArgs, secretFromArgs;

            if (routeArgs != null) {
              userIdFromArgs = routeArgs['userId'];
              secretFromArgs = routeArgs['secret'];
            }
            if (kIsWeb && (userIdFromArgs == null || secretFromArgs == null)) {
              final currentUri = Uri.base;
              String pathToCheck = currentUri.path;
              final expectedRouteName = ResetPasswordScreen.routeName.startsWith('/')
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
                userIdFromArgs = currentUri.queryParameters['userId'] ?? userIdFromArgs;
                secretFromArgs = currentUri.queryParameters['secret'] ?? secretFromArgs;
              }
            }

            if (userIdFromArgs != null && userIdFromArgs.isNotEmpty &&
                secretFromArgs != null && secretFromArgs.isNotEmpty) {
              return MaterialPageRoute(
                builder: (context) => ResetPasswordScreen(
                  userId: userIdFromArgs!,
                  secret: secretFromArgs!,
                ),
              );
            }
            developer.log("Error onGenerateRoute: Missing userId or secret for ResetPasswordScreen. Args: ${settings.arguments}, URI: ${Uri.base}", name: "MyApp.Routing.Error");
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          }
          if (settings.name == LandingScreen.routeName && settings.arguments is Map<String, dynamic>) {
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => LandingScreen(
                initialSearchQuery: args['initialSearchQuery'] as String?,
                initialCategoryId: args['initialCategoryId'] as String?,
                initialCategoryName: args['initialCategoryName'] as String?,
                initialMobileTabIndex: args['initialMobileTabIndex'] as int? ?? 0,
              ),
            );
          }
          developer.log("Warning: Route not defined in onGenerateRoute: ${settings.name}. Falling back to initial screen.", name: "MyApp.Routing.Warning");
          return MaterialPageRoute(builder: (_) => _getInitialScreen());
        },
      ),
    );
  }
}
