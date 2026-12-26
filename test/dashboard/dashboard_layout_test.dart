import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/dashboard/dashboard_layout_store.dart';
import 'package:joesph/domain/models/dashboard_layout.dart';

void main() {
  test('a fresh install hides the cards that have nothing in them yet', () {
    const layout = DashboardLayout.defaults;
    expect(layout.isVisible(DashboardWidget.balance), isTrue);
    expect(layout.isVisible(DashboardWidget.debts), isFalse);
    expect(layout.visible.first, DashboardWidget.balance);
    expect(layout.visible.contains(DashboardWidget.debts), isFalse);
  });

  test('turning a card off and on again keeps the order', () {
    var layout = DashboardLayout.defaults.toggle(DashboardWidget.notes);
    expect(layout.isVisible(DashboardWidget.notes), isFalse);
    layout = layout.toggle(DashboardWidget.notes);
    expect(layout.isVisible(DashboardWidget.notes), isTrue);
    expect(layout.order, DashboardLayout.defaults.order);
  });

  test('moving a card keeps every card and shifts it down', () {
    // move() takes the index a reorderable list reports, which is where the
    // card would land before it is taken out of the list, so a downward move
    // lands one place short of `to`. The whole table of cases lives in
    // dashboard_layout_move_test.dart.
    final layout = DashboardLayout.defaults.move(0, 2);
    expect(layout.order[1], DashboardWidget.balance);
    expect(layout.order.length, DashboardLayout.defaults.order.length);
  });

  test('a saved layout comes back as it went in', () {
    final saved = DashboardLayout.defaults
        .toggle(DashboardWidget.files)
        .move(1, 4);
    final restored = DashboardLayout.fromJson(saved.toJson());
    expect(restored.order, saved.order);
    expect(restored.hidden, saved.hidden);
  });

  test('a card the app no longer knows is dropped, a new one is added', () {
    final restored = DashboardLayout.fromJson({
      'order': ['balance', 'oldCardThatIsGone'],
      'hidden': ['alsoGone'],
    });
    expect(restored.order.first, DashboardWidget.balance);
    expect(restored.order.length, DashboardWidget.values.length);
    expect(restored.hidden, isEmpty);
  });

  test('the file on disk is what the next launch reads', () async {
    final folder = await Directory.systemTemp.createTemp('joesph-dashboard');
    final store = DashboardLayoutStore(File('${folder.path}/dashboard.json'));
    expect((await store.read()).order, DashboardLayout.defaults.order);

    final custom = DashboardLayout.defaults.toggle(DashboardWidget.adhkar);
    await store.write(custom);
    final read = await store.read();
    expect(read.isVisible(DashboardWidget.adhkar), isFalse);

    // A corrupt file falls back to the default arrangement instead of throwing.
    await File('${folder.path}/dashboard.json').writeAsString('{oops');
    expect((await store.read()).order, DashboardLayout.defaults.order);
    await folder.delete(recursive: true);
  });
}
