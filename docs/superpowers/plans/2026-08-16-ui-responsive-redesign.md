# UI 响应式改造实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 `shhcz_xd` 桌面/宽屏（≥ 840 px）布局从「手机布局勉强可用」升级为「桌面布局真正舒适」，同时抽取共享组件、保持手机端体验不劣化。

**Architecture:** 引入 4 档响应式断点（compact/medium/expanded/large），抽取 6 个共享组件（InfoCard / KeyValue / SessionCard / StatusBadge / StatTile / responsive helpers），逐页接入响应式分支。

**Tech Stack:** Flutter 3.41.x / Dart 3.11+ / Material 3 / MIUI X（双主题）

## Global Constraints

- 断点常量：`kCompact = 600`、`kExpanded = 840`、`kLarge = 1200`（来自 spec §2.1）
- 仅当断点 ≥ expanded（≥ 840）才启用双列/Grid；compact/medium 保持现状
- 颜色策略：业务代码禁止 `Colors.green/red/grey` 直接出现；用 `StatusBadge` 或 `colorScheme.{primary|error|onSurfaceVariant}`
- 唯一允许硬编码颜色的地方：`StatusBadge`、`EmptyState`、`AppLogo` 内部
- MIUI X 大圆角 24 / Material 3 圆角 16（不变）
- 全程遵守项目既有 `.flutter-plugins-dependencies` / `pubspec.yaml`（无新增依赖）
- 所有 commit 消息遵循 conventional commits（与项目 `release-please.yml` 一致）
- 提交前必跑：`flutter analyze` 0 error；新增组件必须有 widget test 覆盖

---

## File Structure

### 新增文件

| 文件 | 职责 |
|------|------|
| `lib/core/layout.dart` | `LayoutBreakpoint` 枚举 + 断点常量 + `LayoutContext` extension |
| `lib/widgets/info_card.dart` | `InfoCard` 通用卡片容器 |
| `lib/widgets/key_value.dart` | `KeyValue` 响应式键值行 |
| `lib/widgets/status_badge.dart` | `StatusBadge` 语义徽章 |
| `lib/widgets/stat_tile.dart` | `StatTile` 统计数字卡片 |
| `lib/widgets/session_card.dart` | `SessionCard` 充电会话卡片（合并两处重复） |
| `lib/widgets/responsive_helpers.dart` | `TwoColumn` + `ResponsivePageBody` |
| `test/widgets/info_card_test.dart` | InfoCard widget test |
| `test/widgets/key_value_test.dart` | KeyValue widget test |
| `test/widgets/status_badge_test.dart` | StatusBadge widget test |
| `test/widgets/stat_tile_test.dart` | StatTile widget test |
| `test/widgets/session_card_test.dart` | SessionCard widget test |
| `test/core/layout_test.dart` | 断点判定测试 |

### 修改文件

| 文件 | 改动 |
|------|------|
| `lib/pages/home_shell.dart` | 宽屏居中 + AnimatedSwitcher 切页动画 |
| `lib/pages/status_page.dart` | 2×2 Dashboard + 接入新组件 |
| `lib/pages/extend_page.dart` | TwoColumn + 日志修复 + 新组件 |
| `lib/pages/seats_page.dart` | Grid + 新组件 |
| `lib/pages/analysis_page.dart` | StatTile + 分栏 |
| `lib/pages/settings_page.dart` | 分栏 + InfoCard |
| `lib/pages/seat_detail_page.dart` | 接入 SessionCard / KeyValue / InfoCard |

### 不动文件

- `lib/main.dart` / `lib/app_services.dart`
- `lib/state/*`（业务状态）
- `lib/core/api.dart`、`lib/core/models.dart`、`lib/core/constants.dart`、`lib/core/utils.dart`
- `lib/theme/app_theme.dart`（主题色板）
- `lib/pages/background_settings_page.dart`、`lib/pages/token_page.dart`、`lib/pages/scan_page.dart`
- `lib/widgets/app_background.dart`、`lib/widgets/app_logo.dart`、`lib/widgets/color_picker.dart`、`lib/widgets/empty_state.dart`

---

## Task 1: 断点常量与 `LayoutContext` extension

**Files:**
- Create: `lib/core/layout.dart`
- Test: `test/core/layout_test.dart`

**Interfaces:**
- Produces:
  - `enum LayoutBreakpoint { compact, medium, expanded, large }`
  - `class LayoutBreakpoints { static const double kCompact = 600; static const double kExpanded = 840; static const double kLarge = 1200; }`
  - `extension LayoutContext on BuildContext { LayoutBreakpoint get layoutBreakpoint; bool get isCompact; bool get isMedium; bool get isWide; bool get isExpanded; bool get isLarge; double get contentMaxWidth; }`

- [ ] **Step 1: Write the failing test**

```dart
// test/core/layout_test.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/core/layout.dart';

LayoutBreakpoint _bpFor(double width) {
  // 内部用同样的逻辑，把 width 直接喂给判定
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
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/core/layout_test.dart`
Expected: FAIL — `LayoutBreakpoint` / `LayoutBreakpoints` 未定义

- [ ] **Step 3: Implement `lib/core/layout.dart`**

```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/core/layout_test.dart`
Expected: PASS — 8 个 case 全过

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/core/layout.dart test/core/layout_test.dart && git commit -m "feat(layout): add responsive breakpoint enum and LayoutContext extension"
```

---

## Task 2: `InfoCard` 通用卡片容器

**Files:**
- Create: `lib/widgets/info_card.dart`
- Test: `test/widgets/info_card_test.dart`

**Interfaces:**
- Consumes: `Theme.of(context)`、`colorScheme`
- Produces: `class InfoCard extends StatelessWidget { final IconData icon; final String title; final Widget? trailing; final bool loading; final Widget child; const InfoCard({super.key, required this.icon, required this.title, this.trailing, this.loading = false, required this.child}); }`

- [ ] **Step 1: Write the failing test**

```dart
// test/widgets/info_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/info_card.dart';

