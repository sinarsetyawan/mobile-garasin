/// Centralized route paths/names for go_router.
class Routes {
  Routes._();

  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const tenantSelection = '/tenant-selection';

  /// Ganti bengkel dari dalam app (push + pop, bukan go home).
  static const tenantSwitcher = '/tenant-selection?switcher=true';

  // Shell tabs
  static const home = '/home';
  static const bookingList = '/booking';
  static const antrian = '/antrian';
  static const cabangInfo = '/cabang';
  static const profile = '/profile';

  // Sub-routes
  static const antrianHistory = '/antrian/history';
  static const bookingCreate = '/booking/create';
  static const detailCabang = '/cabang/detail';
  static const promoList = '/promo';
  static const notifications = '/notifications';
  static const reminder = '/reminder';
  static const historyService = '/history/service';
  static const historyServiceDetail = '/history/service/detail';
  static const historyPenjualan = '/history/penjualan';
  static const historyPenjualanDetail = '/history/penjualan/detail';
  static const feedbackCreate = '/feedback/create';
  static const feedbackDetail = '/feedback/detail';
  static const profileDetail = '/profile/saya';
  static const membership = '/profile/membership';
  static const myVehicles = '/profile/vehicles';
  static const settings = '/profile/settings';
  static const changePassword = '/profile/change-password';
}
