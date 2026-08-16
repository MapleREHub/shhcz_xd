import 'package:flutter/material.dart';

import '../app_services.dart';
import '../widgets/responsive_helpers.dart';
import 'analysis_page.dart';
import 'extend_page.dart';
import 'seats_page.dart';
import 'settings_page.dart';
import 'status_page.dart';
import 'token_page.dart';

/// 主框架：手机端 NavigationBar，桌面/宽屏 NavigationRail，响应式切换。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _destinations = [
    (Icons.bolt_outlined, Icons.bolt, '状态'),
    (Icons.autorenew_outlined, Icons.autorenew, '续电'),
    (Icons.event_seat_outlined, Icons.event_seat, '座椅'),
    (Icons.insights_outlined, Icons.insights, '分析'),
    (Icons.settings_outlined, Icons.settings, '设置'),
  ];

  @override
  void initState() {
    super.initState();
    // token 过期/缺失时启动后弹窗提示去填写
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!widget.services.tokenStore.isValid) {
        _showTokenDialog();
      }
    });
  }

  void _showTokenDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.key_off_outlined),
        title: const Text('令牌已过期或未填写'),
        content: const Text('需要先填写有效的访问令牌才能续电。是否现在去填写？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('稍后'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TokenPage(services: widget.services),
              ));
            },
            child: const Text('去填写'),
          ),
        ],
      ),
    );
  }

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

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    final pages = [
      StatusPage(services: s),
      ExtendPage(services: s),
      SeatsPage(services: s),
      AnalysisPage(services: s),
      SettingsPage(services: s),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        if (wide) {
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
        }
        return Scaffold(
          body: ResponsivePageBody(child: _body(pages)),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              for (final d in _destinations)
                NavigationDestination(
                  icon: Icon(d.$1),
                  selectedIcon: Icon(d.$2),
                  label: d.$3,
                ),
            ],
          ),
        );
      },
    );
  }
}