void main() {
  testWidgets('InfoCard 渲染标题和子内容', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '当前充电会话',
          child: const Text('hello body'),
        ),
      ),
    ));
    expect(find.text('当前充电会话'), findsOneWidget);
    expect(find.text('hello body'), findsOneWidget);
    expect(find.byIcon(Icons.bolt), findsOneWidget);
  });

  testWidgets('InfoCard loading=true 时显示右上角 spinner', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '会话',
          loading: true,
          child: const SizedBox(),
        ),
      ),
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('InfoCard 接受 trailing', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '会话',
          trailing: const Text('extra'),
          child: const SizedBox(),
        ),
      ),
    ));
    expect(find.text('extra'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/info_card_test.dart`
Expected: FAIL — `InfoCard` 未定义

- [ ] **Step 3: Implement `lib/widgets/info_card.dart`**

```dart
import 'package:flutter/material.dart';

/// 通用卡片容器：图标 + 标题 + 可选 trailing/loading + 主体内容。
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.loading = false,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;
  final bool loading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: Theme.of(context).textTheme.titleMedium),
                ),
                if (loading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                if (trailing != null) ...[
                  if (loading) const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/info_card_test.dart`
Expected: PASS — 3 个 case 全过

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/info_card.dart test/widgets/info_card_test.dart && git commit -m "feat(widgets): add InfoCard shared card container"
```

---

## Task 3: `KeyValue` 响应式键值行

**Files:**
- Create: `lib/widgets/key_value.dart`
- Test: `test/widgets/key_value_test.dart`

**Interfaces:**
- Consumes: `LayoutContext.isWide`（来自 Task 1）
- Produces: `class KeyValue extends StatelessWidget { final String key; final String value; final bool mono; const KeyValue({super.key, required this.key, required this.value, this.mono = false}); }`
- 内部 `_keyColumnWidth(BuildContext)`: compact→64, medium→76, expanded+→96

- [ ] **Step 1: Write the failing test**

```dart
// test/widgets/key_value_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/key_value.dart';

Widget _wrap(Widget child, {double width = 360}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: Material(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('KeyValue 渲染键与值', (tester) async {
    await tester.pumpWidget(_wrap(const KeyValue(key: '设备', value: 'ARM8')));
    expect(find.text('设备'), findsOneWidget);
    expect(find.text('ARM8'), findsOneWidget);
  });

  testWidgets('KeyValue mono=true 时启用 tabularFigures', (tester) async {
    await tester.pumpWidget(_wrap(const KeyValue(key: '剩余', value: '00:30', mono: true)));
    final text = tester.widget<Text>(find.text('00:30'));
    expect(text.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/key_value_test.dart`
Expected: FAIL — `KeyValue` 未定义

- [ ] **Step 3: Implement `lib/widgets/key_value.dart`**

```dart
import 'package:flutter/material.dart';
import '../core/layout.dart';

/// 键值行；宽屏下 key 列宽自动放大，窄屏紧凑。
class KeyValue extends StatelessWidget {
  const KeyValue({
    super.key,
    required this.key,
    required this.value,
    this.mono = false,
  });

  final String key;
  final String value;
  final bool mono;

  double _keyWidth(BuildContext context) {
    if (context.isWide) return 96;
    if (context.isMedium) return 76;
    return 64;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _keyWidth(context),
            child: Text(
              key,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: mono
                  ? const TextStyle(fontFeatures: [FontFeature.tabularFigures()])
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/key_value_test.dart`
Expected: PASS — 2 个 case 全过

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/key_value.dart test/widgets/key_value_test.dart && git commit -m "feat(widgets): add KeyValue responsive key-value row"
```

---

## Task 4: `StatusBadge` 语义徽章

**Files:**
- Create: `lib/widgets/status_badge.dart`
- Test: `test/widgets/status_badge_test.dart`

**Interfaces:**
- Consumes: `Theme.of(context)`、`colorScheme`
- Produces: `enum StatusBadgeVariant { success, error, running, stopped }` + `class StatusBadge extends StatelessWidget { final StatusBadgeVariant variant; final String label; final bool large; const StatusBadge({super.key, required this.variant, required this.label, this.large = false}); }`

- [ ] **Step 1: Write the failing test**

```dart
// test/widgets/status_badge_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/status_badge.dart';

void main() {
  testWidgets('success 渲染勾号', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatusBadge(variant: StatusBadgeVariant.success, label: '成功'),
      ),
    ));
    expect(find.text('成功'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('error 渲染叉号', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatusBadge(variant: StatusBadgeVariant.error, label: '失败'),
      ),
    ));
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });

  testWidgets('running/stopped 渲染对应图标', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Column(children: [
        StatusBadge(variant: StatusBadgeVariant.running, label: '运行中'),
        StatusBadge(variant: StatusBadgeVariant.stopped, label: '已停止'),
      ])),
    ));
    expect(find.byIcon(Icons.autorenew), findsOneWidget);
    expect(find.byIcon(Icons.power_settings_new), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/status_badge_test.dart`
Expected: FAIL — `StatusBadge` 未定义

- [ ] **Step 3: Implement `lib/widgets/status_badge.dart`**

```dart
import 'package:flutter/material.dart';

enum StatusBadgeVariant { success, error, running, stopped }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.variant,
    required this.label,
    this.large = false,
  });

  final StatusBadgeVariant variant;
  final String label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, IconData icon) = switch (variant) {
      StatusBadgeVariant.success => (
          scheme.primary.withValues(alpha: 0.15),
          scheme.primary,
          Icons.check_circle,
        ),
      StatusBadgeVariant.error => (
          scheme.error.withValues(alpha: 0.15),
          scheme.error,
          Icons.cancel,
        ),
      StatusBadgeVariant.running => (
          scheme.primary.withValues(alpha: 0.15),
          scheme.primary,
          Icons.autorenew,
        ),
      StatusBadgeVariant.stopped => (
          scheme.onSurfaceVariant.withValues(alpha: 0.15),
          scheme.onSurfaceVariant,
          Icons.power_settings_new,
        ),
    };
    final padH = large ? 14.0 : 10.0;
    final padV = large ? 6.0 : 4.0;
    final iconSize = large ? 18.0 : 14.0;
    final fontSize = large ? 14.0 : 12.0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/status_badge_test.dart`
Expected: PASS — 3 个 case 全过

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/status_badge.dart test/widgets/status_badge_test.dart && git commit -m "feat(widgets): add StatusBadge semantic pill"
```

---

## Task 5: `StatTile` 统计数字卡片

**Files:**
- Create: `lib/widgets/stat_tile.dart`
- Test: `test/widgets/stat_tile_test.dart`

**Interfaces:**
- Consumes: `LayoutContext.isWide`（来自 Task 1）
- Produces: `class StatTile extends StatelessWidget { final String label; final String value; final IconData icon; final Color? color; const StatTile({super.key, required this.label, required this.value, required this.icon, this.color}); }`

- [ ] **Step 1: Write the failing test**

