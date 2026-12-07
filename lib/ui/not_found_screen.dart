import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/ui/widgets/empty_state.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: Icons.explore_off_outlined,
          title: 'Page not found',
          message: 'Nothing lives at "$location". Head back to the sales floor.',
          action: FilledButton.icon(
            onPressed: () => context.go(Routes.home),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to home'),
          ),
        ),
      ),
    );
  }
}
