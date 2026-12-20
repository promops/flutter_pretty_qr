import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_quiet_zone.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';

/// {@template pretty_qr_code.painting.PrettyQrDecoration}
/// An immutable description of how to paint a QR image.
/// {@endtemplate}
@sealed
@immutable
class PrettyQrDecoration with Diagnosticable {
  /// The color or brush to fill in the background of the QR code.
  @nonVirtual
  final Color? background;

  /// The QR modules shape.
  @nonVirtual
  final PrettyQrShape? shape;

  /// {@macro pretty_qr_code.painting.PrettyQrQuietZone}
  ///
  /// {@macro pretty_qr_code.painting.PrettyQrQuietZone.standard}
  @nonVirtual
  final PrettyQrQuietZone? quietZone;

  /// The image will be embed to the center of the QR code.
  @nonVirtual
  final PrettyQrDecorationImage? image;

  /// Creates a QR image decoration.
  @literal
  const PrettyQrDecoration({
    this.shape,
    this.image,
    this.quietZone,
    this.background,
  });

  @override
  String toStringShort() {
    return objectRuntimeType(this, 'PrettyQrDecoration');
  }

  /// Creates a copy of this [PrettyQrDecoration] but with the given fields
  /// replaced with the new values.
  @factory
  @useResult
  PrettyQrDecoration copyWith({
    final PrettyQrShape? shape,
    final PrettyQrDecorationImage? image,
    final PrettyQrQuietZone? quietZone,
    final Color? background,
  }) {
    return PrettyQrDecoration(
      shape: shape ?? this.shape,
      image: image ?? this.image,
      quietZone: quietZone ?? this.quietZone,
      background: background ?? this.background,
    );
  }

  /// Returns a [PrettyQrPainter] that will paint QR code with this decoration.
  @nonVirtual
  PrettyQrPainter createPainter(VoidCallback onChanged) {
    return PrettyQrPainter(decoration: this, onChanged: onChanged);
  }

  /// Linearly interpolates between two [PrettyQrDecoration]s.
  ///
  /// {@macro dart.ui.shadow.lerp}
  @factory
  static PrettyQrDecoration? lerp(
    final PrettyQrDecoration? a,
    final PrettyQrDecoration? b,
    final double t,
  ) {
    if (identical(a, b)) {
      return a;
    }

    if (a != null && b != null) {
      if (t == 0.0) return a;
      if (t == 1.0) return b;
    }

    return PrettyQrDecoration(
      shape: PrettyQrShape.lerp(a?.shape, b?.shape, t),
      image: PrettyQrDecorationImage.lerp(a?.image, b?.image, t),
      quietZone: PrettyQrQuietZone.lerp(a?.quietZone, b?.quietZone, t),
      background: PrettyQrBrush.lerp(a?.background, b?.background, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty('image', image, defaultValue: null))
      ..add(DiagnosticsProperty('quietZone', quietZone, defaultValue: null))
      ..add(DiagnosticsProperty('background', background, defaultValue: null));
  }

  @override
  int get hashCode {
    return Object.hash(image, background, shape, quietZone);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) {
      return true;
    }

    return other is PrettyQrDecoration &&
        other.shape == shape &&
        other.image == image &&
        other.quietZone == quietZone &&
        other.background == background;
  }
}
