import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';
import '../widgets/luma_card.dart';

/// Clean placeholder screen for tabs/routes owned by Members 2–4.
class ModulePlaceholderScreen extends StatelessWidget {
  const ModulePlaceholderScreen({
    super.key,
    required this.title,
    required this.ownerLabel,
    required this.description,
    required this.icon,
    this.showAppBar = true,
  });

  final String title;
  final String ownerLabel;
  final String description;
  final IconData icon;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: showAppBar ? AppBar(title: Text(title)) : null,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: LumaCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EmptyState(
                      icon: icon,
                      title: title,
                      description: description,
                    ),
                    const SizedBox(height: 4),
                    Chip(
                      label: Text(
                        ownerLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.1,
                      ),
                      side: BorderSide.none,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
