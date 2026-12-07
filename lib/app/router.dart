import 'package:go_router/go_router.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/ui/dashboard/dashboard_screen.dart';
import 'package:multipos/ui/more/more_screen.dart';
import 'package:multipos/ui/more/settings_screen.dart';
import 'package:multipos/ui/more/staff_form_screen.dart';
import 'package:multipos/ui/more/staff_screen.dart';
import 'package:multipos/ui/not_found_screen.dart';
import 'package:multipos/ui/products/product_form_screen.dart';
import 'package:multipos/ui/products/products_screen.dart';
import 'package:multipos/ui/register/register_screen.dart';
import 'package:multipos/ui/reports/reports_screen.dart';
import 'package:multipos/ui/widgets/app_shell.dart';

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: Routes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.register,
                builder: (context, state) => const RegisterScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.products,
                builder: (context, state) => const ProductsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const ProductFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return ProductFormScreen(
                        productId: state.pathParameters['id'],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'staff',
                    builder: (context, state) => const StaffScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const StaffFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) {
                          return StaffFormScreen(
                            staffId: state.pathParameters['id'],
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      return NotFoundScreen(location: state.uri.toString());
    },
  );
}
