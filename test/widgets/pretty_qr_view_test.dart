import 'package:qr/qr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_version.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_render_view.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_smooth_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_squares_symbol.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';

import 'package:pretty_qr_code/src/widgets/pretty_qr_view.dart';
import 'package:pretty_qr_code/src/widgets/pretty_qr_theme.dart';

extension on WidgetTester {
  /// Returns the QR code version that is currently being rendered.
  PrettyQrVersion get renderedQrVersion {
    final renderObject = this.renderObject<PrettyQrRenderView>(
      find.byType(PrettyQrView),
    );
    return renderObject.qrMatrix.version;
  }

  /// Returns the QR code shape that is currently being rendered.
  PrettyQrShape? get renderedQrShape {
    final renderObject = this.renderObject<PrettyQrRenderView>(
      find.byType(PrettyQrView),
    );
    return renderObject.decoration.shape;
  }
}

void main() {
  group('PrettyQrView', () {
    testWidgets(
      'uses the theme shape when the decoration shape is not specified',
      (tester) async {
        // arrange
        const themeShape = PrettyQrSquaresSymbol(color: Colors.green);

        // act
        await tester.pumpWidget(
          Theme(
            data: ThemeData(
              extensions: const [
                PrettyQrTheme(decoration: PrettyQrDecoration(shape: themeShape)),
              ],
            ),
            child: Center(
              child: PrettyQrView.data(
                data: 'lorem',
                decoration: const PrettyQrDecoration(background: Colors.white),
              ),
            ),
          ),
        );

        // assert
        expect(tester.renderedQrShape, equals(themeShape));
      },
    );

    testWidgets(
      'uses the decoration shape when it is specified',
      (tester) async {
        // arrange
        const decorationShape = PrettyQrSmoothSymbol(color: Colors.red);

        // act
        await tester.pumpWidget(
          Theme(
            data: ThemeData(
              extensions: const [
                PrettyQrTheme(
                  decoration: PrettyQrDecoration(shape: PrettyQrSquaresSymbol()),
                ),
              ],
            ),
            child: Center(
              child: PrettyQrView.data(
                data: 'lorem',
                decoration: const PrettyQrDecoration(shape: decorationShape),
              ),
            ),
          ),
        );

        // assert
        expect(tester.renderedQrShape, equals(decorationShape));
      },
    );

    testWidgets(
      'uses the default shape when there is no theme',
      (tester) async {
        // act
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(
              data: 'lorem',
              decoration: const PrettyQrDecoration(background: Colors.white),
            ),
          ),
        );

        // assert
        expect(tester.renderedQrShape, equals(const PrettyQrSmoothSymbol()));
      },
    );
  });

  group('PrettyQrView.data', () {
    testWidgets(
      'uses the smallest type number that fits the data by default',
      (tester) async {
        // act
        await tester.pumpWidget(
          Center(child: PrettyQrView.data(data: 'lorem')),
        );

        // assert
        expect(tester.renderedQrVersion, equals(PrettyQrVersion.version01));
      },
    );

    testWidgets(
      'uses the minimum type number when the data fits a smaller one',
      (tester) async {
        // act
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(data: 'lorem', minTypeNumber: 8),
          ),
        );

        // assert
        expect(tester.renderedQrVersion, equals(PrettyQrVersion.version08));
      },
    );

    testWidgets(
      'uses a larger type number when the data does not fit the minimum one',
      (tester) async {
        // act
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(data: 'lorem ipsum ' * 10, minTypeNumber: 2),
          ),
        );

        // assert
        expect(tester.renderedQrVersion > PrettyQrVersion.version02, isTrue);
      },
    );

    testWidgets(
      'updates the QR code when the minimum type number changes',
      (tester) async {
        // arrange
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(data: 'lorem', minTypeNumber: 3),
          ),
        );

        // act
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(data: 'lorem', minTypeNumber: 5),
          ),
        );

        // assert
        expect(tester.renderedQrVersion, equals(PrettyQrVersion.version05));
      },
    );

    testWidgets(
      'calls the error builder when the data is too long',
      (tester) async {
        // arrange
        const errorKey = Key('pretty_qr_error');
        Object? capturedError;

        // act
        await tester.pumpWidget(
          Center(
            child: PrettyQrView.data(
              data: 'lorem ipsum ' * 500,
              errorBuilder: (context, error, stackTrace) {
                capturedError = error;
                return const SizedBox(key: errorKey);
              },
            ),
          ),
        );

        // assert
        expect(find.byKey(errorKey), findsOneWidget);
        expect(find.byType(PrettyQrView), findsNothing);
        expect(capturedError, isA<InputTooLongException>());
      },
    );
  });
}
