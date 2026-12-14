import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionRecovery extends StatelessWidget {
  const PermissionRecovery({super.key, required this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (!(message?.toLowerCase().contains('kebenaran') ?? false)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.settings_outlined),
      label: const Text('Buka tetapan kebenaran'),
      onPressed: () async {
        final opened = await openAppSettings();
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Buka Tetapan peranti dan benarkan kamera atau mikrofon untuk aplikasi ini.',
              ),
            ),
          );
        }
      },
    );
  }
}
