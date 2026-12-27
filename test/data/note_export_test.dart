import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/features/notes/note_export.dart';

void main() {
  const delta =
      '[{"insert":"خطة الأسبوع"},{"insert":"\\n","attributes":{"header":1}},'
      '{"insert":"أول حاجة: "},{"insert":"الميزانية","attributes":{"bold":true}},'
      '{"insert":"\\n"},'
      '{"insert":"اتصل بالمورد"},{"insert":"\\n","attributes":{"list":"checked"}},'
      '{"insert":"ابعت الفاتورة"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
      '{"insert":"ملاحظة"},{"insert":"\\n","attributes":{"blockquote":true}}]';

  final note = Note(
    id: 'n1',
    title: 'خطة',
    body:
        'خطة الأسبوع\nأول حاجة: الميزانية\nاتصل بالمورد\nابعت الفاتورة\nملاحظة',
    bodyDelta: delta,
    createdAt: DateTime(2026, 12, 27),
    updatedAt: DateTime(2026, 12, 27),
  );

  test('markdown keeps the headings, the bold and the checklist', () {
    final md = NoteExport.toMarkdown(note);
    expect(md.startsWith('# خطة'), isTrue);
    expect(md.contains('## خطة الأسبوع'), isTrue);
    expect(md.contains('**الميزانية**'), isTrue);
    expect(md.contains('- [x] اتصل بالمورد'), isTrue);
    expect(md.contains('- [ ] ابعت الفاتورة'), isTrue);
    expect(md.contains('> ملاحظة'), isTrue);
  });

  test('plain text carries the words and nothing else', () {
    final text = NoteExport.toText(note);
    expect(text.contains('#'), isFalse);
    expect(text.contains('خطة الأسبوع'), isTrue);
  });

  test('a note written before the rich editor still exports', () {
    final plain = Note(
      id: 'n2',
      title: 'قديمة',
      body: 'نص قديم',
      createdAt: DateTime(2026, 12, 27),
      updatedAt: DateTime(2026, 12, 27),
    );
    expect(NoteExport.toMarkdown(plain).contains('نص قديم'), isTrue);
    expect(NoteExport.toText(plain), 'قديمة\n\nنص قديم');
  });
}
