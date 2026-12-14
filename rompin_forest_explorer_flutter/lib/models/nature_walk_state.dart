import 'package:cloud_firestore/cloud_firestore.dart';

enum ObservationStatus { pending, completed, skipped }

class NatureWalkItem {
  const NatureWalkItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.instruction,
    required this.order,
    this.status = ObservationStatus.pending,
    this.completionMethod,
    this.imageUrl,
    this.storagePath,
    this.manualValue,
    this.ocrEnabled = false,
    this.ocrText,
    this.completedAt,
  });

  final String id;
  final String name;
  final String icon;
  final String instruction;
  final int order;
  final ObservationStatus status;
  final String? completionMethod;
  final String? imageUrl;
  final String? storagePath;
  final String? manualValue;
  final bool ocrEnabled;
  final String? ocrText;
  final DateTime? completedAt;

  static const defaults = [
    NatureWalkItem(
      id: 'bird',
      name: 'Burung',
      icon: '🐦',
      instruction: 'Ambil gambar objek ini',
      order: 1,
    ),
    NatureWalkItem(
      id: 'butterfly',
      name: 'Rama-rama',
      icon: '🦋',
      instruction: 'Ambil gambar objek ini',
      order: 2,
    ),
    NatureWalkItem(
      id: 'insect',
      name: 'Serangga',
      icon: '🐛',
      instruction: 'Ambil gambar objek ini',
      order: 3,
    ),
    NatureWalkItem(
      id: 'leaf',
      name: 'Daun',
      icon: '🍃',
      instruction: 'Ambil gambar objek ini',
      order: 4,
    ),
    NatureWalkItem(
      id: 'flower',
      name: 'Bunga',
      icon: '🌸',
      instruction: 'Ambil gambar objek ini',
      order: 5,
    ),
    NatureWalkItem(
      id: 'tree',
      name: 'Pokok',
      icon: '🌳',
      instruction: 'Ambil gambar objek ini',
      order: 6,
    ),
  ];

  NatureWalkItem copyWith({
    ObservationStatus? status,
    String? completionMethod,
    String? imageUrl,
    String? storagePath,
    String? manualValue,
    bool? ocrEnabled,
    String? ocrText,
    DateTime? completedAt,
  }) {
    return NatureWalkItem(
      id: id,
      name: name,
      icon: icon,
      instruction: instruction,
      order: order,
      status: status ?? this.status,
      completionMethod: completionMethod ?? this.completionMethod,
      imageUrl: imageUrl ?? this.imageUrl,
      storagePath: storagePath ?? this.storagePath,
      manualValue: manualValue ?? this.manualValue,
      ocrEnabled: ocrEnabled ?? this.ocrEnabled,
      ocrText: ocrText ?? this.ocrText,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  factory NatureWalkItem.fromMap(
    NatureWalkItem definition,
    Map<String, dynamic> data,
  ) {
    final rawStatus = data['status']?.toString();
    final status = ObservationStatus.values.firstWhere(
      (value) => value.name == rawStatus,
      orElse: () => ObservationStatus.pending,
    );
    return definition.copyWith(
      status: status,
      completionMethod: data['completionMethod']?.toString(),
      imageUrl: data['imageUrl']?.toString(),
      storagePath: data['storagePath']?.toString(),
      manualValue: data['manualValue']?.toString(),
      ocrEnabled: data['ocrEnabled'] == true,
      ocrText: data['ocrText']?.toString(),
      completedAt: _date(data['completedAt']),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'itemId': id,
    'itemName': name,
    'icon': icon,
    'instruction': instruction,
    'order': order,
    'status': status.name,
    'completionMethod': completionMethod,
    'imageUrl': imageUrl,
    'storagePath': storagePath,
    'manualValue': manualValue,
    'ocrEnabled': ocrEnabled,
    'ocrText': ocrText,
    'updatedAt': FieldValue.serverTimestamp(),
    if (status == ObservationStatus.completed)
      'completedAt': FieldValue.serverTimestamp(),
  };

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return value is String ? DateTime.tryParse(value) : null;
  }
}

class NatureWalkState {
  const NatureWalkState({
    required this.items,
    this.startedAt,
    this.completedAt,
  });

  final List<NatureWalkItem> items;
  final DateTime? startedAt;
  final DateTime? completedAt;

  int get completedCount =>
      items.where((item) => item.status == ObservationStatus.completed).length;
  int get skippedCount =>
      items.where((item) => item.status == ObservationStatus.skipped).length;
  int get processedCount => completedCount + skippedCount;
  double get progress => processedCount / items.length;
  int get percentage => (progress * 100).floor();
  bool get isComplete => processedCount == items.length;
  int get firstPendingIndex =>
      items.indexWhere((item) => item.status == ObservationStatus.pending);
}
