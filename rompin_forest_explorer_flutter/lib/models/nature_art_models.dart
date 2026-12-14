import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum CanvasElementType { discoveryImage, sticker }

class ArtCanvasElement {
  const ArtCanvasElement({
    required this.id,
    required this.type,
    this.sourceDiscoveryId,
    this.sourceUrl,
    this.stickerValue,
    required this.position,
    this.scale = 1,
    this.rotation = 0,
    required this.zIndex,
  });
  final String id;
  final CanvasElementType type;
  final String? sourceDiscoveryId, sourceUrl, stickerValue;
  final Offset position;
  final double scale, rotation;
  final int zIndex;
  ArtCanvasElement copyWith({
    Offset? position,
    double? scale,
    double? rotation,
    int? zIndex,
  }) => ArtCanvasElement(
    id: id,
    type: type,
    sourceDiscoveryId: sourceDiscoveryId,
    sourceUrl: sourceUrl,
    stickerValue: stickerValue,
    position: position ?? this.position,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
    zIndex: zIndex ?? this.zIndex,
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'sourceDiscoveryId': sourceDiscoveryId,
    'sourceUrl': sourceUrl,
    'stickerValue': stickerValue,
    'x': position.dx,
    'y': position.dy,
    'scale': scale,
    'rotation': rotation,
    'zIndex': zIndex,
  };
  factory ArtCanvasElement.fromMap(Map<String, dynamic> m) => ArtCanvasElement(
    id: m['id']?.toString() ?? '',
    type: m['type'] == 'sticker'
        ? CanvasElementType.sticker
        : CanvasElementType.discoveryImage,
    sourceDiscoveryId: m['sourceDiscoveryId']?.toString(),
    sourceUrl: m['sourceUrl']?.toString(),
    stickerValue: m['stickerValue']?.toString(),
    position: Offset(
      (m['x'] as num?)?.toDouble() ?? 100,
      (m['y'] as num?)?.toDouble() ?? 100,
    ),
    scale: (m['scale'] as num?)?.toDouble() ?? 1,
    rotation: (m['rotation'] as num?)?.toDouble() ?? 0,
    zIndex: (m['zIndex'] as num?)?.toInt() ?? 0,
  );
}

class ArtGalleryImage {
  const ArtGalleryImage({
    required this.id,
    required this.url,
    required this.label,
    required this.source,
  });
  final String id, url, label, source;
}

class NatureArtwork {
  const NatureArtwork({
    required this.id,
    required this.title,
    required this.mode,
    required this.background,
    required this.elements,
    this.imageUrl,
    this.storagePath,
    this.createdAt,
    this.updatedAt,
  });
  final String id, title, mode, background;
  final List<ArtCanvasElement> elements;
  final String? imageUrl, storagePath;
  final DateTime? createdAt, updatedAt;
  factory NatureArtwork.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return NatureArtwork(
      id: d.id,
      title: m['title']?.toString() ?? '',
      mode: (m['mode'] ?? m['artworkType'] ?? 'digital').toString(),
      background: m['background']?.toString() ?? 'white',
      elements: (m['elements'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ArtCanvasElement.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      imageUrl: (m['imageUrl'] ?? m['artworkDownloadURL'])?.toString(),
      storagePath: (m['storagePath'] ?? m['artworkStoragePath'])?.toString(),
      createdAt: _date(m['createdAt']),
      updatedAt: _date(m['updatedAt']),
    );
  }
  static DateTime? _date(dynamic v) => v is Timestamp
      ? v.toDate()
      : v is DateTime
      ? v
      : v is String
      ? DateTime.tryParse(v)
      : null;
}

class ArtEditorSnapshot {
  const ArtEditorSnapshot(this.elements, this.background, this.title);
  final List<ArtCanvasElement> elements;
  final String background, title;
}