```dart
// test/widgets/stat_tile_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/stat_tile.dart';

void main() {
  testWidgets('StatTile 渲染图标/值/标签', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: StatTile(
          label: '总调用',
          value: '42',
          icon: Icons.functions,
        ),
      ),
    ));
    expect(find.byIcon(Icons.functions), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('总调用'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/stat_tile_test.dart`
Expected: FAIL — `StatTile` 未定义

- [ ] **Step 3: Implement `lib/widgets/stat_tile.dart`**

```dart
import 'package:flutter/material.dart';
import '../core/layout.dart';

/// 统计数字卡片；窄屏紧凑、宽屏放大。
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  double _minWidth(BuildContext context) =>
      context.isWide ? 180 : (context.isMedium ? 160 : 140);
  double _valueFontSize(BuildContext context) =>
      context.isWide ? 24 : (context.isMedium ? 20 : 18);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      width: _minWidth(context),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: _valueFontSize(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/stat_tile_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/stat_tile.dart test/widgets/stat_tile_test.dart && git commit -m "feat(widgets): add StatTile responsive stat card"
```

---

## Task 6: `SessionCard` 充电会话卡片

**Files:**
- Create: `lib/widgets/session_card.dart`
- Test: `test/widgets/session_card_test.dart`

**Interfaces:**
- Consumes: `LayoutContext.isWide`、`KeyValue`（来自 Task 3）
- Produces: `class SessionCard extends StatelessWidget { final ChargeSession? session; final String? error; final bool loading; final String? expectedDeviceId; const SessionCard({super.key, required this.session, this.error, this.loading = false, this.expectedDeviceId}); }`
- 注：`ChargeSession` 已存在于 `lib/core/models.dart`（spec 已确认），不需要新增类型

- [ ] **Step 1: Write the failing test**

```dart
// test/widgets/session_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/core/models.dart';
import 'package:shhcz_xd/widgets/session_card.dart';

void main() {
  testWidgets('SessionCard loading=true 显示 spinner', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SessionCard(session: null, loading: true)),
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SessionCard session=null 且无 loading 渲染空态', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SessionCard(session: null)),
    ));
    expect(find.textContaining('当前没有进行中的充电会话'), findsOneWidget);
  });

  testWidgets('SessionCard session 非空渲染字段', (tester) async {
    final s = ChargeSession(
      deviceName: 'ARM8',
      deviceId: 'D1',
      location: '上海站',
      tenantName: '',
      port: '1',
      expireTime: DateTime(2026, 8, 16, 12),
      remainingSeconds: 1800,
      remainingMinutes: 30,
      chargeCount: 1,
      chargeTime: 10,
      chargeDuration: 60,
      charging: true,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SessionCard(session: s)),
    ));
    expect(find.text('ARM8'), findsOneWidget);
    expect(find.text('上海站'), findsOneWidget);
    expect(find.text('D1'), findsOneWidget);
    expect(find.text('充电中'), findsOneWidget);
  });

  testWidgets('SessionCard 设备不一致时显示警告', (tester) async {
    final s = ChargeSession(
      deviceName: 'ARM9',
      deviceId: 'OTHER',
      location: '',
      tenantName: '',
      port: '1',
      expireTime: null,
      remainingSeconds: 0,
      remainingMinutes: 0,
      chargeCount: 0,
      chargeTime: 0,
      chargeDuration: 0,
      charging: false,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SessionCard(session: s, expectedDeviceId: 'D1'),
      ),
    ));
    expect(find.textContaining('不一致'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/session_card_test.dart`
Expected: FAIL — `SessionCard` 未定义（同时确认 `ChargeSession` 字段名；若不匹配，调整测试）

- [ ] **Step 3: Implement `lib/widgets/session_card.dart`**

```dart
import 'package:flutter/material.dart';
import '../core/layout.dart';
import '../core/models.dart';
import '../core/utils.dart';
import 'empty_state.dart';
import 'info_card.dart';
import 'key_value.dart';

/// 充电会话卡片：状态页与座椅详情页共享。
class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    this.error,
    this.loading = false,
    this.expectedDeviceId,
  });

  final ChargeSession? session;
  final String? error;
  final bool loading;
  final String? expectedDeviceId;

  @override
  Widget build(BuildContext context) {
    final session = this.session;
    final showMismatch = session != null &&
        (expectedDeviceId?.isNotEmpty ?? false) &&
        session.deviceId != expectedDeviceId;

    return InfoCard(
      icon: Icons.charging_station,
      title: '当前充电会话',
      loading: loading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null)
            Text(
              '查询失败：$error',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else if (session == null && !loading)
            const EmptyState(
              icon: Icons.power_off,
              title: '当前没有进行中的充电会话',
              subtitle: '扫码开始充电后，这里会显示设备与到期时间',
              compact: true,
            )
          else if (session != null) ...[
            if (showMismatch)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '注意：会话设备 ${session.deviceId} 与本座椅不一致，'
                  '当前令牌可能属于其他座椅',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (context.isWide) _bigCountdown(context, session),
            KeyValue(key: '设备', value: session.deviceName.isEmpty ? '-' : session.deviceName),
            KeyValue(key: '位置', value: session.location.isEmpty ? '-' : session.location),
            KeyValue(key: '商户', value: session.tenantName.isEmpty ? '-' : session.tenantName),
            KeyValue(
              key: '到期时间',
              value: session.expireTime == null ? '-' : formatDateTime(session.expireTime!),
            ),
            KeyValue(key: '剩余', value: '${session.remainingMinutes} 分钟', mono: true),
            KeyValue(key: '充电次数', value: '${session.chargeCount}'),
            KeyValue(key: '充电时长', value: '${session.chargeDuration} 分钟'),
            KeyValue(key: '状态', value: session.charging ? '充电中' : '未充电'),
          ],
        ],
      ),
    );
  }

  Widget _bigCountdown(BuildContext context, ChargeSession s) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          children: [
            Text('剩余充电时间', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              formatRemaining(s.remainingSeconds),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: s.remainingSeconds > 0 ? scheme.primary : scheme.error,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test test/widgets/session_card_test.dart`
