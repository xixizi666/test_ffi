import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// AutoDisposeMixin
///
/// 用来简化 State 里"生命周期类对象"的释放：把所有 dispose 动作注册进来，
/// widget 销毁时自动倒序执行，避免遗漏导致的内存泄漏。
///
/// 使用示例：
/// ```
/// class _MyPageState extends State<MyPage> with AutoDisposeMixin {
///   late final _ctrl = bindController(TextEditingController());
///   late final StreamSubscription _sub;
///
///   @override
///   void initState() {
///     super.initState();
///     _sub = bindSubscription(stream.listen(_onEvent));
///     bindTimer(Timer.periodic(const Duration(seconds: 1), _tick));
///   }
///   // 不用写 dispose！
/// }
/// ```
mixin AutoDisposeMixin<T extends StatefulWidget> on State<T> {
  final List<void Function()> _disposers = <void Function()>[];

  /// 注册一个自定义的 dispose 回调
  void addDisposer(void Function() disposer) {
    _disposers.add(disposer);
  }

  /// 注册一个 Listenable（Controller/ChangeNotifier/ValueNotifier 等），自动 .dispose()
  /// 注意：Listenable 本身没有 dispose，这里我们接收的是 ChangeNotifier 及其子类
  C bindController<C extends ChangeNotifier>(C controller) {
    addDisposer(controller.dispose);
    return controller;
  }

  /// 注册 StreamSubscription，自动 cancel
  StreamSubscription<E> bindSubscription<E>(StreamSubscription<E> sub) {
    addDisposer(() => sub.cancel());
    return sub;
  }

  /// 注册 Timer，自动 cancel
  Timer bindTimer(Timer timer) {
    addDisposer(timer.cancel);
    return timer;
  }

  /// 在 Listenable 上绑定 listener，并在 dispose 时自动移除
  void bindListener(Listenable listenable, VoidCallback listener) {
    listenable.addListener(listener);
    addDisposer(() => listenable.removeListener(listener));
  }

  @override
  void dispose() {
    // 倒序执行，保证"后注册先释放"（类似栈）
    for (final disposer in _disposers.reversed) {
      try {
        disposer();
      } catch (e, s) {
        if (kDebugMode) {
          debugPrint('[AutoDispose] disposer threw: $e\n$s');
        }
      }
    }
    _disposers.clear();
    super.dispose();
  }
}
