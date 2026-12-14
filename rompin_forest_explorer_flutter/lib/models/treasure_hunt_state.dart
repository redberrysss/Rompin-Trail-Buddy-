import 'package:cloud_firestore/cloud_firestore.dart';

enum TreasureStatus { pending, completed, skipped }

class TreasureItem {
  const TreasureItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.instruction,
    required this.order,
    this.status = TreasureStatus.pending,
    this.imageUrl,
    this.storagePath,
    this.completionMethod,
    this.completedAt,
  });
  final String id, name, icon, instruction;
  final int order;
  final TreasureStatus status;
  final String? imageUrl, storagePath, completionMethod;
  final DateTime? completedAt;
  static const defaults = [
    TreasureItem(
      id: 'large_leaf',
      name: 'Daun Besar',
      icon: '🍃',
      instruction:
          'Cari sehelai daun yang lebih besar daripada tapak tangan kamu.',
      order: 1,
    ),
    TreasureItem(
      id: 'small_leaf',
      name: 'Daun Kecil',
      icon: '🍂',
      instruction:
          'Cari sehelai daun yang lebih kecil daripada tapak tangan kamu.',
      order: 2,
    ),
    TreasureItem(
      id: 'smooth_rock',
      name: 'Batu Licin',
      icon: '🪨',
      instruction: 'Cari batu yang licin dan selesa dipegang.',
      order: 3,
    ),
    TreasureItem(
      id: 'colorful_flower',
      name: 'Bunga Berwarna',
      icon: '🌺',
      instruction: 'Cari bunga yang mempunyai warna yang menarik.',
      order: 4,
    ),
    TreasureItem(
      id: 'long_branch',
      name: 'Ranting Panjang',
      icon: '🪵',
      instruction: 'Cari ranting yang panjang.',
      order: 5,
    ),
  ];
  factory TreasureItem.fromMap(
    TreasureItem definition,
    Map<String, dynamic> map,
  ) => TreasureItem(
    id: definition.id,
    name: definition.name,
    icon: definition.icon,
    instruction: definition.instruction,
    order: definition.order,
    status:
        TreasureStatus.values
            .where((e) => e.name == map['status'])
            .firstOrNull ??
        TreasureStatus.pending,
    imageUrl: (map['imageUrl'] ?? map['imageDownloadURL'])?.toString(),
    storagePath: (map['storagePath'] ?? map['imageStoragePath'])?.toString(),
    completionMethod: map['completionMethod']?.toString(),
    completedAt: _date(map['completedAt']),
  );
  TreasureItem copyWith({
    TreasureStatus? status,
    String? imageUrl,
    String? storagePath,
    String? completionMethod,
    DateTime? completedAt,
  }) => TreasureItem(
    id: id,
    name: name,
    icon: icon,
    instruction: instruction,
    order: order,
    status: status ?? this.status,
    imageUrl: imageUrl ?? this.imageUrl,
    storagePath: storagePath ?? this.storagePath,
    completionMethod: completionMethod ?? this.completionMethod,
    completedAt: completedAt ?? this.completedAt,
  );
  Map<String, dynamic> toMap() => {
    'itemId': id,
    'itemName': name,
    'instruction': instruction,
    'order': order,
    'status': status.name,
    'imageUrl': imageUrl,
    'storagePath': storagePath,
    'completionMethod': completionMethod,
    'updatedAt': FieldValue.serverTimestamp(),
    if (status == TreasureStatus.completed)
      'completedAt': FieldValue.serverTimestamp(),
  };
  static DateTime? _date(dynamic value) => value is Timestamp
      ? value.toDate()
      : value is DateTime
      ? value
      : value is String
      ? DateTime.tryParse(value)
      : null;
}

class TreasureHuntState {
  const TreasureHuntState({required this.items, this.completedAt});
  final List<TreasureItem> items;
  final DateTime? completedAt;
  int get completedCount =>
      items.where((e) => e.status == TreasureStatus.completed).length;
  int get skippedCount =>
      items.where((e) => e.status == TreasureStatus.skipped).length;
  int get processedCount => completedCount + skippedCount;
  int get percentage => (processedCount / items.length * 100).round();
  bool get isProcessed => processedCount == items.length;
  int get firstPendingIndex =>
      items.indexWhere((e) => e.status == TreasureStatus.pending);
}
