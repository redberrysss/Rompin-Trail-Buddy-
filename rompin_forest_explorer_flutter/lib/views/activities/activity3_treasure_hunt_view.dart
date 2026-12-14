import 'package:flutter/material.dart';
import '../../viewmodels/treasure_hunt_controller.dart';
import '../main_tab_view.dart';
import 'treasure_completion_screen.dart';
import 'treasure_hunt_main_screen.dart';
import 'treasure_preview_screen.dart';

enum _TreasurePage { main, preview, completion }

class Activity3TreasureHuntView extends StatefulWidget {
  const Activity3TreasureHuntView({
    super.key,
    required this.participantID,
    required this.participantName,
  });
  final String participantID, participantName;
  @override
  State<Activity3TreasureHuntView> createState() =>
      _Activity3TreasureHuntViewState();
}

class _Activity3TreasureHuntViewState extends State<Activity3TreasureHuntView> {
  late final TreasureHuntController controller;
  _TreasurePage page = _TreasurePage.main;
  @override
  void initState() {
    super.initState();
    controller = TreasureHuntController(
      participantId: widget.participantID,
      participantName: widget.participantName,
    );
    _load();
  }

  Future<void> _load() async {
    await controller.initialize();
    if (mounted && controller.state.isProcessed) {
      setState(() => page = _TreasurePage.completion);
    }
  }

  void _selectTab(int index) {
    if (index == 2) return;
    mainTabIndexNotifier.value = index;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<bool> _confirmSkip() async {
    final item = controller.currentItem;
    if (item == null) return false;
    return await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Langkau Item'),
            content: Text('Adakah anda pasti mahu melangkau ${item.name}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Langkau'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _skip() async {
    if (await _confirmSkip() && await controller.skip() && mounted) {
      setState(
        () => page = controller.state.isProcessed
            ? _TreasurePage.completion
            : _TreasurePage.main,
      );
    }
  }

  void _saved() {
    if (mounted) {
      setState(
        () => page = controller.state.isProcessed
            ? _TreasurePage.completion
            : _TreasurePage.main,
      );
    }
  }

  Future<void> _finish() async {
    if (await controller.finalize() && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return switch (page) {
      _TreasurePage.main => TreasureHuntMainScreen(
        controller: controller,
        onBack: () => Navigator.pop(context),
        onPreview: () => setState(() => page = _TreasurePage.preview),
        onSkip: _skip,
        onTabSelected: _selectTab,
      ),
      _TreasurePage.preview => TreasurePreviewScreen(
        controller: controller,
        onBack: () {
          controller.discardPreview();
          setState(() => page = _TreasurePage.main);
        },
        onSaved: _saved,
        onSkip: _skip,
        onTabSelected: _selectTab,
      ),
      _TreasurePage.completion => TreasureCompletionScreen(
        controller: controller,
        onBack: () => setState(() => page = _TreasurePage.main),
        onFinish: _finish,
        onTabSelected: _selectTab,
      ),
    };
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
