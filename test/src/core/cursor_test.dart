import 'package:test/test.dart';
import 'package:xterm/xterm.dart';

void main() {
  group('CursorStyle hyperlink', () {
    test('openHyperlink sets linkId and the hyperlink attr bit', () {
      final style = CursorStyle();

      style.openHyperlink(7);

      const expectedLinkId = 7;
      expect(style.linkId, equals(expectedLinkId));
      expect(style.attrs & CellAttr.hyperlink, isNot(0));
    });

    test('closeHyperlink resets linkId and clears the hyperlink attr bit', () {
      final style = CursorStyle();
      style.openHyperlink(7);

      style.closeHyperlink();

      const expectedLinkId = 0;
      expect(style.linkId, equals(expectedLinkId));
      expect(style.attrs & CellAttr.hyperlink, equals(0));
    });

    test('closeHyperlink does not clear unrelated attr bits', () {
      final style = CursorStyle();
      style.setBold();
      style.openHyperlink(7);

      style.closeHyperlink();

      expect(style.attrs & CellAttr.bold, isNot(0));
    });
  });
}
