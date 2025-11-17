// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get popularCategories => 'Popular Categories';

  @override
  String get searchProductsHint => 'Search for products...';

  @override
  String get management => 'Management';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get myOrders => 'My Orders';

  @override
  String get pending => 'Pending';

  @override
  String get processing => 'Processing';

  @override
  String get shipped => 'Shipped';

  @override
  String get rating => 'Rating';

  @override
  String get productListTitle => 'Products';

  @override
  String resultsFor(String query) {
    return 'Results for: \'$query\'';
  }

  @override
  String get noProductsFound => 'No products found.';

  @override
  String get filterAndSort => 'Filter & Sort';

  @override
  String get addressBook => 'Address Book';

  @override
  String get addNewAddress => 'Add New Address';

  @override
  String get confirmDeletion => 'Confirm Deletion';

  @override
  String deleteAddressConfirmation(String recipient, String address) {
    return 'Are you sure you want to delete the address \"$recipient - $address\"?';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get setAsDefault => 'Set as Default';

  @override
  String get shippingAddress => 'Shipping Address';

  @override
  String get manage => 'Manage';

  @override
  String get noDefaultAddress => 'No default address yet. Manage now!';

  @override
  String get viewAllOrders => 'View all orders';

  @override
  String get accountSecurity => 'Account Security';

  @override
  String get logOut => 'Log Out';

  @override
  String get yourCart => 'Your Cart';

  @override
  String get orderSummary => 'Order Summary';

  @override
  String proceedToCheckout(int itemCount) {
    return 'Proceed to Checkout ($itemCount)';
  }

  @override
  String get editAddress => 'Edit Address';

  @override
  String get addANewAddress => 'Add a New Address';

  @override
  String get orderDetails => 'Order Details';

  @override
  String orderNumber(String orderId) {
    return 'Order #$orderId';
  }

  @override
  String get review => 'Review';

  @override
  String get appTitle => 'Wanderlust';

  @override
  String get home => 'Home';

  @override
  String get products => 'Products';

  @override
  String get tours => 'Tours';

  @override
  String get blog => 'Blog';

  @override
  String get logout => 'Logout';

  @override
  String get adminPanel => 'Admin Panel';

  @override
  String get myProfile => 'My Profile';

  @override
  String get cart => 'Cart';

  @override
  String get heroTitle => 'Discover The World';

  @override
  String get heroSubtitle => 'Find tours, products, and more.';

  @override
  String get featuredTours => 'Featured Tours';

  @override
  String get ourProducts => 'Our Products';

  @override
  String get recentBlogPosts => 'Recent Blog Posts';

  @override
  String get viewAll => 'View All';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get loginSuccess => 'Login successful!';

  @override
  String loginFailed(Object error) {
    return 'Login failed: $error';
  }

  @override
  String get name => 'Full Name';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get registrationSuccess => 'Registration successful!';

  @override
  String registrationFailed(Object error) {
    return 'Registration failed: $error';
  }

  @override
  String get productDetails => 'Product Details';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get tourDetails => 'Tour Details';

  @override
  String get bookNow => 'Book Now';

  @override
  String get reviews => 'Reviews';

  @override
  String get shoppingCart => 'Shopping Cart';

  @override
  String get checkout => 'Checkout';

  @override
  String get total => 'Total';

  @override
  String get emptyCart => 'Your cart is empty.';

  @override
  String get continueShopping => 'Continue Shopping';

  @override
  String get orderHistory => 'Order History';

  @override
  String get orderDate => 'Order Date';

  @override
  String get status => 'Status';

  @override
  String get price => 'Price';

  @override
  String get quantity => 'Quantity';

  @override
  String get supportChat => 'Support Chat';

  @override
  String get typeYourMessage => 'Type your message...';

  @override
  String get profile => 'Profile';

  @override
  String get updateProfile => 'Update Profile';

  @override
  String get addresses => 'Addresses';

  @override
  String get save => 'Save';

  @override
  String get street => 'Street';

  @override
  String get city => 'City';

  @override
  String get state => 'State';

  @override
  String get zipCode => 'ZIP Code';

  @override
  String get country => 'Country';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get userManagement => 'User Management';

  @override
  String get productManagement => 'Product Management';

  @override
  String get tourManagement => 'Tour Management';

  @override
  String get orderManagement => 'Order Management';

  @override
  String get bookingManagement => 'Booking Management';

  @override
  String get couponManagement => 'Coupon Management';

  @override
  String get adminSupport => 'Support (Admin)';

  @override
  String get simpleDashboard => 'Simple Dashboard';

  @override
  String get advancedDashboard => 'Advanced Dashboard';

  @override
  String get users => 'Users';

  @override
  String get orders => 'Orders';

  @override
  String get bookings => 'Bookings';

  @override
  String get totalRevenue => 'Total Revenue';

  @override
  String get recentOrders => 'Recent Orders';

  @override
  String get customer => 'Customer';

  @override
  String get revenue => 'Revenue';

  @override
  String get salesOverTime => 'Sales Over Time';

  @override
  String get customerDemographics => 'Customer Demographics';

  @override
  String get topProducts => 'Top Products';

  @override
  String get allUsers => 'All Users';

  @override
  String get actions => 'Actions';

  @override
  String get edit => 'Edit';

  @override
  String get makeAdmin => 'Make Admin';

  @override
  String get removeAdmin => 'Remove Admin';

  @override
  String get allProducts => 'All Products';

  @override
  String get addNewProduct => 'Add New Product';

  @override
  String get productName => 'Product Name';

  @override
  String get description => 'Description';

  @override
  String get imageUrl => 'Image URL';

  @override
  String get category => 'Category';

  @override
  String get allTours => 'All Tours';

  @override
  String get addNewTour => 'Add New Tour';

  @override
  String get tourName => 'Tour Name';

  @override
  String get location => 'Location';

  @override
  String get duration => 'Duration';

  @override
  String get allOrders => 'All Orders';

  @override
  String get orderID => 'Order ID';

  @override
  String get allBookings => 'All Bookings';

  @override
  String get bookingID => 'Booking ID';

  @override
  String get tour => 'Tour';

  @override
  String get bookingDate => 'Booking Date';

  @override
  String get allCoupons => 'All Coupons';

  @override
  String get addNewCoupon => 'Add New Coupon';

  @override
  String get code => 'Code';

  @override
  String get discount => 'Discount';

  @override
  String get expiresAt => 'Expires At';

  @override
  String get viewDetails => 'View Details';

  @override
  String get updateStatus => 'Update Status';

  @override
  String get delivered => 'Delivered';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get confirmed => 'Confirmed';

  @override
  String get completed => 'Completed';

  @override
  String get applyCoupon => 'Apply Coupon';

  @override
  String get couponApplied => 'Coupon applied successfully!';

  @override
  String get invalidCoupon => 'Invalid or expired coupon.';

  @override
  String get placeOrder => 'Place Order';

  @override
  String get orderSuccess => 'Order placed successfully!';

  @override
  String get orderFailed => 'Order failed. Please try again.';

  @override
  String get thankYouForYourOrder => 'Thank you for your order!';

  @override
  String get yourOrderNumberIs => 'Your order number is';

  @override
  String get backToHome => 'Back To Home';

  @override
  String get profileUpdatedSuccess => 'Profile updated successfully!';

  @override
  String get profileUpdatedFailed => 'Failed to update profile.';

  @override
  String get passwordResetEmailSent => 'Password reset email sent.';

  @override
  String get passwordResetFailed => 'Failed to send password reset email.';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get search => 'Search...';

  @override
  String get noResultsFound => 'No results found.';

  @override
  String get featuredImage => 'Featured Image';

  @override
  String get selectDate => 'Select date';

  @override
  String get availableDates => 'Available Dates';

  @override
  String get numberOfPeople => 'Number of People';

  @override
  String get readMore => 'Read More';

  @override
  String get submitReview => 'Submit Review';

  @override
  String get yourRating => 'Your Rating';

  @override
  String get yourReview => 'Your Review';

  @override
  String get reviewSubmitted => 'Review submitted successfully!';

  @override
  String get reviewFailed => 'Failed to submit review.';

  @override
  String get bookFlight => 'Book Flight';

  @override
  String get bookHotel => 'Book Hotel';

  @override
  String get flightBooking => 'Flight Booking';

  @override
  String get hotelBooking => 'Hotel Booking';

  @override
  String get searchFlights => 'Search Flights';

  @override
  String get searchHotels => 'Search Hotels';

  @override
  String get flightResults => 'Flight Results';

  @override
  String get hotelResults => 'Hotel Results';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get departureDate => 'Departure Date';

  @override
  String get returnDate => 'Return Date (Optional)';

  @override
  String get passengers => 'Passengers';

  @override
  String get checkInDate => 'Check-in Date';

  @override
  String get checkOutDate => 'Check-out Date';

  @override
  String get guests => 'Guests';

  @override
  String get searchLocation => 'City, location, or hotel';

  @override
  String get bookRoom => 'Book Room';
}
