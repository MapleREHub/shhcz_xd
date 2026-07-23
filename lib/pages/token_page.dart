import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/utils.dart';

/// 令牌编辑页：直接粘贴 JWT，或粘贴微信 code 调 login-session 兑换。
class TokenPage extends StatefulWidget {
  const TokenPage({super.key, required this.services});

  final AppServices services;

  @override
  State<TokenPage> createState() => _TokenPageState();
}

class _TokenPageState extends State<TokenPage> {
  final _jwtCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  String? _message;
  bool _messageOk = false;

  @override
  void dispose() {
    _jwtCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool ok = false}) {
    setState(() {
      _message = msg;
      _messageOk = ok;
    });
  }

  Future<void> _saveJwt() async {
    final raw = _jwtCtrl.text.trim();
    if (raw.isEmpty) {
      _toast('请先粘贴 JWT');
      return;
    }
    final exp = jwtExp(raw);
    if (exp == null) {
      _toast('无法解析该 JWT，请检查是否完整');
      return;
    }
    await widget.services.tokenStore.saveToken(token: raw);
    _toast('已保存，有效期至 ${formatDateTime(DateTime.fromMillisecondsSinceEpoch(exp * 1000))}',
        ok: true);
    _jwtCtrl.clear();
  }

  Future<void> _exchangeCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      _toast('请先粘贴微信 code');
      return;
    }
    final dac = widget.services.seatStore.current?.dac ?? '';
    if (dac.isEmpty) {
      _toast('当前没有可用座椅，无法兑换');
      return;
    }
    setState(() => _busy = true);
    try {
      final session = await widget.services.api
          .loginWithCode(code: code, dac: dac);
      await widget.services.tokenStore.saveToken(
        token: session.accessToken,
        openId: session.openId,
        unionId: session.unionId,
      );
      _toast('兑换成功，令牌已保存', ok: true);
      _codeCtrl.clear();
    } on ApiException catch (e) {
      _toast('兑换失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = widget.services.tokenStore;
    return Scaffold(
      appBar: AppBar(title: const Text('令牌')),
      body: AnimatedBuilder(
        animation: Listenable.merge([token, widget.services.seatStore]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('当前状态',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        !token.hasToken
                            ? '未填写令牌'
                            : token.isValid
                                ? '令牌有效，剩余 ${formatRemaining(token.remainingSeconds)}'
                                : '令牌已过期',
                        style: TextStyle(
                          color: token.isValid ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (token.openId != null && token.openId!.isNotEmpty)
                        Text('openId：${token.openId}',
                            style: Theme.of(context).textTheme.bodySmall),
                      if (token.hasToken) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => token.clear(),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('清除令牌'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('直接粘贴 JWT',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _jwtCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'eyJhbGciOi...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _busy ? null : _saveJwt,
                        child: const Text('保存令牌'),
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('微信 code 兑换',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        '将使用当前座椅（${widget.services.seatStore.current?.name ?? "-"}）的 dac 兑换。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _codeCtrl,
                        decoration: const InputDecoration(
                          labelText: '微信 OAuth code',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy ? null : _exchangeCode,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.currency_exchange),
                        label: const Text('兑换令牌'),
                      ),
                    ],
                  ),
                ),
              ),
              if (_message != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          _messageOk ? Icons.check_circle : Icons.error,
                          color: _messageOk ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_message!)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
