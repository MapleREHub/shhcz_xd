# UI 响应式改造设计

**日期**: 2026-08-16
**范围**: `shhcz_xd` Flutter 客户端桌面/宽屏响应式优化
**优先级**: 桌面/宽屏响应式 > 组件复用 > 视觉一致性微调
**不在范围**: 业务逻辑、主题色板、BackgroundSettingsPage/TokenPage 功能专属页、release/CI

---

## 1. 目标与成功标准

### 1.1 目标

让桌面/宽屏（≥ 840 px）下，应用从「手机布局勉强可用」升级为「桌面布局真正舒适」。同时保持手机端体验不劣化。引入共享组件，让后续维护成本下降。

### 1.2 成功标准（可验证）

1. 桌面宽屏（≥ 1200 px）下，状态页呈现 2×2 Dashboard Grid，session 卡片有显著的剩余时间展示位
2. 桌面宽屏下，续电页左右分栏：左（座椅+任务）、右（自动续电+日志）
3. 桌面宽屏下，分析页左右分栏：左统计 Grid、右历史记录
4. 桌面宽屏下，设置页左右分栏：左（令牌+外观）、右（默认参数+关于），窗口材质横跨
5. 桌面宽屏下，座椅列表用 Grid（2 列）展示
6. 手机竖屏（< 600 px）下，所有页面行为不变（视觉一致性微调除外）
7. 状态页和座椅详情页的 session 卡片合并为单一组件，消除 200+ 行重复代码
8. `Colors.green` / `Colors.red` 硬编码全部替换为 `colorScheme` 派生色
9. 切页动画从纯 Opacity 升级为 FadeTransition + 轻量 SlideTransition

---

## 2. 架构

### 2.1 响应式断点（新增 `lib/core/layout.dart`）

| 断点名 | 宽度区间 | 适用 |
|--------|---------|------|
| compact | `< 600` | 手机竖屏 |
| medium | `600–839` | 手机横屏 / 小平板 |
| expanded | `840–1199` | 桌面窄屏 |
| large | `≥ 1200` | 桌面宽屏 / 大显示器 |

提供：

```dart
enum LayoutBreakpoint { compact, medium, expanded, large }

extension LayoutContext on BuildContext {
  LayoutBreakpoint get layoutBreakpoint;
  bool get isCompact;       // < 600
  bool get isMedium;        // 600..839
  bool get isWide;          // >= 840
  bool get isExpanded;      // 840..1199
  bool get isLarge;         // >= 1200
}
```

实现使用 `MediaQuery.sizeOf(context).width`，并暴露 `LayoutBreakpoints.kCompact = 600`、`kExpanded = 840`、`kLarge = 1200` 三个常量，避免魔法数字。

### 2.2 共享组件（新增于 `lib/widgets/`）

#### `info_card.dart` — `InfoCard`

通用卡片容器，统一标题行与内容布局：

```dart
InfoCard(
  icon: Icons.bolt,
  title: '当前充电会话',
  trailing: Optional<Widget>,   // 右侧附加（按钮、徽章、loading 圈）
  loading: bool,               // 右上角小 spinner
  child: Widget,               // 卡片主体内容
)
```

封装：Card + Padding(20) + Column[标题行 + SizedBox(12) + child]。

#### `key_value.dart` — `KeyValue`

替代 `status_page._kv` 和 `seat_detail_page._kv` 的重复实现。响应式宽度：

| 断点 | key 列宽 |
|------|---------|
| compact | 64 |
| medium | 76 |
| expanded+ | 96 |

并支持 `mono` 标志开启 `FontFeature.tabularFigures()`（用于倒计时数字）。

#### `session_card.dart` — `SessionCard`

把状态页和座椅详情页几乎一致的充电会话卡片合并。`SessionCard`：

- 接收 `ChargeSession?`、`String? error`、`bool loading`、`String? expectedDeviceId`
- 当 `expectedDeviceId` 非空且与 `session.deviceId` 不一致时，渲染顶部警告条
- 当 `session == null && !loading && error == null` 时渲染 `EmptyState(compact)`
- 当 `session != null` 时渲染完整字段列表；宽屏（≥ expanded）时把"剩余充电时间"提到顶部作为大号 display

#### `status_badge.dart` — `StatusBadge`

成功/失败/运行中/已停止 等胶囊徽章。`StatusBadge.variant(...)`，颜色统一走 `colorScheme`：

| variant | 颜色源 | icon |
|---------|--------|------|
| success | primary / green-onPrimary | check_circle |
| error | error / onError | cancel |
| running | primary | autorenew |
| stopped | outline / onSurfaceVariant | power_settings_new |

提供 `.large` 标志控制 padding。

#### `stat_tile.dart` — `StatTile`

