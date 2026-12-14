import 'dart:async';
import 'package:flutter/material.dart';
import '../../viewmodels/sensory_activity_controller.dart';
import '../main_tab_view.dart';
import 'sensory_activity_overview_screen.dart';
import 'sensory_completion_screen.dart';
import 'sensory_station_screen.dart';

enum _SensoryPage { overview, station, completion }

class Activity2SensoryView extends StatefulWidget {
  const Activity2SensoryView({
    super.key,
    required this.participantID,
    required this.participantName,
  });
  final String participantID, participantName;
  @override
  State<Activity2SensoryView> createState() => _Activity2SensoryViewState();
}

class _Activity2SensoryViewState extends State<Activity2SensoryView>
    with WidgetsBindingObserver {
  late final SensoryActivityController controller;
  _SensoryPage page = _SensoryPage.overview;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = SensoryActivityController(
      participantId: widget.participantID,
      participantName: widget.participantName,
    );
    _load();
  }

  Future<void> _load() async {
    await controller.initialize();
    if (mounted && controller.state.completedAt != null) {
      setState(() => page = _SensoryPage.completion);
    }
  }

  void _selectTab(int index) {
    if (index == 2) return;
    mainTabIndexNotifier.value = index;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _start() {
    if (controller.state.isProcessed) {
      setState(() => page = _SensoryPage.completion);
      return;
    }
    setState(() => page = _SensoryPage.station);
  }

  Future<void> _skipAll() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Langkau Aktiviti'),
        content: const Text(
          'Semua stesen yang belum selesai akan ditandakan sebagai dilangkau.',
        ),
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
    );
    if (yes == true && await controller.skipAll() && mounted) {
      setState(() => page = _SensoryPage.completion);
    }
  }

  void _processed() {
    if (controller.state.isProcessed) {
      setState(() => page = _SensoryPage.completion);
    }
  }

  Future<void> _finish() async {
    if (await controller.finalize() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return switch (page) {
      _SensoryPage.overview => SensoryActivityOverviewScreen(
        controller: controller,
        onBack: () => Navigator.pop(context),
        onStart: _start,
        onSkipAll: _skipAll,
        onTabSelected: _selectTab,
      ),
      _SensoryPage.station => SensoryStationScreen(
        controller: controller,
        onBack: () => setState(() => page = _SensoryPage.overview),
        onProcessed: _processed,
        onTabSelected: _selectTab,
      ),
      _SensoryPage.completion => SensoryCompletionScreen(
        controller: controller,
        onBack: () => setState(() => page = _SensoryPage.overview),
        onFinish: _finish,
        onTabSelected: _selectTab,
      ),
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && controller.isRecording) {
      unawaited(controller.stopRecording());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }
}
