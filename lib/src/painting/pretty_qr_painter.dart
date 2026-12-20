import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';

import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_squares_symbol.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_quiet_zone_extension.dart';

/// A stateful class that can paint a QR code.
///
/// To obtain a painter, call [PrettyQrDecoration.createPainter].
@internal
final class PrettyQrPainter {
  /// Callback that is invoked if an asynchronously-loading resource used by the
  /// decoration finishes loading. For example, an image. When this is invoked,
  /// the [paint] method should be called again.
  @nonVirtual
  final VoidCallback onChanged;

  /// What decoration to paint.
  @nonVirtual
  final PrettyQrDecoration decoration;

  /// The original QR code matrix.
  @protected
  PrettyQrMatrix? _sourceMatrix;

  /// The QR code clipped matrix cache.
  @protected
  PrettyQrMatrix? _clippedMatrix;

  /// The painter for a [PrettyQrDecorationImage].
  @protected
  DecorationImagePainter? _decorationImagePainter;

  /// Creates a QR code painter.
  PrettyQrPainter({
    required this.onChanged,
    required this.decoration,
  });

  /// The shape to paint, the default one if the [decoration] has no shape.
  @protected
  PrettyQrShape get _shape {
    return decoration.shape ?? const PrettyQrSquaresSymbol();
  }

  /// Draw the QR code image onto the given canvas.
  @nonVirtual
  void paint(
    final PrettyQrPaintingContext context,
    final ImageConfiguration configuration,
  ) {
    final background = decoration.background;
    if (background != null) {
      final backgroundBrush = PrettyQrBrush.from(background);
      context.canvas.drawRect(
        context.estimatedBounds,
        backgroundBrush.toPaint(
          context.estimatedBounds,
          textDirection: context.textDirection,
        ),
      );
    }

    final quietZone = decoration.quietZone.resolveWidth(context);
    final quietZoneScale = quietZone > 0 ? 1 - quietZone * 2 / context.boundsDimension : 1.0;
    if (quietZone > 0) {
      context.canvas.translate(quietZone, quietZone);
      context.canvas.scale(quietZoneScale);
    }

    final image = decoration.image;
    if (image == null) {
      _shape.paint(context);
      return;
    }

    if (image.position == .foreground) {
      _shape.paint(context);
    }

    final imageScale = image.scale.clamp(0.0, 1.0);
    final shapeBounds = _shape.getBounds(context);
    final imagePadding = (image.padding * imageScale).resolve(
      configuration.textDirection,
    );

    final imageScaledRect = Rect.fromCenter(
      center: shapeBounds.center,
      width: shapeBounds.size.width * imageScale,
      height: shapeBounds.size.height * imageScale,
    );
    final imageDeflatedRect = imagePadding.deflateRect(imageScaledRect);

    final imageClipPath = image.clipper.getClip(imageScaledRect.size);
    final imageClipTransform = Matrix4.identity()
      ..translateByDouble(
        imageDeflatedRect.topLeft.dx,
        imageDeflatedRect.topLeft.dy,
        0.0,
        1.0,
      )
      ..scaleByDouble(
        imageDeflatedRect.width / imageScaledRect.width,
        imageDeflatedRect.height / imageScaledRect.height,
        1.0,
        1.0,
      );

    _decorationImagePainter ??= image.createPainter(onChanged);
    _decorationImagePainter?.paint(
      context.canvas,
      imageDeflatedRect,
      imageClipPath.transform(imageClipTransform.storage),
      configuration.copyWith(size: imageDeflatedRect.size * quietZoneScale),
    );

    switch (image.position) {
      case .foreground:
        break; // the QR code is already drawn
      case .background:
        _shape.paint(context);
      case .embedded:
        try {
          if (!identical(_sourceMatrix, context.matrix)) {
            _sourceMatrix = context.matrix;
            _clippedMatrix = null;
          }

          _clippedMatrix ??= _prepareMatrix(
            context,
            clippedPath: imageClipPath.shift(imageScaledRect.topLeft),
          );
          _shape.paint(context.copyWith(matrix: _clippedMatrix));
        } on Object catch (error, stackTrace) {
          _shape.paint(context);
          assert(() {
            FlutterError.reportError(
              FlutterErrorDetails(
                silent: true,
                stack: stackTrace,
                exception: error,
                library: 'pretty qr code',
                context: ErrorDescription('while embedding image into qr code'),
              ),
            );
            return true;
          }());
        }
    }
  }

  @protected
  PrettyQrMatrix _prepareMatrix(
    final PrettyQrPaintingContext context, {
    required Path clippedPath,
  }) {
    final clipBounds = clippedPath.getBounds();
    final shapeBounds = _shape.getBounds(context);

    final matrixDimension = context.matrix.dimension;
    final moduleDimension = shapeBounds.longestSide / matrixDimension;
    final clipMatrixBounds = Rectangle(
      (matrixDimension - clipBounds.width / moduleDimension) ~/ 2,
      (matrixDimension - clipBounds.height / moduleDimension) ~/ 2,
      (clipBounds.width / moduleDimension).ceil(),
      (clipBounds.height / moduleDimension).ceil(),
    );

    final excludedPoints = <Point>{};
    for (final module in context.matrix) {
      if (!clipMatrixBounds.containsPoint(module)) {
        continue;
      }

      final intersectedModulePath = Path.combine(
        PathOperation.intersect,
        clippedPath,
        Path()..addRect(module.toRect(moduleDimension, shapeBounds.topLeft)),
      );
      if (intersectedModulePath.getBounds().isEmpty) continue;

      // ignore: avoid-ignoring-return-values, doesn't matter.
      excludedPoints.add(module.position);
    }

    return PrettyQrMatrix.masked(
      context.matrix,
      excludePoints: excludedPoints,
    );
  }

  /// Discard any resources being held by the object.
  @mustCallSuper
  void dispose() {
    _sourceMatrix = null;
    _clippedMatrix = null;

    _decorationImagePainter?.dispose();
    _decorationImagePainter = null;
  }
}
