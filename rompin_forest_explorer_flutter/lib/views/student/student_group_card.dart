import 'package:flutter/material.dart';
import '../../services/group_service.dart';
import '../../theme/app_theme.dart';

/// Recovery for optional invitation setup after an account already exists.
class StudentGroupCard extends StatefulWidget {
  const StudentGroupCard({
    super.key,
    required this.userId,
    required this.userName,
    this.loadGroup,
    this.joinGroup,
  });
  final String userId, userName;
  final Future<String?> Function()? loadGroup;
  final Future<void> Function(String code)? joinGroup;
  @override
  State<StudentGroupCard> createState() => _StudentGroupCardState();
}

class _StudentGroupCardState extends State<StudentGroupCard> {
  final _invitation = TextEditingController();
  String? _code, _error;
  bool _loading = true, _joining = false, _loadFailed = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _invitation.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadFailed = false;
    });
    try {
      final code =
          await (widget.loadGroup?.call() ??
                  GroupService.instance.restoreGroupForUser(widget.userId))
              .timeout(const Duration(seconds: 15));
      if (mounted) setState(() => _code = code);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _error =
              'Kumpulan tidak dapat dimuatkan. Semak sambungan dan cuba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _join() async {
    if (_joining) return;
    final code = _invitation.text.trim().toUpperCase();
    if (code.isEmpty || code.contains('/')) {
      setState(() => _error = 'Masukkan kod jemputan yang sah.');
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      await (widget.joinGroup?.call(code) ??
              GroupService.instance.joinGroup(
                code: code,
                userId: widget.userId,
                userName: widget.userName,
                role: 'participant',
              ))
          .timeout(const Duration(seconds: 20));
      if (mounted) setState(() => _code = code);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Kumpulan belum disahkan. Semak kod dengan fasilitator dan cuba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kumpulan saya',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else if (_loadFailed) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: const TextStyle(color: AppTheme.error),
              ),
            ),
            TextButton(
              onPressed: _load,
              child: const Text('Muat semula kumpulan'),
            ),
          ],
          if (!_loading && _code != null)
            Text('Kod kumpulan: $_code')
          else if (!_loading && !_loadFailed) ...[
            const Text(
              'Ada kod daripada fasilitator? Sertai kumpulan untuk berkongsi aktiviti anda.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _invitation,
              enabled: !_joining,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Kod jemputan'),
              onSubmitted: (_) => _join(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppTheme.error),
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _joining ? null : _join,
              child: Text(_joining ? 'Menyertai…' : 'Sertai kumpulan'),
            ),
          ],
        ],
      ),
    ),
  );
}