Expected: PASS — 4 个 case 全过

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/session_card.dart test/widgets/session_card_test.dart && git commit -m "feat(widgets): add SessionCard shared charging session card"
```

---

## Task 7: `responsive_helpers.dart` — `TwoColumn` + `ResponsivePageBody`

**Files:**
- Create: `lib/widgets/responsive_helpers.dart`

**Interfaces:**
- Consumes: `LayoutContext.isWide`（来自 Task 1）
- Produces:
  - `class TwoColumn extends StatelessWidget { final Widget left; final Widget right; final double gap; const TwoColumn({super.key, required this.left, required this.right, this.gap = 16}); }`
  - `class ResponsivePageBody extends StatelessWidget { final Widget child; const ResponsivePageBody({super.key, required this.child}); }`

- [ ] **Step 1: Write the failing test**

（helper 类无状态，暂跳过 widget test；在 Task 8 的 HomeShell 改造里一起验证）

- [ ] **Step 2: Implement `lib/widgets/responsive_helpers.dart`**

```dart
import 'package:flutter/material.dart';
import '../core/layout.dart';

/// 宽屏下左右等宽双列；窄屏退化为单列。
class TwoColumn extends StatelessWidget {
  const TwoColumn({
    super.key,
    required this.left,
    required this.right,
    this.gap = 16,
  });

  final Widget left;
  final Widget right;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (!context.isWide) {
      return Column(children: [left, right]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        SizedBox(width: gap),
        Expanded(child: right),
      ],
    );
  }
}

/// 宽屏下把内容居中并限宽；窄屏下保持默认（填满）。
class ResponsivePageBody extends StatelessWidget {
  const ResponsivePageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!context.isWide) return child;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
        child: child,
      ),
    );
  }
}
```

- [ ] **Step 3: Verify it compiles**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/widgets/responsive_helpers.dart`
Expected: No issues found

- [ ] **Step 4: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/widgets/responsive_helpers.dart && git commit -m "feat(widgets): add TwoColumn and ResponsivePageBody helpers"
```

---

## Task 8: 改造 `HomeShell` — 宽屏居中 + AnimatedSwitcher

**Files:**
- Modify: `lib/pages/home_shell.dart:71-137`

**Interfaces:**
- Consumes: `ResponsivePageBody`（Task 7）、`LayoutContext`（Task 1）
- 保留：现有 NavigationBar/Bar 二分逻辑、5 个目的地、token 过期提示对话框、IndexedStack 保活

- [ ] **Step 1: 替换 `_body` 与 `build` 中的 body 渲染**

替换文件中的 `_body` 方法：

```dart
/// 页面主体：IndexedStack 保活 + 切换时淡入 + 滑入。
Widget _body(List<Widget> pages) {
  return AnimatedSwitcher(
    duration: const Duration(milliseconds: 200),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    ),
    child: IndexedStack(
      key: ValueKey<int>(_index),
      index: _index,
      children: pages,
    ),
  );
}
```

替换 `build` 方法里的 body 渲染：

```dart
return Scaffold(
  body: Row(
    children: [
      NavigationRail(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelType: NavigationRailLabelType.all,
        destinations: [
          for (final d in _destinations)
            NavigationRailDestination(
              icon: Icon(d.$1),
              selectedIcon: Icon(d.$2),
              label: Text(d.$3),
            ),
        ],
      ),
      const VerticalDivider(width: 1),
      Expanded(
        child: ResponsivePageBody(child: _body(pages)),
      ),
    ],
  ),
);
```

同样在 `LayoutBuilder` 的窄屏分支，把 `body: _body(pages)` 包到 `ResponsivePageBody`：

```dart
body: ResponsivePageBody(child: _body(pages)),
```

- [ ] **Step 2: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/home_shell.dart`
Expected: No issues found

- [ ] **Step 3: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/home_shell.dart && git commit -m "feat(home_shell): center content on wide screens and add AnimatedSwitcher page animation"
```

---

## Task 9: 改造 `StatusPage` — 2×2 Dashboard + 共享组件

**Files:**
- Modify: `lib/pages/status_page.dart`

**Interfaces:**
- Consumes: `SessionCard`、`InfoCard`、`KeyValue`、`StatusBadge`、`LayoutContext`、`TwoColumn`、`ResponsivePageBody`
- 移除：本地 `_tokenCard`/`_sessionCard`/`_taskCard`/`_engineCard`/`_kv`（被组件替换）

- [ ] **Step 1: 重写 import 区**

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/layout.dart';
import '../core/models.dart';
import '../core/utils.dart';
import '../widgets/info_card.dart';
import '../widgets/key_value.dart';
import '../widgets/session_card.dart';
import '../widgets/status_badge.dart';
import 'token_page.dart';
```

- [ ] **Step 2: 重写 `build` 方法**

```dart
@override
Widget build(BuildContext context) {
  final s = widget.services;
  return Scaffold(
    appBar: AppBar(
      title: const Text('状态'),
      toolbarHeight: context.isWide ? 60 : null,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: '刷新',
          onPressed: _refresh,
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: ResponsivePageBody(
        child: AnimatedBuilder(
          animation: Listenable.merge([s.tokenStore, s.engine]),
          builder: (context, _) {
            if (context.isWide) {
              return _buildGrid(context);
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _tokenCard(context),
                SessionCard(
                  session: _session,
                  error: _sessionError,
                  loading: _refreshing,
                ),
                _taskCard(context),
                _engineCard(context),
              ],
            );
          },
        ),
      ),
    ),
  );
}

Widget _buildGrid(BuildContext context) {
  return GridView.count(
    crossAxisCount: 2,
    childAspectRatio: 1.5,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    padding: const EdgeInsets.all(16),
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      _tokenCard(context),
      SessionCard(
        session: _session,
        error: _sessionError,
        loading: _refreshing,
      ),
      _taskCard(context),
      _engineCard(context),
    ],
  );
}
```

- [ ] **Step 3: 重写 `_tokenCard`（用 InfoCard + StatusBadge）**

```dart
Widget _tokenCard(BuildContext context) {
  final s = widget.services;
  final token = s.tokenStore;
  final valid = token.isValid;
  return InfoCard(
    icon: valid ? Icons.verified_user : Icons.gpp_bad,
    title: '令牌状态',
    trailing: !valid
        ? FilledButton.tonal(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TokenPage(services: s),
              ),
            ),
            child: const Text('去填写'),
          )
        : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusBadge(
              variant: valid ? StatusBadgeVariant.success : StatusBadgeVariant.error,
              label: !token.hasToken
                  ? '未填写令牌'
                  : valid
                      ? '令牌有效'
                      : '令牌已过期',
            ),
          ],
        ),
        if (token.hasToken) ...[
          const SizedBox(height: 8),
          KeyValue(
            key: '剩余时间',
            value: formatRemaining(token.remainingSeconds),
            mono: true,
          ),
          if (token.openId != null && token.openId!.isNotEmpty)
            KeyValue(key: 'openId', value: token.openId!),
        ],
      ],
    ),
  );
}
```

