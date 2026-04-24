import 'package:flutter/material.dart';

import 'leak_demo_page.dart';
import 'native_bridge.dart';
import 'utils/auto_dispose_mixin.dart';
import 'utils/leak_detector.dart';

/// FFI 功能演示页：调用 native_add / native_fibonacci / native_reverse_string / native_version
class FfiDemoPage extends StatefulWidget {
  const FfiDemoPage({super.key});

  @override
  State<FfiDemoPage> createState() => _FfiDemoPageState();
}

class _FfiDemoPageState extends State<FfiDemoPage> with AutoDisposeMixin {
  // 用 bindController 后，所有 Controller 都会在 dispose 时自动释放
  late final TextEditingController _aCtrl =
      bindController(TextEditingController(text: '3'));
  late final TextEditingController _bCtrl =
      bindController(TextEditingController(text: '4'));
  late final TextEditingController _fibCtrl =
      bindController(TextEditingController(text: '35'));
  late final TextEditingController _strCtrl =
      bindController(TextEditingController(text: 'Hello FFI'));

  String _addResult = '';
  String _fibResult = '';
  String _strResult = '';
  String _version = '';
  bool _fibLoading = false;

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('FfiDemoPage');
    _version = NativeBridge.instance.version();
  }

  // 注意：这里不再需要手动写 dispose 来释放 Controller，AutoDisposeMixin 已处理
  // AutoDisposeMixin 的 dispose 会在 super.dispose() 之前自动执行所有 bound 资源

  void _doAdd() {
    final a = int.tryParse(_aCtrl.text) ?? 0;
    final b = int.tryParse(_bCtrl.text) ?? 0;
    final r = NativeBridge.instance.add(a, b);
    setState(() => _addResult = '$a + $b = $r');
  }

  Future<void> _doFibAsync() async {
    final n = int.tryParse(_fibCtrl.text) ?? 30;
    setState(() {
      _fibLoading = true;
      _fibResult = '计算中...';
    });
    final sw = Stopwatch()..start();
    final r = await NativeBridge.fibonacciAsync(n);
    sw.stop();
    if (!mounted) return; // 🔑 await 后必须检查 mounted
    setState(() {
      _fibLoading = false;
      _fibResult = 'fibonacci($n) = $r   (耗时 ${sw.elapsedMilliseconds} ms)';
    });
  }

  void _doReverse() {
    final input = _strCtrl.text;
    final r = NativeBridge.instance.reverseString(input);
    setState(() => _strResult = r);
  }

  void _doStressReverse() {
    // 压测 10000 次：如果 FFI 内存管理正确，DevTools Memory 面板不应持续上涨
    final sw = Stopwatch()..start();
    NativeBridge.instance.stressReverse('Hello FFI Memory Test', 10000);
    sw.stop();
    setState(() {
      _strResult = '✅ 压测 10000 次完成，耗时 ${sw.elapsedMilliseconds}ms\n'
          '（去 DevTools Memory 面板观察，内存应保持稳定）';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Flutter FFI Demo'),
        actions: [
          IconButton(
            tooltip: '内存泄漏示例',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LeakDemoPage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Native Lib Version: $_version')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            _buildCard(
              title: '1. native_add(a, b) —— 基础数值类型',
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _aCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'a'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _bCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'b'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton(
                    onPressed: _doAdd, child: const Text('调用 native_add')),
                if (_addResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('结果: $_addResult'),
                ],
              ],
            ),

            _buildCard(
              title: '2. fibonacci(n) —— 耗时运算（Isolate 异步）',
              children: [
                TextField(
                  controller: _fibCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'n（建议 30~40，太大会很慢）'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _fibLoading ? null : _doFibAsync,
                  child: Text(
                      _fibLoading ? '计算中...' : '调用 fibonacci (在 Isolate)'),
                ),
                if (_fibResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('结果: $_fibResult'),
                ],
              ],
            ),

            _buildCard(
              title: '3. reverse_string —— 字符串 + 内存管理（Arena）',
              children: [
                TextField(
                  controller: _strCtrl,
                  decoration: const InputDecoration(labelText: '待反转的字符串'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _doReverse,
                        child: const Text('反转一次'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: _doStressReverse,
                        child: const Text('压测 × 10000'),
                      ),
                    ),
                  ],
                ),
                if (_strResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('结果: $_strResult'),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
      {required String title, required List<Widget> children}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
