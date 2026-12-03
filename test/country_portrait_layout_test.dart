import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Country_Info_Page.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Country_model.dart';
import 'package:gen_tentra_mobile_application/CountryPage/civic_portrait.dart';

void main() {
  testWidgets(
    'country portraits are centered and contained in the original responsive frames',
    (tester) async {
      const photos = {
        'Prime Minister': Size(80, 150),
        'President': Size(180, 100),
        'Cabinet Minister': Size(160, 90),
        'Other Cabinet Minister': Size(600, 90),
      };
      String url(String role) =>
          'https://example.org/${role.split(' ').first}.png';
      for (final entry in photos.entries) {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawColor(Colors.blue, ui.BlendMode.src);
        final image = recorder.endRecording().toImageSync(
          entry.value.width.toInt(),
          entry.value.height.toInt(),
        );
        PaintingBinding.instance.imageCache.putIfAbsent(
          CachedNetworkImageProvider(url(entry.key)),
          () => OneFrameImageStreamCompleter(
            SynchronousFuture(ImageInfo(image: image)),
          ),
        );
      }
      final country = CountryModel.fromJson({
        'name': 'Test country',
        'govPosts': [
          for (final role in photos.keys)
            {
              'title': role,
              'posts': [
                {'holderName': role, 'holderImageUrl': url(role)},
              ],
            },
        ],
      });
      addTearDown(() => tester.view.reset());
      tester.view.devicePixelRatio = 1;
      for (final width in [360.0, 768.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CountryInfoPage(country: country),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final photo in photos.entries) {
          final portrait = find.byWidgetPredicate(
            (widget) =>
                widget is CivicPortrait && widget.path == url(photo.key),
          );
          final frame = tester.getSize(
            find.ancestor(of: portrait, matching: find.byType(ClipRRect)).first,
          );
          final renderedPhoto = find.descendant(
            of: portrait,
            matching: find.byType(RawImage),
          );
          expect(renderedPhoto, findsOneWidget);
          final image = tester.widget<RawImage>(renderedPhoto);
          expect(tester.getSize(renderedPhoto), frame);
          expect(image.fit, BoxFit.contain);
          expect(image.alignment, Alignment.center);
          expect(image.image!.width, photo.value.width);
          expect(image.image!.height, photo.value.height);
          if (!photo.key.contains('Cabinet')) {
            expect(frame.width, closeTo(width * 280 / 375, 0.001));
            expect(frame.height, closeTo(width * 339 / 375, 0.001));
          } else {
            final tile = tester.getSize(
              find.ancestor(of: portrait, matching: find.byType(Column)).first,
            );
            final originalTileWidth = (width * 0.9 - 2 * width * 0.026) / 3;
            expect(tile.width, closeTo(originalTileWidth, 0.001));
            expect(tile.height, closeTo(originalTileWidth / 0.68, 0.001));
            expect(frame.width, tile.width);
            expect(frame.height, lessThan(tile.height));
          }
          expect(tester.getSize(portrait), frame);
        }
      }
    },
  );
}
