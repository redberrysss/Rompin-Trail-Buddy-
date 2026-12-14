import 'package:cloud_firestore/cloud_firestore.dart';

enum SensoryStationStatus { pending, completed, skipped }

class SensoryStationConfig {
  const SensoryStationConfig({
    required this.id,
    required this.order,
    required this.name,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryQuestion,
    required this.primaryOptions,
    this.secondaryQuestion,
    this.secondaryOptions = const [],
    this.allowPhoto = false,
    this.allowAudio = false,
    this.reactions = const [],
  });
  final String id, name, icon, title, subtitle, primaryQuestion;
  final int order;
  final List<String> primaryOptions, secondaryOptions, reactions;
  final String? secondaryQuestion;
  final bool allowPhoto, allowAudio;

  static const all = [
    SensoryStationConfig(
      id: 'seeing',
      order: 1,
      name: 'Melihat',
      icon: '👁️',
      title: 'Apa Yang Saya Lihat?',
      subtitle: 'Apa warna daun yang kamu nampak?',
      primaryQuestion: 'Pilih warna yang kamu nampak:',
      primaryOptions: ['Hijau', 'Kuning', 'Coklat', 'Merah', 'Lain-lain'],
      secondaryQuestion: 'Pilih bentuk yang kamu nampak:',
      secondaryOptions: ['Bulat', 'Panjang', 'Lebar', 'Tajam', 'Lain-lain'],
      allowPhoto: true,
    ),
    SensoryStationConfig(
      id: 'hearing',
      order: 2,
      name: 'Mendengar',
      icon: '👂',
      title: 'Apa Yang Saya Dengar?',
      subtitle: 'Apa bunyi yang kamu dengar?',
      primaryQuestion: 'Pilih bunyi yang kamu dengar:',
      primaryOptions: ['Burung', 'Angin', 'Serangga', 'Air', 'Bunyi lain'],
      allowAudio: true,
    ),
    SensoryStationConfig(
      id: 'touching',
      order: 3,
      name: 'Menyentuh',
      icon: '✋',
      title: 'Apa Yang Saya Sentuh?',
      subtitle: 'Bagaimana tekstur benda yang kamu sentuh?',
      primaryQuestion: 'Pilih benda yang kamu sentuh:',
      primaryOptions: ['Daun', 'Kulit kayu', 'Batu'],
      secondaryQuestion: 'Pilih tekstur yang kamu rasa:',
      secondaryOptions: [
        'Licin',
        'Kasar',
        'Lembut',
        'Keras',
        'Basah',
        'Kering',
      ],
      allowPhoto: true,
    ),
    SensoryStationConfig(
      id: 'smelling',
      order: 4,
      name: 'Menghidu',
      icon: '👃',
      title: 'Apa Yang Saya Hidu?',
      subtitle: 'Apa bau yang kamu hidu?',
      primaryQuestion: 'Pilih bau yang kamu hidu:',
      primaryOptions: ['Bunga', 'Daun beraroma', 'Bau tanah', 'Bau lain'],
      reactions: ['Suka', 'Tidak pasti', 'Tidak suka', 'Tidak mahu mencuba'],
    ),
  ];
}

class SensoryStationResponse {
  const SensoryStationResponse({
    required this.stationId,
    required this.order,
    required this.stationName,
    this.status = SensoryStationStatus.pending,
    this.selectedOptions = const [],
    this.selectedSecondaryOptions = const [],
    this.reaction,
    this.feeling,
    this.textResponse,
    this.imageUrl,
    this.storagePath,
    this.audioUrl,
    this.audioStoragePath,
    this.audioDurationSeconds,
    this.completionMethod,
    this.completedAt,
  });
  final String stationId, stationName;
  final int order;
  final SensoryStationStatus status;
  final List<String> selectedOptions, selectedSecondaryOptions;
  final String? reaction,
      feeling,
      textResponse,
      imageUrl,
      storagePath,
      audioUrl,
      audioStoragePath,
      completionMethod;
  final int? audioDurationSeconds;
  final DateTime? completedAt;