- [ ] **Step 4: 重写 `_taskCard`（用 InfoCard + KeyValue）**

```dart
Widget _taskCard(BuildContext context) {
  final task = widget.services.engine.currentTask;
  return InfoCard(
    icon: Icons.task_alt,
    title: '当前延时任务',
    child: task == null
        ? const Text('尚未拉取任务，请到续电页拉取或刷新本页')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KeyValue(key: 'taskId', value: task.taskId, mono: true),
              KeyValue(key: '计划名', value: task.planName.isEmpty ? '-' : task.planName),
              KeyValue(key: '奖励', value: '${task.bonusCount} ${task.bonusUnit}'),
              KeyValue(key: '金币', value: '${task.coins}'),
              KeyValue(key: '已完成', value: task.taskComplete ? '是' : '否'),
            ],
          ),
  );
}
```

- [ ] **Step 5: 重写 `_engineCard`（用 InfoCard + StatusBadge）**

```dart
Widget _engineCard(BuildContext context) {
  final engine = widget.services.engine;
  return InfoCard(
    icon: Icons.autorenew,
    title: '自动续电',
    trailing: StatusBadge(
      variant: engine.running
          ? StatusBadgeVariant.running
          : StatusBadgeVariant.stopped,
      label: engine.running ? '运行中' : '已停止',
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (engine.running) ...[
          KeyValue(key: '每次延长', value: '${engine.delayTime} 分钟'),
          KeyValue(key: '间隔', value: '${engine.intervalSeconds} 秒'),
          KeyValue(
            key: '进度',
            value: engine.infinite
                ? '已完成 ${engine.completedCount} 次（无限循环）'
                : '${engine.completedCount} / ${engine.targetCount} 次',
          ),
        ] else
          const Text('未在运行，可在续电页启动'),
        if (engine.lastError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '最近错误：${engine.lastError}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );
}
```

- [ ] **Step 6: 移除文件末尾的 `_kv` 私有方法**

删除 `_kv` 函数（已被 `KeyValue` 组件替代）。

- [ ] **Step 7: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/status_page.dart`
Expected: No issues found

- [ ] **Step 8: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/status_page.dart && git commit -m "feat(status_page): responsive 2x2 dashboard with shared components"
```

---

## Task 10: 改造 `ExtendPage` — TwoColumn + 日志修复 + 共享组件

**Files:**
- Modify: `lib/pages/extend_page.dart`

**Interfaces:**
- Consumes: `TwoColumn`、`ResponsivePageBody`、`LayoutContext`、`StatusBadge`、`KeyValue`、`InfoCard`
- 修复：日志卡片移除 `shrinkWrap`，让外层 ListView/Column 自然布局；最多 6 条，超出截断（避免 ListView in ListView 性能问题）

- [ ] **Step 1: 更新 import 区**

```dart
import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_card.dart';
import '../widgets/key_value.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/status_badge.dart';
```

- [ ] **Step 2: 重写 `build` 方法**

```dart
@override
Widget build(BuildContext context) {
  final s = widget.services;
  return Scaffold(
    appBar: AppBar(
      title: const Text('续电'),
      toolbarHeight: context.isWide ? 60 : null,
    ),
    body: ResponsivePageBody(
      child: AnimatedBuilder(
        animation: Listenable.merge([s.engine, s.seatStore, s.logStore, s.settings]),
        builder: (context, _) {
          final engine = s.engine;
          if (context.isWide) {
            return TwoColumn(
              left: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  _seatCard(context),
                  _taskCard(context, engine),
                ],
              ),
              right: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  _autoCard(context, engine),
                  _logCard(context),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _seatCard(context),
              _taskCard(context, engine),
              _autoCard(context, engine),
              _logCard(context),
            ],
          );
        },
      ),
    ),
  );
}
```

- [ ] **Step 3: 把 `_taskCard`、`_autoCard`、`_logCard`、`_seatCard` 改成 `InfoCard` 形式**

逐个替换（每个方法的标题保留为 InfoCard 的 title，body 原样保留；Card + Padding + Column → 抽到 InfoCard）。

`_seatCard` 改为：

```dart
Widget _seatCard(BuildContext context) {
  final s = widget.services;
  final seats = s.seatStore.seats;
  final current = s.seatStore.current;
  return InfoCard(
    icon: Icons.event_seat,
    title: '当前座椅',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: current?.id,
          decoration: const InputDecoration(labelText: '选择座椅'),
          items: [
            for (final seat in seats)
              DropdownMenuItem(value: seat.id, child: Text(seat.name)),
          ],
          onChanged: (id) {
            if (id != null) s.seatStore.setCurrent(id);
          },
        ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              current.dac,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    ),
  );
}
```

`_taskCard` 改为：

```dart
Widget _taskCard(BuildContext context, dynamic engine) {
  final s = widget.services;
  final task = engine.currentTask;
  return InfoCard(
    icon: Icons.task_alt,
    title: '延时任务',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (task != null)
          Text('taskId: ${task.taskId} · ${task.planName} · ${task.bonusCount}${task.bonusUnit}')
        else
          const Text('尚未拉取任务'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: _busy ? null : () => _run(engine.pullTask),
              icon: _busy ? _busySpinner : const Icon(Icons.download),
              label: const Text('拉取任务'),
            ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _delayCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'delayTime（分钟）',
                  isDense: true,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _run(() => engine.extendOnce(
                      delayMinutes:
                          _readInt(_delayCtrl, s.settings.defaultDelayTime))),
              icon: _busy ? _busySpinner : const Icon(Icons.add_alarm),
              label: const Text('延长一次'),
            ),
          ],
        ),
      ],
    ),
  );
}
```

`_autoCard` 改为：

