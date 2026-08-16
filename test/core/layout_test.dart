import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/core/layout.dart';

LayoutBreakpoint _bpFor(double width) {
  if (width < LayoutBreakpoints.kCompact) return LayoutBreakpoint.compact;
  if (width < LayoutBreakpoints.kExpanded) return LayoutBreakpoint.medium;
  if (width < LayoutBreakpoints.kLarge) return LayoutBreakpoint.expanded;
  return LayoutBreakpoint.large;
}

void main() {
  group('LayoutBreakpoint 判定', () {
    test('360 -> compact', () => expect(_bpFor(360), LayoutBreakpoint.compact));
    test('599 -> compact', () => expect(_bpFor(599), LayoutBreakpoint.compact));
    test('600 -> medium', () => expect(_bpFor(600), LayoutBreakpoint.medium));
    test('839 -> medium', () => expect(_bpFor(839), LayoutBreakpoint.medium));
    test('840 -> expanded', () => expect(_bpFor(840), LayoutBreakpoint.expanded));
    test('1199 -> expanded', () => expect(_bpFor(1199), LayoutBreakpoint.expanded));
    test('1200 -> large', () => expect(_bpFor(1200), LayoutBreakpoint.large));
    test('1920 -> large', () => expect(_bpFor(1920), LayoutBreakpoint.large));
  });

  test('断点常量正确', () {
    expect(LayoutBreakpoints.kCompact, 600);
    expect(LayoutBreakpoints.kExpanded, 840);
    expect(LayoutBreakpoints.kLarge, 1200);
    expect(LayoutBreakpoints.kContentMaxWidth, 1200);
  });
}