import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fieldlog/screens.dart';
import 'package:fieldlog/visits.dart';
import 'package:hive_ce/hive_ce.dart';

import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

class Picker extends ImagePickerPlatform {
  Picker(this.bytes);
  final Uint8List bytes;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile.fromData(bytes, mimeType: 'image/png');
}

void main() {
  testWidgets('offline form, save, reconnect', (t) async {
    final original = ImagePickerPlatform.instance;
    final bytes = (await t.runAsync(
      () => File('assets/shop.png').readAsBytes(),
    ))!;
    final directory = (await t.runAsync(
      () => Directory.systemTemp.createTemp(),
    ))!;
    addTearDown(() async {
      ImagePickerPlatform.instance = original;
      await Hive.close();
      await directory.delete(recursive: true);
    });
    ImagePickerPlatform.instance = Picker(bytes);
    final box = (await t.runAsync(() async {
      Hive.init(directory.path);
      return Hive.openBox<Map>('visits');
    }))!;
    bool online = false;
    final log = VisitLog(box, (_, _) async {
      if (!online) throw Exception();
    });
    addTearDown(log.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: fieldTheme,
        home: TodayScreen(log: log, online: false),
      ),
    );
    await t.tap(find.text('Log a visit'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Corner shop');
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Order placed').last);
    await t.pumpAndSettle();
    for (final tip in ['Take photo', 'Choose photo']) {
      final button = find.byTooltip(tip);
      await t.drag(find.byType(ListView), const Offset(0, -300));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(button);
      });
      await t.pumpAndSettle();
      expect(find.byTooltip('Remove photo'), findsOneWidget);
      if (tip == 'Take photo') {
        await t.tap(find.byTooltip('Remove photo'));
        await t.pumpAndSettle();
      }
    }
    await t.drag(find.byType(ListView), const Offset(0, -450));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final saved = Completer<void>();
      log.addListener(() {
        if (!saved.isCompleted) saved.complete();
      });
      await t.tap(find.text('Save visit'));
      await saved.future.timeout(const Duration(seconds: 5));
    });
    await t.pumpAndSettle();
    expect(find.text('Corner shop'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    online = true;
    await t.runAsync(log.sync);
    await t.pumpAndSettle();
    expect(find.text('Synced'), findsOneWidget);
    expect(box.length, 1);
    expect(log.forDay(DateTime.now()).single.photo, bytes);
    expect(find.byType(Image), findsOneWidget);
  });
}
