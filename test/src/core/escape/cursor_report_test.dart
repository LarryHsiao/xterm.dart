import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/core.dart';

void main() {
  group('cursor position report (DSR 6)', () {
    String reportAfter(String input) {
      final output = StringBuffer();
      final terminal = Terminal(onOutput: output.write);
      terminal.write('$input\x1b[6n');
      return output.toString();
    }

    test('counts rows and columns from 1', () {
      final expected = '\x1b[5;10R';

      expect(reportAfter('\x1b[5;10H'), expected);
    });

    test('reports home as 1;1', () {
      final expected = '\x1b[1;1R';

      expect(reportAfter('\x1b[H'), expected);
    });

    test('is relative to the top margin in origin mode', () {
      final expected = '\x1b[2;4R';

      expect(reportAfter('\x1b[3;10r\x1b[?6h\x1b[2;4H'), expected);
    });

    test('reports row 1 when the cursor is above the top margin', () {
      final expected = '\x1b[1;1R';

      expect(reportAfter('\x1b[3;10r\x1b[?6h'), expected);
    });
  });
}
