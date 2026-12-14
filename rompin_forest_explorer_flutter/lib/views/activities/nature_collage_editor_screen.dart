import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../models/nature_art_models.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/nature_art_controller.dart';
import '../main_tab_view.dart';

class NatureCollageEditorScreen extends StatefulWidget {
  const NatureCollageEditorScreen({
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
  State<NatureCollageEditorScreen> createState() =>
      _NatureCollageEditorScreenState();
}

class _NatureCollageEditorScreenState extends State<NatureCollageEditorScreen> {
  final GlobalKey canvasKey = GlobalKey();
  late final TextEditingController _title;
  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.controller.title);
    widget.controller.addListener(_syncTitle);
  }

  void _syncTitle() {
    final text = widget.controller.title;
    if (_title.text != text) {
      _title.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void didUpdateWidget(covariant NatureCollageEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncTitle);
      widget.controller.addListener(_syncTitle);
      _syncTitle();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTitle);
    _title.dispose();
    super.dispose();
  }

  double startScale = 1, startRotation = 0;
  static const stickers = {
    '⭐': 'Bintang',
    '☀️': 'Matahari',
    '☁️': 'Awan',
    '❤️': 'Hati',
    '🌈': 'Pelangi',
    '🦋': 'Kupu-kupu',
  };
  static const heading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w900,
    color: AppTheme.darkGreen,
  );

  Future<void> _save() async {
    if (widget.controller.saving || widget.controller.capturing) return;
    final validation = widget.controller.validateDigital();
    if (validation != null) {
      widget.controller.setError(validation);
      return;
    }
    widget.controller.setCapturing(true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Kanvas tidak tersedia.');
      final image = await boundary.toImage(pixelRatio: 2.2);
      Uint8List bytes;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('Kanvas tidak dapat dieksport.');
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
      if (!mounted) return;
      if (await widget.controller.saveDigital(bytes) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Karya seni berjaya disimpan.')),
        );
        widget.onSaved();
      }
    } catch (_) {
      if (mounted) {
        widget.controller.setError(
          'Kanvas tidak dapat disimpan. Cuba lagi; karya anda masih dikekalkan.',
        );
      }
    } finally {
      widget.controller.setCapturing(false);
    }
  }

  Future<void> _reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Set Semula'),
        content: const Text('Kosongkan kanvas, latar belakang dan tajuk?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Set Semula'),
          ),
        ],
      ),
    );
    if (yes == true) widget.controller.reset();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final c = widget.controller;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: _content(c),
              ),
            ),
          );
        },
      ),
    ),
    bottomNavigationBar: AppBottomNavigationBar(
      isFacilitator: false,
      currentIndex: 2,
      onSelected: widget.onTabSelected,
    ),
  );

  Widget _content(NatureArtController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          IconButton.filledTonal(
            onPressed: c.saving ? null : widget.onBack,
            icon: const Icon(Icons.chevron_left),
            style: IconButton.styleFrom(backgroundColor: Colors.white),
          ),
          const Expanded(
            child: Text(
              'Seni Alam Semula Jadi',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppTheme.darkGreen,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
      const SizedBox(height: 12),
      _progress(c.savedArtworks.isNotEmpty),
      const SizedBox(height: 18),
      _gallery(c),
      const SizedBox(height: 18),
      const Text('Kanvas', style: heading),
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, size) => ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: RepaintBoundary(
              key: canvasKey,
              child: ColoredBox(
                color: c.backgroundColor,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    if (c.elements.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'Pilih gambar dari galeri atau tambah stiker',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.secondaryText),
                          ),
                        ),
                      ),
                    ...c.elements.map(
                      (e) => _element(e, size.maxWidth, size.maxHeight),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      if (c.selectedId != null && !c.capturing)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: c.deleteSelected,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Padam item dipilih'),
          ),
        ),
      const SizedBox(height: 14),
      _background(c),
      const SizedBox(height: 18),
      const Text('Stiker', style: heading),
      const SizedBox(height: 8),
      _stickers(c),
      const SizedBox(height: 18),
      const Text('Tajuk Karya', style: heading),
      const SizedBox(height: 8),
      TextFormField(
        controller: _title,
        enabled: !c.saving && !c.capturing,
        maxLength: 60,
        onChanged: c.setTitle,
        decoration: const InputDecoration(
          hintText: 'Masukkan tajuk...',
          border: OutlineInputBorder(),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: c.canUndo && !c.saving ? c.undo : null,
              icon: const Icon(Icons.undo),
              label: const Text('Buat Asal'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: c.elements.isNotEmpty && !c.saving ? _reset : null,
              icon: const Icon(Icons.delete_sweep),
              label: const Text('Set Semula'),
            ),
          ),
        ],
      ),
      if (c.uploadProgress > 0) ...[
        const SizedBox(height: 12),
        LinearProgressIndicator(value: c.uploadProgress),
      ],
      if (c.errorMessage != null) ...[
        const SizedBox(height: 10),
        Text(c.errorMessage!, style: const TextStyle(color: AppTheme.error)),
      ],
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        height: 60,
        child: FilledButton.icon(
          onPressed: c.saving || c.capturing ? null : _save,
          icon: const Icon(Icons.save),
          label: const Text('Simpan Karya Seni'),
        ),
      ),
      const SizedBox(height: 22),
      _saved(c),
    ],
  );

  Widget _progress(bool done) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${done ? 1 : 0} daripada 1 selesai',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkGreen,
                ),
              ),
            ),
            Text(
              done ? '100%' : '0%',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: done ? 1 : 0,
          minHeight: 9,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: const Color(0xFFDDF4E8),
          color: AppTheme.emerald,
        ),
      ],
    ),
  );
  Widget _gallery(NatureArtController c) => Column(
    children: [
      Row(
        children: [
          const Expanded(child: Text('Galeri Penemuan Saya', style: heading)),
          Text('${c.selectedImages} dipilih'),
        ],
      ),
      const SizedBox(height: 8),
      if (c.loading)
        const CircularProgressIndicator()
      else if (c.gallery.isEmpty)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Belum ada gambar Penemuan. Lengkapkan aktiviti bergambar dahulu.',
            textAlign: TextAlign.center,
          ),
        )
      else
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: c.gallery.length,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (context, i) {
              final g = c.gallery[i];
              final selected = c.elements.any(
                (e) => e.sourceDiscoveryId == g.id,
              );
              return InkWell(
                onTap: () => c.addImage(g),
                child: Container(
                  width: 108,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: selected ? AppTheme.emerald : Colors.transparent,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          g.url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: ColoredBox(
                            color: Colors.black54,
                            child: Padding(
                              padding: const EdgeInsets.all(5),
                              child: Text(
                                '${g.label} · ${g.source}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );
  Widget _stickers(NatureArtController c) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: stickers.entries
          .map(
            (e) => Padding(
              padding: const EdgeInsets.only(right: 9),
              child: InkWell(
                onTap: () => c.addSticker(e.key),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 92,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Text(e.key, style: const TextStyle(fontSize: 31)),
                      Text(
                        e.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    ),
  );
  Widget _background(NatureArtController c) {
    const values = {
      'white': ('Putih', Colors.white),
      'leaf_green': ('Hijau Daun', Color(0xFFDDF4D5)),
      'sky_blue': ('Biru Langit', Color(0xFFDDEFFF)),
      'earth_brown': ('Coklat Tanah', Color(0xFFF1DFC3)),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Latar Belakang', style: heading),
        const SizedBox(height: 8),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: values.entries
              .map(
                (e) => InkWell(
                  onTap: () => c.setBackground(e.key),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: e.value.$2,
                      border: Border.all(
                        color: c.background == e.key
                            ? AppTheme.emerald
                            : Colors.black12,
                        width: c.background == e.key ? 3 : 1,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(e.value.$1),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _saved(NatureArtController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Hasil Karya Disimpan', style: heading),
      const SizedBox(height: 8),
      if (c.savedArtworks.isEmpty)
        const Text('Belum ada karya disimpan.')
      else
        ...c.savedArtworks.map(
          (a) => Card(
            child: ListTile(
              leading: a.imageUrl?.isNotEmpty == true
                  ? Image.network(
                      a.imageUrl!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    )
                  : const Icon(Icons.palette),
              title: Text(a.title),
              subtitle: Text(a.mode == 'digital' ? 'Digital' : 'Fizikal'),
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(
                  child: Image.network(
                    a.imageUrl!,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Gambar tidak dapat dimuatkan. Semak sambungan dan cuba lagi.',
                      ),
                    ),
                  ),
                ),
              ),
              trailing: a.mode == 'digital'
                  ? IconButton(
                      onPressed: () => c.edit(a),
                      icon: const Icon(Icons.edit),
                    )
                  : null,
            ),
          ),
        ),
    ],
  );
  Widget _element(ArtCanvasElement e, double w, double h) {
    final c = widget.controller;
    final selected = c.selectedId == e.id && !c.capturing;
    return Positioned(
      left: e.position.dx.clamp(-50, w - 35),
      top: e.position.dy.clamp(-50, h - 35),
      child: GestureDetector(
        onTap: () => c.select(e.id),
        onScaleStart: (_) {
          c.select(e.id);
          c.beginTransform();
          final current = c.elements.where((x) => x.id == e.id).firstOrNull;
          if (current == null) return;
          startScale = current.scale;
          startRotation = current.rotation;
        },
        onScaleUpdate: (d) {
          final current = c.elements.where((x) => x.id == e.id).firstOrNull;
          if (current == null) return;
          c.transform(
            e.id,
            position: Offset(
              (current.position.dx + d.focalPointDelta.dx).clamp(-50, w - 35),
              (current.position.dy + d.focalPointDelta.dy).clamp(-50, h - 35),
            ),
            scale: startScale * d.scale,
            rotation: startRotation + d.rotation,
          );
        },
        child: Transform.rotate(
          angle: e.rotation,
          child: Transform.scale(
            scale: e.scale,
            child: Container(
              width: e.type == CanvasElementType.sticker ? 68 : 120,
              height: e.type == CanvasElementType.sticker ? 68 : 100,
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? AppTheme.emerald : Colors.transparent,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: e.type == CanvasElementType.sticker
                  ? Center(
                      child: Text(
                        e.stickerValue!,
                        style: const TextStyle(fontSize: 48),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.network(
                        e.sourceUrl!,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
