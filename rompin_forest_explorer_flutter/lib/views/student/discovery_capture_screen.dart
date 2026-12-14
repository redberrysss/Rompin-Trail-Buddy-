import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/nature_recognition_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/forest_art.dart';

class CapturedDiscovery {
  const CapturedDiscovery({
    required this.path,
    required this.name,
    required this.category,
    this.prediction,
  });
  final String path, name, category;
  final NaturePrediction? prediction;
}

class DiscoveryCaptureScreen extends StatefulWidget {
  const DiscoveryCaptureScreen({
    super.key,
    this.recognize,
    this.initialCategory = 'Lain-lain',
  });
  final Future<NaturePrediction?> Function(String path)? recognize;
  final String initialCategory;
  @override
  State<DiscoveryCaptureScreen> createState() => _DiscoveryCaptureScreenState();
}

class _DiscoveryCaptureScreenState extends State<DiscoveryCaptureScreen> {
  final _picker = ImagePicker();
  final _service = NatureRecognitionService();
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  String? _path, _error;
  String _category = 'Lain-lain';
  NaturePrediction? _prediction;
  bool _busy = false, _settings = false, _analyzed = false;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    if (Platform.isAndroid) _recoverCapture();
  }

  Future<void> _recoverCapture() async {
    setState(() => _busy = true);
    try {
      final lost = await _picker.retrieveLostData();
      if (!mounted) return;
      if (lost.files?.isNotEmpty ?? false) {
        setState(() => _path = lost.files!.first.path);
        await _analyze(alreadyBusy: true);
      } else if (lost.exception != null) {
        setState(
          () =>
              _error = 'Gambar terdahulu tidak dapat dipulihkan. Ambil semula.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Gambar terdahulu tidak dapat dipulihkan. Ambil semula.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _prediction = null;
      _settings = false;
    });
    try {
      if (source == ImageSource.camera) {
        final permission = await Permission.camera.request();
        if (!mounted) return;
        if (!permission.isGranted) {
          setState(() {
            _settings =
                permission.isPermanentlyDenied || permission.isRestricted;
            _error =
                'Benarkan akses kamera untuk mengambil gambar. Anda juga boleh memilih dari galeri.';
          });
          return;
        }
      }
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;
      setState(() {
        _path = photo.path;
        _prediction = null;
        _analyzed = false;
        _name.clear();
        _category = widget.initialCategory;
      });
      await _analyze(alreadyBusy: true);
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() {
          _settings = e.code.contains('denied');
          _error =
              'Kamera atau galeri tidak tersedia. Semak kebenaran dan cuba lagi.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gambar tidak dapat dibuka. Cuba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyze({bool alreadyBusy = false}) async {
    if (_busy && !alreadyBusy) return;
    final path = _path;
    if (path == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _prediction = null;
    });
    try {
      final prediction = await (widget.recognize ?? _service.recognize)(path);
      if (!mounted) return;
      setState(() {
        _prediction = prediction;
        _analyzed = true;
        if (prediction != null && prediction.isReliable) {
          _name.text = prediction.displayName;
          _category = prediction.category!;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _analyzed = false;
          if (e is RecognitionFailure && e.invalidImage) _path = null;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kenali alam')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Ambil gambar, semak cadangan AI, kemudian sahkan penemuan.',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                const Text(
                  'AI memproses gambar pada peranti. Gambar hanya dimuat naik ke akaun anda apabila disimpan. AI ini tidak mengenal pasti spesies atau keselamatan tumbuhan.',
                ),
                const SizedBox(height: 20),
                if (_path != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(
                      File(_path!),
                      cacheWidth: 1200,
                      height: 240,
                      fit: BoxFit.cover,
                      semanticLabel: 'Pratonton penemuan',
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 120,
                        child: Center(
                          child: Text('Gambar tidak dapat dipaparkan.'),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 180,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                    ),
                    child: const Stack(
                      children: [
                        Positioned.fill(child: ForestScene()),
                        Center(
                          child: CircleAvatar(
                            radius: 38,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.photo_camera_rounded,
                              size: 38,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _pick(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        _path == null ? 'Ambil gambar' : 'Ambil semula',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeri'),
                    ),
                  ],
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        LinearProgressIndicator(),
                        SizedBox(height: 12),
                        Text(
                          'Membuka gambar / menganalisis…',
                          semanticsLabel: 'Sedang memproses gambar',
                        ),
                      ],
                    ),
                  ),
                if (_error != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: const TextStyle(color: AppTheme.error),
                            ),
                          ),
                          if (_settings)
                            TextButton(
                              onPressed: () async {
                                await openAppSettings();
                              },
                              child: const Text('Buka tetapan'),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (_path != null && !_busy) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _prediction == null
                          ? (_analyzed
                                ? 'Tiada kategori alam yang dikenal pasti. Cuba gambar lebih dekat atau catat secara manual.'
                                : 'Analisis belum berjaya. Cuba lagi atau catat secara manual.')
                          : '${_prediction!.isReliable ? 'Cadangan AI' : 'AI kurang pasti'}: ${_prediction!.displayName} (${(_prediction!.confidence * 100).toStringAsFixed(0)}%). Sila semak.',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _analyze,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Analisis semula'),
                  ),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Nama objek',
                      hintText: 'Masukkan atau betulkan nama',
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? 'Masukkan nama objek.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    key: ValueKey(_category),
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items:
                        const [
                              'Pokok',
                              'Bunga',
                              'Serangga',
                              'Burung',
                              'Lain-lain',
                            ]
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => _category = v!),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () {
                      if (_busy) return;
                      if (_form.currentState!.validate()) {
                        setState(() => _busy = true);
                        Navigator.pop(
                          context,
                          CapturedDiscovery(
                            path: _path!,
                            name: _name.text.trim(),
                            category: _category,
                            prediction: _prediction,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Sahkan & simpan'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