统一分析页统计卡片。接收 `label`、`value`、`icon`、`color?`（默认 `colorScheme.primary`）。响应式规格：

| 断点 | minWidth | value 字号 |
|------|----------|-----------|
| compact | 140 | 18 |
| medium | 160 | 20 |
| expanded+ | 180 | 24 |

#### `responsive_page.dart` — 工具（非强制继承）

提供两个 helper：

```dart
class ResponsiveScaffold extends StatelessWidget {
  // 统一处理宽屏居中 (maxWidth: 1200) + NavigationRail/Bar 二选一
  // 委托给传入的 builder
}

class TwoColumn extends StatelessWidget {
  // wide=true 时左右等宽；wide=false 时退化为单列
  const TwoColumn({required this.left, required this.right, this.large = false});
}
```

---

## 3. 页面响应式改造

### 3.1 HomeShell (`pages/home_shell.dart`)

- 保留现有 NavigationBar/Bar 分支（840 切 Rail）
- expanded+ 时主内容用 `Center + ConstrainedBox(maxWidth: 1200)` 居中
- `_body` 切页动画从 `TweenAnimationBuilder<Opacity>` 升级为 `AnimatedSwitcher(duration: 200ms, transitionBuilder: FadeTransition + 微缩)`

### 3.2 StatusPage (`pages/status_page.dart`)

- compact/medium：保持现状（4 张 Card 纵列）
- expanded+：改用 `GridView.count(crossAxisCount: 2, childAspectRatio: 1.4)`，把 4 个 card 排成 2×2
- `_sessionCard` 改用 `SessionCard`
- `_tokenCard`、`_engineCard` 改用 `InfoCard + StatusBadge`
- 移除本地 `_kv`，改用 `KeyValue`

### 3.3 ExtendPage (`pages/extend_page.dart`)

- compact/medium：保持现状
- expanded+：`TwoColumn`，左 = `_seatCard + _taskCard`，右 = `_autoCard + _logCard`
- 续电控件区（次数 / 间隔 / 无限循环 Switch）从 `Wrap` 改成紧凑的 `Row`，仅在窄屏 wrap
- 日志卡片移除 `shrinkWrap: true`（外层 ListView 高度计算隐患），改用 ListView.builder 直接展开（取消 maxHeight 限制，让 ListView 自然布局）
- 所有硬编码 `Colors.green/red` 替换为 `StatusBadge`

### 3.4 SeatsPage (`pages/seats_page.dart`)

- compact：保留 ListView
- medium+：改用 `GridView.builder(crossAxisCount: isLarge ? 2 : 2, childAspectRatio: 3.0)`，桌面端整齐排列
- `AppBar` 上的「扫码添加」按钮在 medium+ 显示为文字+icon 组合（非仅 icon）

### 3.5 AnalysisPage (`pages/analysis_page.dart`)

- compact：5 个 Wrap 统计 + 历史记录（现状）
- medium：2 列 Grid 统计 + 历史记录
- expanded+：左侧 6 网格统计（2 列 × 3 行），右侧历史记录 ListView
- 自定义 `_stat` 改用 `StatTile`

### 3.6 SettingsPage (`pages/settings_page.dart`)

- compact/medium：保持现状
- expanded+：左右分栏，左 = 令牌 + 外观，右 = 续电默认参数 + 关于；窗口材质、背景图片横跨两列
- `_section` 改用 `InfoCard` 简化
- `_intParamTile` 改用 `InfoCard` + 内嵌 Row，减少 Padding 冗余

### 3.7 SeatDetailPage (`pages/seat_detail_page.dart`)

- 移除本地 `_sessionCard`，改用共享 `SessionCard` 并传入 `expectedDeviceId = _seatDeviceId`
- 移除本地 `_kv`，改用 `KeyValue`
- 移除本地 `_seatCard` 改用 `InfoCard`
- 宽屏下大号剩余充电时间倒计时由 `SessionCard` 内部处理

### 3.8 桌面 AppBar 微调

桌面端（expanded+）所有页面 AppBar 高度从 `kToolbarHeight` (56) 调整为 60，与 NavigationRail 视觉对齐。引入 `ResponsiveAppBar` helper 或直接在每个 Scaffold 内使用 `AppBar(toolbarHeight: isWide ? 60 : null)`。

---

## 4. 视觉一致性微调

### 4.1 颜色统一

替换所有：

- `Colors.green` / `Colors.red` / `Colors.grey` 在页面代码中**禁止**直接出现；改用语义组件 `StatusBadge`（变体 success/error/stopped 等）或 `colorScheme` 派生色
- 调用点优先使用 `StatusBadge.variant(...)`；当没有合适的 Badge 形态时，使用 `Theme.of(context).colorScheme.{primary|error|onSurfaceVariant}` 等
- 唯一允许硬编码颜色的地方：`StatusBadge` 内部、`EmptyState` 内部、`AppLogo` 内部（语义性颜色是组件 API 的一部分）