  factory SensoryStationResponse.empty(SensoryStationConfig c) =>
      SensoryStationResponse(
        stationId: c.id,
        order: c.order,
        stationName: c.name,
      );
  factory SensoryStationResponse.fromMap(
    SensoryStationConfig c,
    Map<String, dynamic> m,
  ) => SensoryStationResponse(
    stationId: c.id,
    order: c.order,
    stationName: c.name,
    status:
        SensoryStationStatus.values
            .where((e) => e.name == m['status'])
            .firstOrNull ??
        SensoryStationStatus.pending,
    selectedOptions: _strings(m['selectedOptions']),
    selectedSecondaryOptions: _strings(m['selectedSecondaryOptions']),
    reaction: m['reaction']?.toString(),
    feeling: (m['feeling'] ?? m['emotion'])?.toString(),
    textResponse: m['textResponse']?.toString(),
    imageUrl: (m['imageUrl'] ?? m['imageDownloadURL'])?.toString(),
    storagePath: (m['storagePath'] ?? m['imageStoragePath'])?.toString(),
    audioUrl: (m['audioUrl'] ?? m['audioDownloadURL'])?.toString(),
    audioStoragePath: m['audioStoragePath']?.toString(),
    audioDurationSeconds: (m['audioDurationSeconds'] as num?)?.toInt(),
    completionMethod: m['completionMethod']?.toString(),
    completedAt: _date(m['completedAt']),
  );
  static List<String> _strings(dynamic v) =>
      v is Iterable ? v.map((e) => e.toString()).toList() : const [];
  static DateTime? _date(dynamic v) => v is Timestamp
      ? v.toDate()
      : v is DateTime
      ? v
      : v is String
      ? DateTime.tryParse(v)
      : null;
  SensoryStationResponse copyWith({
    SensoryStationStatus? status,
    bool clearImage = false,
    bool clearAudio = false,
    List<String>? selectedOptions,
    List<String>? selectedSecondaryOptions,
    String? reaction,
    String? feeling,
    String? textResponse,
    String? imageUrl,
    String? storagePath,
    String? audioUrl,
    String? audioStoragePath,
    int? audioDurationSeconds,
    String? completionMethod,
    DateTime? completedAt,
  }) => SensoryStationResponse(
    stationId: stationId,
    order: order,
    stationName: stationName,
    status: status ?? this.status,
    selectedOptions: selectedOptions ?? this.selectedOptions,
    selectedSecondaryOptions:
        selectedSecondaryOptions ?? this.selectedSecondaryOptions,
    reaction: reaction ?? this.reaction,
    feeling: feeling ?? this.feeling,
    textResponse: textResponse ?? this.textResponse,
    imageUrl: clearImage ? null : imageUrl ?? this.imageUrl,
    storagePath: clearImage ? null : storagePath ?? this.storagePath,
    audioUrl: clearAudio ? null : audioUrl ?? this.audioUrl,
    audioStoragePath: clearAudio
        ? null
        : audioStoragePath ?? this.audioStoragePath,
    audioDurationSeconds: clearAudio
        ? null
        : audioDurationSeconds ?? this.audioDurationSeconds,
    completionMethod: completionMethod ?? this.completionMethod,
    completedAt: completedAt ?? this.completedAt,
  );
  Map<String, dynamic> toMap() => {
    'stationId': stationId,
    'stationName': stationName,
    'order': order,
    'status': status.name,
    'selectedOptions': selectedOptions,
    'selectedSecondaryOptions': selectedSecondaryOptions,
    'reaction': reaction,
    'feeling': feeling,
    'textResponse': textResponse,
    'imageUrl': imageUrl,
    'storagePath': storagePath,
    'audioUrl': audioUrl,
    'audioStoragePath': audioStoragePath,
    'audioDurationSeconds': audioDurationSeconds,
    'completionMethod': completionMethod,
    'updatedAt': FieldValue.serverTimestamp(),
    if (status == SensoryStationStatus.completed)
      'completedAt': FieldValue.serverTimestamp(),
  };
}

class SensoryActivityState {
  const SensoryActivityState({required this.stations, this.completedAt});
  final List<SensoryStationResponse> stations;
  final DateTime? completedAt;
  int get completedCount =>
      stations.where((e) => e.status == SensoryStationStatus.completed).length;
  int get skippedCount =>
      stations.where((e) => e.status == SensoryStationStatus.skipped).length;
  int get processedCount => completedCount + skippedCount;
  int get percentage => (processedCount / stations.length * 100).round();
  bool get isProcessed => processedCount == stations.length;
  int get firstPendingIndex =>
      stations.indexWhere((e) => e.status == SensoryStationStatus.pending);
}