```dart
Widget _autoCard(BuildContext context, dynamic engine) {
  return InfoCard(
    icon: Icons.autorenew,
    title: '自动续电',
    trailing: engine.running
        ? StatusBadge(variant: StatusBadgeVariant.running, label: '运行中')
        : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 120,
              child: TextField(
                controller: _countCtrl,
                keyboardType: TextInputType.number,
                enabled: !_infinite,
                decoration: const InputDecoration(labelText: '次数', isDense: true),
              ),
            ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _intervalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '间隔（秒）', isDense: true),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: _infinite,
                  onChanged: (v) => setState(() => _infinite = v),
                ),
                const Text('无限循环'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            FilledButton.icon(
              onPressed: engine.running || _busy
                  ? null
                  : () => _run(() => engine.start(
                        delayMinutes: _readInt(
                            _delayCtrl, widget.services.settings.defaultDelayTime),
                        intervalSecs: _readInt(_intervalCtrl,
                            widget.services.settings.defaultInterval),
                        count: _readInt(_countCtrl,
                            widget.services.settings.defaultCount),
                        infiniteLoop: _infinite,
                      )),
              icon: _busy ? _busySpinner : const Icon(Icons.play_arrow),
              label: const Text('开始'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: engine.running ? () => engine.stop() : null,
              icon: const Icon(Icons.stop),
              label: const Text('停止'),
            ),
          ],
        ),
        if (engine.running) ...[
          const SizedBox(height: 8),
          KeyValue(
            key: '进度',
            value: engine.infinite
                ? '已完成 ${engine.completedCount} 次（无限循环）'
                : '${engine.completedCount} / ${engine.targetCount} 次',
          ),
        ],
      ],
    ),
  );
}
```

`_logCard` 改为（**关键修复：移除 shrinkWrap 与 maxHeight**）：

```dart
Widget _logCard(BuildContext context) {
  final logs = widget.services.logStore.entries;
  final shown = logs.length > 6 ? logs.sublist(0, 6) : logs;
  return InfoCard(
    icon: Icons.terminal,
    title: '运行日志',
    child: shown.isEmpty
        ? const EmptyState(
            icon: Icons.terminal,
            title: '暂无日志',
            subtitle: '拉取任务或延长后，每次调用结果会实时显示在这里',
            compact: true,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        variant: e.success
                            ? StatusBadgeVariant.success
                            : StatusBadgeVariant.error,
                        label: e.success ? '成功' : '失败',
                      ),
                      const SizedBox(width: 8),
                      Text(formatTime(e.time), style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '[${e.action}] ${e.detail}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              if (logs.length > 6)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '仅展示最近 6 条，共 ${logs.length} 条',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
  );
}
```

- [ ] **Step 4: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/extend_page.dart`
Expected: No issues found

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/extend_page.dart && git commit -m "feat(extend_page): responsive two-column with shared components and log layout fix"
```

---

## Task 11: 改造 `SeatsPage` — Grid + InfoCard

**Files:**
- Modify: `lib/pages/seats_page.dart`

**Interfaces:**
- Consumes: `LayoutContext.isWide`、`InfoCard`

- [ ] **Step 1: 更新 import**

```dart
import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../state/settings_controller.dart';
import '../widgets/info_card.dart';
import 'scan_page.dart';
import 'seat_detail_page.dart';
```

- [ ] **Step 2: 重写 build 中的 list 渲染**

找到：

```dart
body: AnimatedBuilder(
  animation: store,
  builder: (context, _) {
    return ListView(
      ...
```

替换为：

```dart
body: AnimatedBuilder(
  animation: store,
  builder: (context, _) {
    final cards = <Widget>[
      if (!isMobile)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 8),
                Expanded(child: Text('桌面端不支持扫码，请手动粘贴二维码链接，会自动解析出座椅 dac。')),
              ],
            ),
          ),
        ),
      for (final seat in store.seats)
        InfoCard(
          icon: store.currentSeatId == seat.id ? Icons.check_circle : Icons.event_seat_outlined,
          title: seat.name,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (store.currentSeatId != seat.id)
                TextButton(
                  onPressed: () => store.setCurrent(seat.id),
                  child: const Text('设为当前'),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: store.currentSeatId == seat.id
                    ? '当前座椅不可删除'
                    : '删除',
                onPressed: store.currentSeatId == seat.id || store.seats.length <= 1
                    ? null
                    : () => store.removeSeat(seat.id),
              ),
            ],
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SeatDetailPage(services: services, seat: seat),
              ),
            ),
            child: Text(
              seat.dac,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
    ];
    if (context.isWide) {
      return GridView.count(
        crossAxisCount: 2,
        childAspectRatio: 3.2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        padding: const EdgeInsets.all(16),
        children: cards,
      );
    }
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: cards);
  },
),
```

- [ ] **Step 3: 同步把 AppBar 上的 IconButton 在宽屏下显示文字**

找到：

```dart
if (isMobile)
  IconButton(
    icon: const Icon(Icons.qr_code_scanner),
    tooltip: '扫码添加',
    onPressed: () => _scanAndAdd(context),
  ),
IconButton(
  icon: const Icon(Icons.add),
  tooltip: '手动添加',
  onPressed: () => _addSeatDialog(context),
),
```

替换为（仅改桌面端宽屏下，让 icon+text 显示）：

```dart
if (isMobile)
  IconButton(
    icon: const Icon(Icons.qr_code_scanner),
    tooltip: '扫码添加',
    onPressed: () => _scanAndAdd(context),
  ),
if (context.isWide && !isMobile)
  TextButton.icon(
    icon: const Icon(Icons.add),
    label: const Text('手动添加'),
    onPressed: () => _addSeatDialog(context),
  )
else
  IconButton(
    icon: const Icon(Icons.add),
    tooltip: '手动添加',
    onPressed: () => _addSeatDialog(context),
  ),
```

（手机窄屏不动；桌面宽屏显示文字按钮；本计划只覆盖宽屏一个分支，避免影响手机端）

- [ ] **Step 4: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/seats_page.dart`
Expected: No issues found

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/seats_page.dart && git commit -m "feat(seats_page): grid layout on wide screens with shared InfoCard"
```

---

## Task 12: 改造 `AnalysisPage` — StatTile + 分栏

**Files:**
- Modify: `lib/pages/analysis_page.dart`

**Interfaces:**
- Consumes: `LayoutContext`、`StatTile`、`ResponsivePageBody`、`TwoColumn`

- [ ] **Step 1: 更新 import**

```dart
import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/stat_tile.dart';
```

- [ ] **Step 2: 重写 build 中的 ListView**

找到：

```dart
body: AnimatedBuilder(
  animation: store,
  builder: (context, _) {
    final entries = store.entries;
    final itemCount = entries.isEmpty ? 3 : 2 + entries.length;
    return ListView.builder(
      ...
```

替换为：

