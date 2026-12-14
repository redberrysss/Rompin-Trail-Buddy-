import 'package:flutter/material.dart';

import '../../viewmodels/nature_walk_controller.dart';
import '../main_tab_view.dart';
import 'nature_walk_completion_screen.dart';
import 'nature_walk_intro_screen.dart';
import 'observation_task_screen.dart';

enum _NatureWalkPage { intro, observation, completion }

class Activity1NatureWalkView extends StatefulWidget {
  const Activity1NatureWalkView({
    super.key,
    required this.participantID,
    required this.participantName,
  });

  final String participantID;
  final String participantName;

  @override
  State<Activity1NatureWalkView> createState() =>
      _Activity1NatureWalkViewState();
}

class _Activity1NatureWalkViewState extends State<Activity1NatureWalkView> {
  late final NatureWalkController _controller;
  _NatureWalkPage _page = _NatureWalkPage.intro;

  @override
  void initState() {
    super.initState();
    _controller = NatureWalkController(
      participantId: widget.participantID,
      participantName: widget.participantName,
    );
    _load();
  }

  Future<void> _load() async {
    await _controller.initialize();
    if (!mounted) return;
    setState(() {
      if (_controller.state.isComplete) {
        _page = _NatureWalkPage.completion;
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showObservation() => setState(() {
    _page = _controller.state.isComplete
        ? _NatureWalkPage.completion
        : _NatureWalkPage.observation;
  });

  Future<void> _finish() async {
    if (_controller.state.completedAt == null) {
      final saved = await _controller.finalize();
      if (!saved || !mounted) return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  void _selectTab(int index) {
    if (index == 2) return;
    mainTabIndexNotifier.value = index;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showDiscoveries() => _selectTab(3);

  @override
  Widget build(BuildContext context) {
    if (_controller.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return switch (_page) {
      _NatureWalkPage.intro => NatureWalkIntroScreen(
        onBack: () => Navigator.of(context).pop(),
        onStart: _showObservation,
        onTabSelected: _selectTab,
      ),
      _NatureWalkPage.observation => ObservationTaskScreen(
        controller: _controller,
        onBack: () => setState(() => _page = _NatureWalkPage.intro),
        onCompleted: () => setState(() => _page = _NatureWalkPage.completion),
        onTabSelected: _selectTab,
      ),
      _NatureWalkPage.completion => NatureWalkCompletionScreen(
        controller: _controller,
        onBack: () => setState(() => _page = _NatureWalkPage.observation),
        onFinish: _finish,
        onDiscoveries: _showDiscoveries,
        onTabSelected: _selectTab,
      ),
    };
  }
}
