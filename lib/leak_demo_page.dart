// 本文件包含"故意写错"的反面示例，不对部分 lint 规则进行强制检查。
// 具体哪些地方是故意写错的，已在代码注释中说明。
// ignore_for_file: use_build_context_synchronously, discarded_futures, cancel_subscriptions, close_sinks

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'utils/auto_dispose_mixin.dart';
import 'utils/leak_detector.dart';

/// 内存泄漏 / 非泄漏 对比示例
///
/// 演示 4 个高频泄漏场景，每个场景都提供"❌ 错误"和"✅ 正确"两个子页面。
/// 你可以反复进入和退出它们，用 DevTools Memory 面板观察实例数是否变化。
class LeakDemoPage extends StatelessWidget {
  const LeakDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('内存泄漏对比示例'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(context, '场景 1：Timer 未取消',
              goodPage: const _TimerGoodPage(),
              badPage: const _TimerBadPage()),
          _section(context, '场景 2：Stream 订阅未取消',
              goodPage: const _StreamGoodPage(),
              badPage: const _StreamBadPage()),
          _section(context, '场景 3：Controller 未 dispose',
              goodPage: const _ControllerGoodPage(),
              badPage: const _ControllerBadPage()),
          _section(context, '场景 4：await 后直接用 context',
              goodPage: const _ContextGoodPage(),
              badPage: const _ContextBadPage()),
          const SizedBox(height: 16),
          Card(
            color: Colors.amber[50],
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🔍 如何验证泄漏？',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('1) 运行：flutter run --profile\n'
                      '2) 打开 DevTools Memory 面板\n'
                      '3) 进入"❌ 错误示例"页，然后返回\n'
                      '4) 点 GC 按钮 → Class Filter 搜 "_TimerBadPage" / "_StreamBadPage"\n'
                      '5) 发现实例数没降 = 泄漏了；对比"✅ 正确示例"实例数会归零'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title, {
    required Widget goodPage,
    required Widget badPage,
  }) {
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
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.red[400]),
                    icon: const Icon(Icons.bug_report, size: 18),
                    label: const Text('❌ 错误示例'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => badPage),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.green[600]),
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('✅ 正确示例'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => goodPage),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 场景 1：Timer
// =============================================================================

/// ❌ 错误：Timer 永不取消，页面关了还在跑
class _TimerBadPage extends StatefulWidget {
  const _TimerBadPage();

  @override
  State<_TimerBadPage> createState() => _TimerBadPageState();
}

class _TimerBadPageState extends State<_TimerBadPage> {
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_TimerBadPage');
    // ❌ 这个 Timer 没有 cancel()，也没保存引用
    Timer.periodic(const Duration(seconds: 1), (t) {
      _tick++;
      // 即便页面被 pop，这个 Timer 还会持续执行
      // 它的闭包捕获了 this（State 对象），导致整个 State + Widget 不能被 GC
      if (kDebugMode) debugPrint('[BAD Timer] tick=$_tick (Widget 可能已销毁!)');
      if (mounted) setState(() {});
    });
  }

  // ❌ 没有 dispose

  @override
  Widget build(BuildContext context) =>
      _scaffold('❌ Timer 泄漏', '$_tick', '关了页面看控制台还在打印 tick');
}

/// ✅ 正确：用 AutoDisposeMixin，Timer 自动取消
class _TimerGoodPage extends StatefulWidget {
  const _TimerGoodPage();

  @override
  State<_TimerGoodPage> createState() => _TimerGoodPageState();
}

class _TimerGoodPageState extends State<_TimerGoodPage>
    with AutoDisposeMixin {
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_TimerGoodPage');
    bindTimer(Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _tick++);
    }));
  }

  @override
  Widget build(BuildContext context) =>
      _scaffold('✅ Timer 已托管', '$_tick', '关闭后 Timer 立即停止');
}

// =============================================================================
// 场景 2：StreamSubscription
// =============================================================================

/// ❌ 错误：订阅未取消
class _StreamBadPage extends StatefulWidget {
  const _StreamBadPage();

  @override
  State<_StreamBadPage> createState() => _StreamBadPageState();
}