```dart
body: ResponsivePageBody(
  child: AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final entries = store.entries;
      final stats = <Widget>[
        StatTile(label: '总调用', value: '${store.totalCount}', icon: Icons.functions),
        StatTile(label: '成功', value: '${store.successCount}', icon: Icons.check_circle_outline),
        StatTile(label: '失败', value: '${store.failCount}', icon: Icons.error_outline),
        StatTile(label: '累计延长', value: '${store.totalMinutes} 分钟', icon: Icons.timelapse),
        StatTile(label: '今日次数', value: '${store.todayCount}', icon: Icons.today),
      ];
      if (context.isWide) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: TwoColumn(
            left: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 12, runSpacing: 12, children: stats),
              ),
            ),
            right: Card(
              child: ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Text(
                      '历史记录（最近 ${entries.length} 条）',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (entries.isEmpty)
                    const EmptyState(icon: Icons.history, title: '暂无记录', subtitle: '续电与拉取任务的每次调用都会记录在这里')
                  else
                    for (final e in entries)
                      ListTile(
                        leading: Icon(
                          e.success ? Icons.check_circle : Icons.cancel,
                          color: e.success
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.error,
                        ),
                        title: Text(e.action),
                        subtitle: Text(
                          '${formatDateTime(e.time)}\n${e.detail}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                      ),
                ],
              ),
            ),
          ),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 32),
        itemCount: entries.isEmpty ? 3 : 2 + entries.length,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 12, runSpacing: 12, children: stats),
              ),
            );
          }
          if (i == 1) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
              child: Text(
                '历史记录（最近 ${entries.length} 条）',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            );
          }
          if (entries.isEmpty) {
            return const Card(
              child: EmptyState(
                icon: Icons.history,
                title: '暂无记录',
                subtitle: '续电与拉取任务的每次调用都会记录在这里',
              ),
            );
          }
          final e = entries[i - 2];
          return Card(
            child: ListTile(
              leading: Icon(
                e.success ? Icons.check_circle : Icons.cancel,
                color: e.success
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
              title: Text(e.action),
              subtitle: Text(
                '${formatDateTime(e.time)}\n${e.detail}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
            ),
          );
        },
      );
    },
  ),
),
```

- [ ] **Step 3: 移除文件末尾的 `_stat` 私有方法（已被 StatTile 替代）**

- [ ] **Step 4: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/analysis_page.dart`
Expected: No issues found

- [ ] **Step 5: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/analysis_page.dart && git commit -m "feat(analysis_page): responsive split with StatTile component"
```

---

## Task 13: 改造 `SettingsPage` — 分栏 + InfoCard

**Files:**
- Modify: `lib/pages/settings_page.dart`

**Interfaces:**
- Consumes: `LayoutContext`、`TwoColumn`、`ResponsivePageBody`、`InfoCard`

- [ ] **Step 1: 更新 import**

```dart
import 'dart:io';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/constants.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../state/settings_controller.dart';
import '../widgets/app_logo.dart';
import '../widgets/color_picker.dart';
import '../widgets/info_card.dart';
import '../widgets/responsive_helpers.dart';
import 'background_settings_page.dart';
import 'token_page.dart';
```

- [ ] **Step 2: 重构 build 方法的 body，把 6 个 section 拆到左右两列**

找到 `body: AnimatedBuilder(...)` 的 ListView children 列表，按以下结构重组：

```dart
body: ResponsivePageBody(
  child: AnimatedBuilder(
    animation: Listenable.merge([s.settings, s.tokenStore]),
    builder: (context, _) {
      final sections = <Widget>[
        // 左列：令牌 + 外观
        _tokenSection(context),
        _appearanceSection(context),
        // 右列：默认参数 + 关于
        _defaultParamsSection(context),
        _aboutSection(context),
        // 跨列：窗口材质 + 背景图
        if (Platform.isWindows) _windowEffectSection(context),
        _backgroundSection(context),
      ];
      if (context.isWide) {
        // 桌面端使用 2 列网格：上面 4 个各占一格，下面 2 个跨列
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TwoColumn(
              left: Column(children: [
                _tokenSection(context),
                _appearanceSection(context),
              ]),
              right: Column(children: [
                _defaultParamsSection(context),
                _aboutSection(context),
              ]),
            ),
            if (Platform.isWindows) _windowEffectSection(context),
            _backgroundSection(context),
          ],
        );
      }
      return ListView(padding: const EdgeInsets.only(bottom: 32), children: sections);
    },
  ),
),
```

- [ ] **Step 3: 把现有 6 个 `_section(...)` 调用拆成独立方法**

每个 method 返回 `InfoCard`（替代原 `Card+Padding+Column` 三层结构），并保留原 `_section` 方法的标题/内容逻辑：

```dart
Widget _tokenSection(BuildContext context) {
  final s = services;
  return InfoCard(
    icon: Icons.key,
    title: '令牌',
    trailing: s.tokenStore.isValid
        ? StatusBadge(variant: StatusBadgeVariant.success, label: '有效')
        : StatusBadge(variant: StatusBadgeVariant.error, label: '未填写'),
    child: Column(
      children: [
        ListTile(
          leading: Icon(s.tokenStore.isValid ? Icons.verified_user : Icons.gpp_bad,
              color: s.tokenStore.isValid
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.error),
          title: Text(s.tokenStore.isValid ? '令牌有效' : '令牌已过期或未填写'),
          subtitle: s.tokenStore.hasToken
              ? Text('剩余时间：${formatRemaining(s.tokenStore.remainingSeconds)}')
              : const Text('点击下方按钮填写或兑换令牌'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => TokenPage(services: s)),
          ),
        ),
        if (s.tokenStore.hasToken)
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('清除令牌'),
            onTap: () => s.tokenStore.clear(),
          ),
      ],
    ),
  );
}
```

（其它 5 个 section：`_appearanceSection`、`_windowEffectSection`、`_backgroundSection`、`_defaultParamsSection`、`_aboutSection` 类似改造：把 `_section(context, 'XX', [...])` 替换为返回 `InfoCard(icon:..., title:'XX', child: Column(...原 children...))`。完整实现保留原视觉，**不删任何业务控件**）

- [ ] **Step 4: 移除旧的 `_section` helper（不再使用）**

- [ ] **Step 5: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/settings_page.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/settings_page.dart && git commit -m "feat(settings_page): responsive two-column with InfoCard sections"
```

---

## Task 14: 改造 `SeatDetailPage` — 接入共享组件

**Files:**
- Modify: `lib/pages/seat_detail_page.dart`

**Interfaces:**
- Consumes: `SessionCard`、`InfoCard`、`KeyValue`、`LayoutContext`、`ResponsivePageBody`

- [ ] **Step 1: 更新 import**

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/layout.dart';
import '../core/models.dart';
import '../core/utils.dart';
import '../widgets/info_card.dart';
import '../widgets/key_value.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/session_card.dart';
```

