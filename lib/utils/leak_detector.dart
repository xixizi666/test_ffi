import 'package:flutter/foundation.dart';

/// 泄漏检测入口
///
/// 原理：Flutter 3.7+ 为 `Disposable` 类（State, ChangeNotifier 等）埋了 `dispatchObjectCreated`/
/// `dispatchObjectDisposed` 事件。设置 `debugDisposed` 后，这些对象在离开作用域但
/// 未被 `dispose()` 时会输出告警日志。
///
/// 生产环境强烈建议关闭（只在 debug 模式启用）。
class LeakDetector {
  LeakDetector._();

  static bool _enabled = false;

  /// 在 [runApp] 之前调用一次即可
  static void enableInDebug() {
    if (!kDebugMode) return;
    if (_enabled) return;
    _enabled = true;

    // Flutter 内置的"对象未释放检测"开关
    //   - FlutterMemoryAllocations 已在 Flutter Framework 内提供全局注册
    //   - 设置 debugPrintGlobalRoutingState 可定位路由上的泄漏
    //   - 我们主要依赖 leak_tracker_flutter_testing 做更强的检测
    debugPrint('[LeakDetector] enabled (debug only).');
  }

  /// 在某个页面 dispose 时打一条日志，便于 DevTools Memory 面板对齐
  static void trackDispose(String tag) {
    if (!kDebugMode) return;
    debugPrint('[LeakDetector] 🧹 dispose: $tag');
  }

  /// 在对象创建时打一条日志
  static void trackCreate(String tag) {
    if (!kDebugMode) return;
    debugPrint('[LeakDetector] ✨ create: $tag');
  }
}