class _StreamBadPageState extends State<_StreamBadPage> {
  int _count = 0;

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_StreamBadPage');
    // ❌ listen 返回的 StreamSubscription 没保存，也没 cancel
    Stream<int>.periodic(const Duration(milliseconds: 500), (i) => i)
        .listen((e) {
      _count++;
      if (kDebugMode) debugPrint('[BAD Stream] event=$e (Widget 可能已销毁!)');
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) =>
      _scaffold('❌ Stream 泄漏', '$_count', '关闭后事件还在持续');
}

/// ✅ 正确：用 bindSubscription 自动 cancel
class _StreamGoodPage extends StatefulWidget {
  const _StreamGoodPage();

  @override
  State<_StreamGoodPage> createState() => _StreamGoodPageState();
}

class _StreamGoodPageState extends State<_StreamGoodPage>
    with AutoDisposeMixin {
  int _count = 0;

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_StreamGoodPage');
    bindSubscription(
      Stream<int>.periodic(const Duration(milliseconds: 500), (i) => i)
          .listen((_) {
        if (!mounted) return;
        setState(() => _count++);
      }),
    );
  }

  @override
  Widget build(BuildContext context) =>
      _scaffold('✅ Stream 已托管', '$_count', '关闭即取消订阅');
}

// =============================================================================
// 场景 3：TextEditingController
// =============================================================================

/// ❌ 错误：Controller 未 dispose
class _ControllerBadPage extends StatefulWidget {
  const _ControllerBadPage();

  @override
  State<_ControllerBadPage> createState() => _ControllerBadPageState();
}

class _ControllerBadPageState extends State<_ControllerBadPage> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_ControllerBadPage');
  }

  // ❌ 没有 dispose

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('❌ Controller 泄漏')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _ctrl,
          decoration:
              const InputDecoration(labelText: '随便输点东西，然后返回'),
        ),
      ),
    );
  }
}

/// ✅ 正确：bindController 自动 dispose
class _ControllerGoodPage extends StatefulWidget {
  const _ControllerGoodPage();

  @override
  State<_ControllerGoodPage> createState() => _ControllerGoodPageState();
}

class _ControllerGoodPageState extends State<_ControllerGoodPage>
    with AutoDisposeMixin {
  late final TextEditingController _ctrl =
      bindController(TextEditingController());

  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_ControllerGoodPage');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('✅ Controller 已托管')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _ctrl,
          decoration:
              const InputDecoration(labelText: '输入并返回，Controller 会被释放'),
        ),
      ),
    );
  }
}

// =============================================================================
// 场景 4：await 之后直接使用 context
// =============================================================================

class _ContextBadPage extends StatefulWidget {
  const _ContextBadPage();

  @override
  State<_ContextBadPage> createState() => _ContextBadPageState();
}

class _ContextBadPageState extends State<_ContextBadPage> {
  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_ContextBadPage');
    // ❌ 延迟任务里用 context，但没 mounted 检查
    _badAsync();
  }

  Future<void> _badAsync() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    // ❌ 如果用户 3 秒内已经 pop 了，这里 context 已失效
    // lint: use_build_context_synchronously 会报警
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('3 秒到了（可能 crash）')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('❌ context 泄漏/crash')),
        body: const Center(child: Text('3 秒内关闭我，观察日志')),
      );
}

class _ContextGoodPage extends StatefulWidget {
  const _ContextGoodPage();

  @override
  State<_ContextGoodPage> createState() => _ContextGoodPageState();
}

class _ContextGoodPageState extends State<_ContextGoodPage> {
  @override
  void initState() {
    super.initState();
    LeakDetector.trackCreate('_ContextGoodPage');
    _goodAsync();
  }

  Future<void> _goodAsync() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!mounted) return; // 🔑 关键守卫
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('3 秒到了（安全触发）')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('✅ context 安全守卫')),
        body: const Center(child: Text('3 秒内关闭也不会 crash')),
      );
}

// =============================================================================
// 通用 Scaffold 辅助
// =============================================================================

Widget _scaffold(String title, String value, String hint) {
  return Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 48, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(hint, textAlign: TextAlign.center),
          ),
        ],
      ),
    ),
  );
}