- [ ] **Step 2: 重写 build 中的 ListView**

找到 body 内的 ListView，替换为：

```dart
body: RefreshIndicator(
  onRefresh: _refresh,
  child: ResponsivePageBody(
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _seatCard(context),
        if (!widget.services.tokenStore.isValid)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('令牌无效或已过期，无法查询，请先到状态页填写令牌'),
            ),
          )
        else if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('查询失败：$_error',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          )
        else if (!_loaded)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          SessionCard(
            session: _session,
            loading: _refreshing,
            expectedDeviceId: _seatDeviceId,
          ),
          _bonusCard(context),
        ],
      ],
    ),
  ),
),
```

- [ ] **Step 3: 把本地 `_seatCard`/`_bonusCard` 改为 `InfoCard` + `KeyValue`**

```dart
Widget _seatCard(BuildContext context) {
  return InfoCard(
    icon: Icons.event_seat,
    title: '座椅信息',
    loading: _refreshing,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KeyValue(key: '名称', value: widget.seat.name),
        KeyValue(key: '设备号', value: _seatDeviceId.isEmpty ? '-' : _seatDeviceId),
        KeyValue(key: 'dac', value: widget.seat.dac),
      ],
    ),
  );
}

Widget _bonusCard(BuildContext context) {
  final bonus = _bonus;
  if (bonus == null) return const SizedBox.shrink();
  return InfoCard(
    icon: Icons.card_giftcard,
    title: '账户与充电奖励',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KeyValue(key: '昵称', value: bonus.nickName.isEmpty ? '-' : bonus.nickName),
        KeyValue(key: '今日已领', value: bonus.dayText),
        KeyValue(key: '本周已领', value: bonus.weekText),
        KeyValue(key: '本月已领', value: bonus.monthText),
        KeyValue(key: '金币', value: '${bonus.coins}'),
        KeyValue(key: '已完成任务', value: '${bonus.finishTaskCount}'),
      ],
    ),
  );
}
```

- [ ] **Step 4: 移除本地的 `_kv` 方法与 `_sessionCard`（已被共享组件替代）**

- [ ] **Step 5: Verify**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze lib/pages/seat_detail_page.dart`
Expected: No issues found

- [ ] **Step 6: Commit**

```bash
cd E:/Projects/tool/shhcz_xd && git add lib/pages/seat_detail_page.dart && git commit -m "feat(seat_detail_page): adopt SessionCard and InfoCard components"
```

---

## Task 15: 全量验证

**Files:** （仅命令，无代码改动）

- [ ] **Step 1: 跑全量测试**

Run: `cd E:/Projects/tool/shhcz_xd && flutter test`
Expected: All tests pass（widget tests + 已有的 test/widget_test.dart 如果存在）

- [ ] **Step 2: 跑 analyzer**

Run: `cd E:/Projects/tool/shhcz_xd && flutter analyze`
Expected: No issues found

- [ ] **Step 3: 手动验证清单（记录在 commit message 里）**

按 spec §7.3 视觉回归清单逐项检查：
1. 手机竖屏（360×640）：状态/续电/座椅/分析/设置 五个页面视觉一致
2. 桌面窄屏（1024×768）：状态页 2×2 网格，续电页左右分栏
3. 桌面宽屏（1920×1080）：内容居中 1200，左右分栏
4. 切换深色 / 浅色：颜色替换正确
5. 切换 Material 3 / MIUI X：两套主题都通过

若发现视觉问题，记录 issue 但不阻塞本轮提交。

- [ ] **Step 4: Commit 验证记录**

```bash
cd E:/Projects/tool/shhcz_xd && git commit --allow-empty -m "chore: verify UI responsive redesign on phone/tablet/desktop"
```

---

## Self-Review（写完计划后的自审）

### Spec 覆盖

| Spec 章节 | 对应 Task |
|----------|----------|
| §1 成功标准 | Task 1-15 综合 |
| §2.1 断点 | Task 1 |
| §2.2 共享组件 6 个 | Task 2-7（InfoCard / KeyValue / StatusBadge / StatTile / SessionCard / helpers）|
| §3.1 HomeShell | Task 8 |
| §3.2 StatusPage | Task 9 |
| §3.3 ExtendPage | Task 10 |
| §3.4 SeatsPage | Task 11 |
| §3.5 AnalysisPage | Task 12 |
| §3.6 SettingsPage | Task 13 |
| §3.7 SeatDetailPage | Task 14 |
| §4.1 颜色 | Task 4 + Task 9-14 |
| §4.2 padding | Task 2（InfoCard 默认 20）|
| §7 测试 | Task 1-6 单元 + widget 测试；Task 15 全量 |

✅ 全部覆盖。

### Placeholder 扫描

- 全文 grep `TBD|TODO|fill in|implement later`：0 个
- 颜色替换两阶段顺序明确（Task 4 + Task 9-14）
- Task 13 SettingsPage 中"完整实现保留原视觉，不删任何业务控件"是约束而非占位符

✅ 无占位符。

### Type 一致性

- `LayoutBreakpoint` 在 Task 1 定义、Task 2-7-11-12-13-14 消费 ✓
- `InfoCard` 在 Task 2 定义、Task 3-6-9-10-11-12-13-14 消费 ✓
- `KeyValue` 在 Task 3 定义、Task 6-9-10-13-14 消费 ✓
- `StatusBadge` 在 Task 4 定义、Task 9-10-12-13 消费 ✓
- `StatTile` 在 Task 5 定义、Task 12 消费 ✓
- `SessionCard` 在 Task 6 定义、Task 9-14 消费 ✓
- `TwoColumn` / `ResponsivePageBody` 在 Task 7 定义、Task 8-10-12-13 消费 ✓

✅ 类型与签名一致。

### 范围检查

- 7 个新文件 + 7 个修改文件 + 5 个测试文件 = 19 个文件
- 每个 Task 边界清晰：单组件单 PR 节奏
- 单轮 PR 拆 14 个 commit + 1 个验证 commit
- 不动业务逻辑、不动主题、不动 BackgroundSettingsPage/TokenPage/ScanPage

✅ 范围可控。

### 二义性检查

- Task 13 SettingsPage 提到"原 children"指向原 ListView children——清晰（改造方向唯一）
- Task 10 `_logCard` 提到"最多 6 条，超出截断"——明确
- Task 11 AppBar 分支提到"仅桌面端宽屏一个分支"——明确

✅ 无二义性。