import 'dart:math';
import 'dart:collection';

import 'package:qr/qr.dart';
import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_module.dart';
import 'package:pretty_qr_code/src/base/pretty_qr_version.dart';
import 'package:pretty_qr_code/src/base/pretty_qr_neighbour_direction.dart';
import 'package:pretty_qr_code/src/base/components/pretty_qr_component.dart';
import 'package:pretty_qr_code/src/base/extensions/pretty_qr_module_extensions.dart';

/// {@template pretty_qr_code.base.PrettyQrMatrix}
/// The QR code matrix consisting of an array of nominally square modules.
/// {@endtemplate}
@sealed
@immutable
class PrettyQrMatrix extends Iterable<PrettyQrModule> {
  /// The size of the symbol represented in terms of its position in the
  /// sequence of permissible sizes from `21x21` modules (Version 1) to
  /// `177x177` (Version 40) modules.
  @nonVirtual
  final PrettyQrVersion version;

  /// The array of QR code modules.
  @visibleForTesting
  final List<PrettyQrModule> modules;

  /// Creates a QR matrix.
  @literal
  const PrettyQrMatrix({
    required this.version,
    required this.modules,
  });

  /// {@macro pretty_qr_code.base.PrettyQrMaskedMatrix}
  @internal
  @experimental
  factory PrettyQrMatrix.masked(
    PrettyQrMatrix parent, {
    Set<Point> excludePoints,
    Set<PrettyQrComponentType> excludeComponents,
  }) = _PrettyQrMaskedMatrix;

  /// Creates a qr matrix from [QrImage].
  factory PrettyQrMatrix.fromQrImage(
    final QrImage qrImage,
  ) {
    final version = PrettyQrVersion.of(
      qrImage.typeNumber,
    );

    final modules = List.generate(
      version.dimension * version.dimension,
      (index) {
        final point = Point(
          index % version.dimension,
          index ~/ version.dimension,
        );

        return PrettyQrModule(
          point.x,
          point.y,
          type: point.resolveType(version),
          isDark: qrImage.isDark(point.y, point.x),
        );
      },
      growable: false,
    );

    return PrettyQrMatrix(
      version: version,
      modules: modules,
    );
  }

  @override
  @pragma('vm:prefer-inline')
  int get length {
    return modules.length;
  }

  /// Returns the size (side length) of the matrix.
  @nonVirtual
  @pragma('vm:prefer-inline')
  int get dimension {
    return version.dimension;
  }

  @override
  @pragma('vm:prefer-inline')
  Iterator<PrettyQrModule> get iterator {
    return modules.iterator;
  }

  /// Returns the list of the existing `Alignment Patterns`.
  ///
  /// {@macro pretty_qr_code.base.PrettyQrModuleType.alignmentPattern}
  Set<PrettyQrAlignmentPattern> get alignmentPatterns {
    return UnmodifiableSetView({
      ...PrettyQrAlignmentPattern.valuesOf(version).where(containsRectCorners),
    });
  }

  /// Returns the list of the existing `Position Detection Patterns`.
  ///
  /// {@macro pretty_qr_code.base.PrettyQrModuleType.finderPattern}
  Set<PrettyQrPositionDetectionPattern> get positionDetectionPatterns {
    final finderPattern = PrettyQrFinderPattern.of(version);
    return UnmodifiableSetView({
      ...finderPattern.positionDetectionPatterns.where(containsRectCorners),
    });
  }

  /// Returns `true` if a module at position [x], [y] has `isDark` value equals
  /// to `true`.
  bool hasModuleAt(int x, int y) {
    final module = moduleAtOrNull(x, y);
    return module != null && module.isDark;
  }

  @override
  @useResult
  @pragma('vm:prefer-inline')
  PrettyQrModule elementAt(int index) {
    return modules[index];
  }

  /// {@template pretty_qr_code.PrettyQrMatrix.moduleAt}
  /// Returns the value of the module at position [x], [y].
  /// {@endtemplate}
  @useResult
  @pragma('vm:prefer-inline')
  PrettyQrModule moduleAt(int x, int y) {
    return elementAt(y * dimension + x);
  }

