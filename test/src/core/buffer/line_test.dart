import 'package:test/test.dart';
import 'package:xterm/xterm.dart';

void main() {
  group('BufferLine.getText()', () {
    test('should return the text', () {
      final terminal = Terminal();
      terminal.write('Hello World');
      expect(terminal.buffer.lines[0].getText(), 'Hello World');
    });

    test('getText() should support wide characters', () {
      final text = '😀😁😂🤣😃';
      final terminal = Terminal();
      terminal.write(text);
      expect(terminal.buffer.lines[0].getText(), equals(text));
    });

    test('can specify a range', () {
      final terminal = Terminal();
      terminal.write('Hello World');
      expect(terminal.buffer.lines[0].getText(0, 5), 'Hello');
    });

    test('can handle invalid ranges', () {
      final terminal = Terminal();
      terminal.write('Hello World');
      expect(terminal.buffer.lines[0].getText(0, 100), 'Hello World');
    });

    test('can handle negative ranges', () {
      final terminal = Terminal();
      terminal.write('Hello World');
      expect(terminal.buffer.lines[0].getText(-100, 100), 'Hello World');
    });

    test('can handle reversed ranges', () {
      final terminal = Terminal();
      terminal.write('Hello World');
      expect(terminal.buffer.lines[0].getText(5, 0), '');
    });
  });

  group('BufferLine.getTrimmedLength()', () {
    test('can get trimmed length', () {
      final line = BufferLine(10);

      final text = 'ABCDEF';

      for (var i = 0; i < text.length; i++) {
        line.setCodePoint(i, text.codeUnitAt(i));
      }

      expect(line.getTrimmedLength(), equals(text.length));
    });

    test('can get trimmed length with wide characters', () {
      final terminal = Terminal();
      final text = '😀😁😂🤣😃';

      terminal.write(text);

      expect(terminal.buffer.lines[0].getTrimmedLength(), equals(text.length));
    });

    test('can handle length larger than the line', () {
      final line = BufferLine(10);

      final text = 'ABCDEF';

      for (var i = 0; i < text.length; i++) {
        line.setCodePoint(i, text.codeUnitAt(i));
      }

      expect(line.getTrimmedLength(1000), equals(text.length));
    });

    test('can handle negative start', () {
      final line = BufferLine(10);

      final text = 'ABCDEF';

      for (var i = 0; i < text.length; i++) {
        line.setCodePoint(i, text.codeUnitAt(i));
      }

      expect(line.getTrimmedLength(-1000), equals(0));
    });
  });

  group('BufferLine.resize', () {
    test('can resize', () {
      final line = BufferLine(10);

      final text = 'ABCDEF';

      for (var i = 0; i < text.length; i++) {
        line.setCodePoint(i, text.codeUnitAt(i));
      }

      line.resize(20);

      expect(line.length, equals(20));
    });
  });

  group('BufferLine hyperlink', () {
    test('setLinkId/getLinkId round trip', () {
      final line = BufferLine(10);

      line.setLinkId(3, 42);

      const expectedLinkId = 42;
      expect(line.getLinkId(3), equals(expectedLinkId));
    });

    test('setCell copies the cursor style linkId onto the cell', () {
      final line = BufferLine(10);
      final style = CursorStyle();
      style.openHyperlink(9);

      line.setCell(0, 'A'.codeUnitAt(0), 1, style);

      const expectedLinkId = 9;
      expect(line.getLinkId(0), equals(expectedLinkId));
    });

    test('getCellData/setCellData round trip preserves linkId', () {
      final line = BufferLine(10);
      final cellData = CellData.empty();
      cellData.linkId = 5;

      line.setCellData(0, cellData);
      final result = CellData.empty();
      line.getCellData(0, result);

      const expectedLinkId = 5;
      expect(result.linkId, equals(expectedLinkId));
    });

    test('eraseCell resets linkId to the given style linkId', () {
      final line = BufferLine(10);
      line.setLinkId(0, 99);
      final style = CursorStyle();
      style.openHyperlink(9);

      line.eraseCell(0, style);

      const expectedLinkId = 9;
      expect(line.getLinkId(0), equals(expectedLinkId));
    });

    test('resetCell resets linkId to 0', () {
      final line = BufferLine(10);
      line.setLinkId(0, 9);

      line.resetCell(0);

      const expectedLinkId = 0;
      expect(line.getLinkId(0), equals(expectedLinkId));
    });

    test('linkId survives growing the line', () {
      final line = BufferLine(10);
      line.setLinkId(2, 9);

      line.resize(20);

      const expectedLinkId = 9;
      expect(line.getLinkId(2), equals(expectedLinkId));
    });

    test('linkId survives narrowing then widening the terminal (reflow)', () {
      final terminal = Terminal(maxLines: 100);
      terminal.cursor.openHyperlink(1);
      terminal.write('link text');
      terminal.cursor.closeHyperlink();

      terminal.resize(80, 24);
      terminal.resize(4, 24);
      terminal.resize(80, 24);

      final line = terminal.buffer.lines
          .toList()
          .firstWhere((l) => l.getText().contains('link'));
      const expectedLinkId = 1;
      expect(line.getLinkId(line.getText().indexOf('link')),
          equals(expectedLinkId));
    });

    test('linkId survives a scrollback push once maxLines is exceeded', () {
      final terminal = Terminal(maxLines: 30);

      // Write well past maxLines first, so the buffer is already trimming
      // its oldest lines by the time the hyperlink line is written.
      for (var i = 0; i < 40; i++) {
        terminal.write('\r\nfiller line $i');
      }

      terminal.cursor.openHyperlink(1);
      terminal.write('\r\nlink text');
      terminal.cursor.closeHyperlink();

      // A few more scrollback pushes after the link, none of which should
      // reach far enough back to evict the link's line.
      for (var i = 0; i < 5; i++) {
        terminal.write('\r\nfiller line after $i');
      }

      final line = terminal.buffer.lines
          .toList()
          .firstWhere((l) => l.getText().contains('link'));
      const expectedLinkId = 1;
      expect(line.getLinkId(line.getText().indexOf('link')),
          equals(expectedLinkId));
    });
  });

  group('Buffer.createAnchor', () {
    test('works', () {
      final terminal = Terminal();
      final line = terminal.buffer.lines[3];
      final anchor = line.createAnchor(5);

      terminal.insertLines(5);
      expect(anchor.x, 5);
      expect(anchor.y, 8);

      terminal.buffer.clear();
      expect(line.attached, false);
      expect(anchor.attached, false);
    });
  });
}
