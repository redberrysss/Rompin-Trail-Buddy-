import 'package:flutter/material.dart';
import '../../viewmodels/nature_art_controller.dart';
import '../main_tab_view.dart';
import 'nature_art_mode_screen.dart';
import 'nature_collage_editor_screen.dart';
import 'physical_craft_screen.dart';

enum _ArtPage { mode, digital, physical }

class Activity4NatureArtView extends StatefulWidget {
  const Activity4NatureArtView({
    super.key,
    required this.participantID,
    required this.participantName,
  });
  final String participantID, participantName;
  @override
  State<Activity4NatureArtView> createState() => _Activity4NatureArtViewState();
}

class _Activity4NatureArtViewState extends State<Activity4NatureArtView> {
  late final NatureArtController controller;
  _ArtPage page = _ArtPage.mode;
  @override
  void initState() {
    super.initState();
    controller = NatureArtController(
      participantId: widget.participantID,
      participantName: widget.participantName,
    );
    controller.initialize();
  }

  Future<void> _selectTab(int index) async {
    if (index == 2) return;
    if (!await _canLeave()) return;
    if (!mounted) return;
    mainTabIndexNotifier.value = index;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<bool> _canLeave() async {
    if (controller.saving || controller.capturing || controller.takingPhoto) {
      return false;
    }
    if (!controller.dirty) return true;
    return await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Karya belum disimpan'),
            content: const Text(
              'Karya belum disimpan. Adakah anda mahu keluar?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _backToMode() async {
    if (await _canLeave() && mounted) {
      controller.newDigital();
      controller.clearPhysical();
      setState(() => page = _ArtPage.mode);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: page == _ArtPage.mode,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _backToMode();
    },
    child: switch (page) {
      _ArtPage.mode => NatureArtModeScreen(
        onBack: () => Navigator.pop(context),
        onDigital: () {
          controller.newDigital();
          setState(() => page = _ArtPage.digital);
        },
        onPhysical: () {
          controller.newDigital();
          setState(() => page = _ArtPage.physical);
        },
        onTabSelected: _selectTab,
      ),
      _ArtPage.digital => NatureCollageEditorScreen(
        controller: controller,
        onBack: _backToMode,
        onSaved: () {},
        onTabSelected: _selectTab,
      ),
      _ArtPage.physical => PhysicalCraftScreen(
        controller: controller,
        onBack: _backToMode,
        onSaved: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hasil kraf berjaya disimpan.')),
          );
        },
        onTabSelected: _selectTab,
      ),
    },
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
