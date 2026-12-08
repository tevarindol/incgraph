import 'package:flutter/material.dart';

class ProjectErrorBanner extends StatelessWidget {
  const ProjectErrorBanner({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(message),
      actions: [TextButton(onPressed: onDismiss, child: const Text('Закрити'))],
    );
  }
}
