abstract final class Routes {
  static const home = '/';
  static const register = '/register';
  static const products = '/products';
  static const productNew = '/products/new';
  static const reports = '/reports';
  static const more = '/more';
  static const staff = '/more/staff';
  static const staffNew = '/more/staff/new';
  static const settings = '/more/settings';

  static String product(String id) => '/products/$id';
  static String staffMember(String id) => '/more/staff/$id';
}