实施时按以下顺序替换：
1. 先新增 `StatusBadge`，把"运行中/已停止/成功/失败"全部接入
2. 再把页面里剩余的 `Colors.green/red/grey` 替换为 colorScheme 引用

### 4.2 Padding 节奏

| 场景 | 旧值 | 新值 |
|------|------|------|
| Card 内 Padding | 16 | 20 |
| Card 内 section 间距 | 8 | 12 |
| 列表底部 | 24 | 32 |
| 桌面宽屏下页面水平 padding | 0 | 24 |

### 4.3 字号节奏（仅桌面）

- 卡片标题：`titleMedium` 不变
- 桌面宽屏下大数字（剩余时间）用 `displaySmall`
- 卡片副标题统一 `bodyMedium`（从 `bodySmall` 提升）

---

## 5. 数据流与状态

本次改造不涉及状态管理变化。所有共享组件都是纯 StatelessWidget，接收 props 并渲染。

`LayoutBreakpoint` 通过 `MediaQuery.sizeOf(context).width` 在每次 build 重新计算，无状态。`AnimatedBuilder`/`Listenable.merge` 已有的重建机制会自动覆盖。

---

## 6. 错误处理

无新增错误路径。共享组件内部兜底：

- `InfoCard.loading = true` 时强制渲染右上角 spinner
- `SessionCard.session == null` 渲染 `EmptyState`
- `KeyValue(value: '')` 渲染 `-`

---

## 7. 测试策略

### 7.1 单元测试

- `LayoutContext` 断点判定（给定 width 返回正确枚举）
- `KeyValue` 在 compact/medium/expanded 下 key 列宽正确
- `StatTile` 在不同断点下 value 字号正确

### 7.2 Widget 测试

- `SessionCard` 在 4 种状态组合下渲染正确（loading / error / empty / data）
- `InfoCard` 的 trailing 和 loading 标志位正确显示
- `StatusBadge` 4 个 variant 颜色走 colorScheme

### 7.3 视觉回归

由于无法跑 golden test，本轮不引入视觉回归测试。手动验证清单：

1. 手机竖屏（360×640 模拟）下每个页面与改造前视觉一致（除 padding 微调）
2. 桌面窄屏（1024×768）下分栏正确
3. 桌面宽屏（1920×1080）下内容居中且左右分栏
4. 深色 / 浅色主题下颜色替换正确
5. Material 3 / MIUI X 两套主题下都通过

---

## 8. 迁移步骤（实施计划待办）

1. 新增 `lib/core/layout.dart`（断点常量 + extension）
2. 新增 `lib/widgets/info_card.dart`
3. 新增 `lib/widgets/key_value.dart`
4. 新增 `lib/widgets/status_badge.dart`
5. 新增 `lib/widgets/stat_tile.dart`
6. 新增 `lib/widgets/session_card.dart`
7. 新增 `lib/widgets/responsive_page.dart`（TwoColumn + ResponsiveScaffold helper）
8. 改造 `lib/pages/home_shell.dart`（居中 + AnimatedSwitcher）
9. 改造 `lib/pages/status_page.dart`（2×2 + 组件替换）
10. 改造 `lib/pages/extend_page.dart`（TwoColumn + 组件替换 + 日志修复）
11. 改造 `lib/pages/seats_page.dart`（Grid + 组件替换）
12. 改造 `lib/pages/analysis_page.dart`（StatTile + 分栏）
13. 改造 `lib/pages/settings_page.dart`（分栏 + 组件替换）
14. 改造 `lib/pages/seat_detail_page.dart`（组件替换）
15. `flutter analyze` + `flutter test` 通过

---

## 9. 风险与权衡

- **响应式重构破坏现有视觉**：通过保留手机端原有尺寸与断点（只新增 expanded 分支）降低风险
- **共享组件抽象过度**：只抽 6 个高复用组件，且每个组件不超过 100 行，避免抽象膨胀
- **Grid 性能**：桌面 2×2 Grid 卡片数 ≤ 4，无性能问题
- **切页动画升级可能与现有 `IndexedStack` 行为冲突**：保留 IndexedStack 保活，只在切换层加 AnimatedSwitcher

---

## 10. 不在本轮范围

- 业务逻辑（state/extend_engine.dart、core/api.dart）
- 主题色板（theme/app_theme.dart）— 不动 Material 3 / MIUI X 主色
- BackgroundSettingsPage、TokenPage、ScanPage — 功能专属页
- release 工作流 / CI / pubspec.yaml
- 新增 i18n / l10n
- 无障碍深度优化（颜色对比度、屏幕阅读器）— 仅跟随组件替换自动收益