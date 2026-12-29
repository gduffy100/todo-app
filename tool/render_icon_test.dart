// Draws the app icon. Regenerate with:
//   flutter test tool/render_icon_test.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

const size = 1024.0;
const teal = Color(0xFF00897B);
const white = Color(0xFFFFFFFF);

/// A rounded checkbox with a tick sweeping out of its top right corner,
/// drawn in a [box]-wide square centred in the canvas.
void paintMark(Canvas canvas, double box) {
  final o = (size - box) / 2;
  // The tick reaches past the box, so centre the mark as a whole.
  canvas.translate(-box * 0.04, box * 0.02);
  Offset p(double x, double y) => Offset(o + x * box, o + y * box);
  final stroke = Paint()
    ..color = white
    ..style = PaintingStyle.stroke
    ..strokeWidth = box * 0.085
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // The box, with a gap in its top right edge where the tick leaves it.
  final r = box * 0.16;
  canvas.drawPath(
    Path()
      ..moveTo(o + box * 0.62, o + box * 0.12)
      ..lineTo(o + box * 0.12 + r, o + box * 0.12)
      ..arcToPoint(
        p(0.12, 0.12 + r / box),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(o + box * 0.12, o + box * 0.88 - r)
      ..arcToPoint(
        p(0.12 + r / box, 0.88),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(o + box * 0.88 - r, o + box * 0.88)
      ..arcToPoint(
        p(0.88, 0.88 - r / box),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(o + box * 0.88, o + box * 0.56),
    stroke,
  );
  // The tick, heavier than the box.
  canvas.drawPath(
    Path()
      ..moveTo(p(0.30, 0.50).dx, p(0.30, 0.50).dy)
      ..lineTo(p(0.46, 0.66).dx, p(0.46, 0.66).dy)
      ..lineTo(p(0.95, 0.10).dx, p(0.95, 0.10).dy),
    stroke..strokeWidth = box * 0.11,
  );
}

Future<void> save(String path, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final image = await recorder.endRecording().toImage(1024, 1024);
  final png = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('render icon', () async {
    // Full icon (launchers and browsers apply their own mask): teal square.
    await save('assets/icon/icon.png', (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = teal);
      paintMark(c, size * 0.62);
    });
    // Android adaptive foreground, transparent. The generator insets it by
    // 16% a side, leaving the mark about 44% of the icon, as Android advises.
    await save('assets/icon/foreground.png', (c) => paintMark(c, size * 0.64));
  });
}