  /// Returns the value of the module at position [x], [y] or `null` if the
  /// coordinate is outside the matrix.
  PrettyQrModule? moduleAtOrNull(int x, int y) {
    if (y < 0 || y >= version.dimension) return null;
    if (x < 0 || x >= version.dimension) return null;
    return elementAt(y * dimension + x);
  }

  /// {@macro pretty_qr_code.PrettyQrMatrix.moduleAt}
  @Deprecated(
    'Please use `moduleAt` instead. '
    'This feature was deprecated after v4.0.0.',
  )
  PrettyQrModule getModule(int x, int y) {
    return moduleAt(x, y);
  }

  /// Set `isDark` equals to `false` fot the module at position [x], [y].
  @nonVirtual
  @Deprecated('This feature was deprecated after v4.0.0.')
  void removeDarkAt(int x, int y) {
    final module = moduleAt(x, y);
    modules[y * version.dimension + x] = module.toBlank();
  }

  /// Tests whether [rect] corners is inside of QR code matrix.
  @nonVirtual
  bool containsRectCorners(Rectangle<int> rect) {
    if (!hasModuleAt(rect.topLeft.x, rect.topLeft.y)) return false;
    if (!hasModuleAt(rect.topRight.x, rect.topRight.y)) return false;
    if (!hasModuleAt(rect.bottomLeft.x, rect.bottomLeft.y)) return false;
    if (!hasModuleAt(rect.bottomRight.x, rect.bottomRight.y)) return false;
    return true;
  }

  /// Returns the directions to the nearest neighbours of the [point].
  @nonVirtual
  Set<PrettyQrNeighbourDirection> getNeighboursDirections(
    final Point<int> point,
  ) {
    return {
      for (final value in PrettyQrNeighbourDirection.values)
        if (hasModuleAt(point.x + value.x, point.y + value.y)) value,
    };
  }

  @override
  int get hashCode {
    return Object.hashAll([version, ...modules]);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other is! PrettyQrMatrix) return false;

    if (other.version != version) return false;
    if (other.modules.length != modules.length) return false;

    for (final (index, module) in modules.indexed) {
      if (other.modules.elementAtOrNull(index) != module) return false;
    }

    return true;
  }
}

/// {@template pretty_qr_code.base.PrettyQrMaskedMatrix}
/// A QR code matrix wrapper that excludes specified components.
/// {@endtemplate}
@sealed
@immutable
class _PrettyQrMaskedMatrix extends PrettyQrMatrix {
  /// The source matrix being wrapped.
  @nonVirtual
  final PrettyQrMatrix parent;

  /// Indicates which modules are excluded from the QR code matrix.
  @nonVirtual
  final Set<Point> excludePoints;

  /// Indicates which component modules are excluded from the QR code matrix.
  @nonVirtual
  final Set<PrettyQrComponentType> excludeComponents;

  /// {@macro pretty_qr_code.base.PrettyQrMaskedMatrix}
  _PrettyQrMaskedMatrix(
    this.parent, {
    this.excludePoints = const {},
    this.excludeComponents = const {},
  }) : super(version: parent.version, modules: parent.modules);

  @override
  Iterator<PrettyQrModule> get iterator {
    return modules.map((module) => moduleAt(module.x, module.y)).iterator;
  }

  @override
  PrettyQrModule elementAt(int index) {
    final module = parent.elementAt(index);
    if (!module.isDark) return module;

    late final exludedPoints = excludePoints.contains(module.position);
    late final exludedComponents = excludeComponents.contains(module.type);

    return exludedComponents || exludedPoints ? module.toBlank() : module;
  }

  @override
  int get hashCode {
    return Object.hashAll([
      parent,
      ...excludePoints,
      ...excludeComponents,
    ]);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other is! _PrettyQrMaskedMatrix) return false;

    for (final point in other.excludePoints) {
      if (!excludePoints.contains(point)) return false;
    }

    for (final components in other.excludeComponents) {
      if (!excludeComponents.contains(components)) return false;
    }

    return parent == other;
  }
}
