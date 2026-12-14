import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/models/nature_art_models.dart';

void main() {
  test('canvas element metadata round trips', () {
    const item = ArtCanvasElement(
      id: 'one',
      type: CanvasElementType.sticker,
      stickerValue: '⭐',
      position: Offset(42, 73),
      scale: 1.4,
      rotation: .2,
      zIndex: 3,
    );
    final restored = ArtCanvasElement.fromMap(item.toMap());
    expect(restored.id, item.id);
    expect(restored.type, CanvasElementType.sticker);
    expect(restored.position, item.position);
    expect(restored.scale, item.scale);
    expect(restored.rotation, item.rotation);
  });
}
