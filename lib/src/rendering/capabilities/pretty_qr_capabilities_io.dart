// ignore_for_file: prefer-static-class

import 'dart:io';

import 'package:meta/meta.dart';

/// Whether the `Impeller` rendering engine may run without the index buffer
/// fallback.
///
/// For more information, see impleller
/// [issue #126212](https://github.com/flutter/flutter/issues/126212) topic.
@internal
final isImpellerWithoutNoIndexBufferFallback = Platform.isIOS;
