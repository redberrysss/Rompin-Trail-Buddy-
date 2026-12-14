import 'package:flutter/material.dart';
import 'widgets/permission_recovery.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/nature_art_controller.dart';
import '../main_tab_view.dart';

class PhysicalCraftScreen extends StatelessWidget {
  const PhysicalCraftScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onSaved,
    required this.onTabSelected,
  });
  final NatureArtController controller;
  final VoidCallback onBack, onSaved;
  final ValueChanged<int> onTabSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton.filledTonal(
                      onPressed: onBack,
                      icon: const Icon(Icons.chevron_left),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Fizikal - Hasil Kraf',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (controller.physicalPhoto != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.file(
                        controller.physicalPhoto!,
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    )
                  else
                    Container(
                      height: 260,
                      width: double.infinity,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 38,
                            backgroundColor: Color(0xFFDDF4E8),
                            child: Icon(
                              Icons.photo_camera_rounded,
                              size: 36,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Ambil gambar hasil kraf anda',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.secondaryText),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: controller.saving || controller.takingPhoto
                          ? null
                          : controller.takePhysicalPhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: Text(
                        controller.physicalPhoto == null
                            ? 'Ambil Gambar'
                            : 'Ambil Semula',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    initialValue: controller.title,
                    enabled: !controller.saving && !controller.takingPhoto,
                    maxLength: 60,
                    onChanged: controller.setTitle,
                    decoration: const InputDecoration(
                      labelText: 'Tajuk Karya',
                      hintText: 'Masukkan tajuk...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (controller.uploadProgress > 0)
                    LinearProgressIndicator(value: controller.uploadProgress),
                  PermissionRecovery(message: controller.errorMessage),
                  if (controller.errorMessage != null)
                    Text(
                      controller.errorMessage!,
                      style: const TextStyle(color: AppTheme.error),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: FilledButton.icon(
                      onPressed: controller.saving || controller.takingPhoto
                          ? null
                          : () async {
                              if (await controller.savePhysical()) onSaved();
                            },
                      icon: const Icon(Icons.save),
                      label: const Text('Simpan Karya Seni'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: AppBottomNavigationBar(
      isFacilitator: false,
      currentIndex: 2,
      onSelected: onTabSelected,
    ),
  );
}
