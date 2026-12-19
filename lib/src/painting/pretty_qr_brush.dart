// ignore_for_file: avoid-referencing-subclasses, internal API.

import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_brush_extensions.dart';

/// {@template pretty_qr_code.painting.PrettyQrBrush}
/// A brush to use when filling the QR Code.
/// {@endtemplate}
@immutable
abstract class PrettyQrBrush extends Color {
  /// Construct a QR Code brush.
  @literal
  const PrettyQrBrush(super.color);

  /// Construct a QR Code brush with floating-point color components.
  @literal
  const PrettyQrBrush._fromComponents({
    required super.alpha,
    required super.red,
    required super.green,
    required super.blue,
    super.colorSpace,
  }) : super.from();

  /// Creates a brush from [color].
  factory PrettyQrBrush.from(Color color) {
    if (color is PrettyQrBrush) {
      return color;
    }
    return PrettyQrSolidBrush.from(color);
  }

  /// The completely invisible brush.
  static const transparent = PrettyQrBrush.solid(0x00000000);

  /// {@macro pretty_qr_code.painting.PrettyQrSolidBrush}
  @literal
  const factory PrettyQrBrush.solid(
    final int value,
  ) = PrettyQrSolidBrush;

  /// {@macro pretty_qr_code.painting.PrettyQrGradientBrush}
  @literal
  const factory PrettyQrBrush.gradient({
    required final Gradient gradient,
  }) = PrettyQrGradientBrush;

  /// Returns a [Paint] for this brush to fill the given [rect].
  Paint toPaint(Rect rect, {TextDirection? textDirection});

  /// Linearly interpolates between two [PrettyQrBrush]s.
  ///
  /// {@macro dart.ui.shadow.lerp}
  static Color? lerp(
    final Color? a,
    final Color? b,
    final double t,
  ) {
    if (identical(a, b)) return a;

    if (t <= 0.0) return a;
    if (t >= 1.0) return b;

    if (b == null || a == null) {
      return t < 0.5 ? a : b;
    }

    if (b is PrettyQrGradientBrush) {
      return PrettyQrBrush.gradient(
        gradient: a is PrettyQrGradientBrush
            ? Gradient.lerp(a.gradient, b.gradient, t)!
            : a.lerpToGradient(b.gradient, t),
      );
    }

    if (a is! PrettyQrGradientBrush) {
      return PrettyQrSolidBrush.from(Color.lerp(a, b, t)!);
    }

    return PrettyQrBrush.gradient(gradient: a.gradient.lerpToColor(b, t));
  }
}

/// A single color QR Code brush.
@sealed
@immutable
class PrettyQrSolidBrush extends PrettyQrBrush {
  /// {@template pretty_qr_code.painting.PrettyQrSolidBrush}
  /// Creates a solid brush.
  /// {@endtemplate}
  @literal
  const PrettyQrSolidBrush(
    super.value,
  );

  /// {@macro pretty_qr_code.painting.PrettyQrSolidBrush}
  PrettyQrSolidBrush.from(Color color)
    : super._fromComponents(
        alpha: color.a,
        red: color.r,
        green: color.g,
        blue: color.b,
        colorSpace: color.colorSpace,
      );

  @override
  Paint toPaint(Rect rect, {TextDirection? textDirection}) {
    return Paint()
      ..color = this
      ..style = .fill
      ..isAntiAlias = true;
  }

  @override
  int get hashCode {
    return Object.hash(a, r, g, b, colorSpace);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrSolidBrush &&
        other.a == a &&
        other.r == r &&
        other.g == g &&
        other.b == b &&
        other.colorSpace == colorSpace;
  }
}

/// A gradient QR Code brush.
@sealed
@immutable
class PrettyQrGradientBrush extends PrettyQrBrush {
  /// A gradient to use when filling the QR Code shape.
  @nonVirtual
  final Gradient gradient;

  /// {@template pretty_qr_code.painting.PrettyQrGradientBrush}
  /// Creates a brush from [gradient].
  /// {@endtemplate}
  @literal
  const PrettyQrGradientBrush({
    required this.gradient,
  }) : super._fromComponents(alpha: 0, red: 0, green: 0, blue: 0);

  @useResult
  Color get _firstColor {
    final iterator = gradient.colors.iterator;
    return iterator.moveNext() ? iterator.current : PrettyQrBrush.transparent;
  }

  @override
  double get a => _firstColor.a;

  @override
  double get r => _firstColor.r;

  @override
  double get g => _firstColor.g;

  @override
  double get b => _firstColor.b;

  @override
  ColorSpace get colorSpace => _firstColor.colorSpace;

  @override
  Paint toPaint(Rect rect, {TextDirection? textDirection}) {
    return Paint()
      ..isAntiAlias = true
      ..style = .fill
      ..shader = gradient.createShader(rect, textDirection: textDirection);
  }

  @override
  int get hashCode {
    return gradient.hashCode;
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrGradientBrush && other.gradient == gradient;
  }
}
