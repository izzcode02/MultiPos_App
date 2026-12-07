import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/utils/responsive.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    required this.child,
    this.floatingActionButton,
    this.bottomBar,
    this.maxWidth = 1280,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget child;
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final size = screenSizeOf(context);
    final pad = pagePadding(size);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: subtitle == null ? 64 : 76,
        titleSpacing: size.isCompact ? 4 : 12,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          ...?actions,
          SizedBox(width: size.isCompact ? 4 : 12),
        ],
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomBar,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 0),
            child: child,
          ),
        ),
      ),
    );
  }
}

class ContentScrollView extends StatelessWidget {
  const ContentScrollView({
    super.key,
    required this.children,
    this.controller,
    this.padding,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      controller: controller,
      padding: padding ?? const EdgeInsets.only(bottom: 32),
      itemCount: children.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) => children[index],
    );
  }
}
