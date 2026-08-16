import 'package:flutter/widgets.dart';

/// 响应式断点枚举。
enum LayoutBreakpoint { compact, medium, expanded, large }

/// 断点常量（设计稿：spec §2.1）。
class LayoutBreakpoints {
  LayoutBreakpoints._();
  static const double kCompact = 600;
  static const double kExpanded = 840;
  static const double kLarge = 1200;

  /// 内容居中时的最大宽度。
  static const double kContentMaxWidth = 1200;
}

/// 把 `MediaQuery.sizeOf(context).width` 映射到断点。
LayoutBreakpoint breakpointFor(double width) {
  if (width < LayoutBreakpoints.kCompact) return LayoutBreakpoint.compact;
  if (width < LayoutBreakpoints.kExpanded) return LayoutBreakpoint.medium;
  if (width < LayoutBreakpoints.kLarge) return LayoutBreakpoint.expanded;
  return LayoutBreakpoint.large;
}

extension LayoutContext on BuildContext {
  /// 当前上下文的响应式断点。
  LayoutBreakpoint get layoutBreakpoint =>
      breakpointFor(MediaQuery.sizeOf(this).width);

  bool get isCompact => layoutBreakpoint == LayoutBreakpoint.compact;
  bool get isMedium => layoutBreakpoint == LayoutBreakpoint.medium;
  bool get isWide =>
      layoutBreakpoint == LayoutBreakpoint.expanded ||
      layoutBreakpoint == LayoutBreakpoint.large;
  bool get isExpanded => layoutBreakpoint == LayoutBreakpoint.expanded;
  bool get isLarge => layoutBreakpoint == LayoutBreakpoint.large;

  /// 宽屏下用于内容居中的最大宽度。
  double get contentMaxWidth => LayoutBreakpoints.kContentMaxWidth;
}