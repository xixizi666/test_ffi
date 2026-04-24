import 'dart:ffi';
import 'dart:io' show Platform;
import 'dart:isolate';

import 'package:ffi/ffi.dart';

// =============================================================================
// typedef 区：C 函数签名 & Dart 函数签名（FFI 必须先声明"两个签名"）
// =============================================================================

// int32_t native_add(int32_t a, int32_t b)
typedef _NativeAddC = Int32 Function(Int32 a, Int32 b);
typedef _NativeAddDart = int Function(int a, int b);

// int64_t native_fibonacci(int32_t n)
typedef _NativeFibC = Int64 Function(Int32 n);
typedef _NativeFibDart = int Function(int n);

// char* native_reverse_string(const char*)
typedef _NativeReverseC = Pointer<Utf8> Function(Pointer<Utf8> input);
typedef _NativeReverseDart = Pointer<Utf8> Function(Pointer<Utf8> input);

// void native_free_string(char*)
typedef _NativeFreeC = Void Function(Pointer<Utf8> ptr);
typedef _NativeFreeDart = void Function(Pointer<Utf8> ptr);

// const char* native_version(void)
typedef _NativeVersionC = Pointer<Utf8> Function();
typedef _NativeVersionDart = Pointer<Utf8> Function();

// =============================================================================
// NativeBridge：单例，封装 DynamicLibrary 的查找和函数绑定
// =============================================================================

class NativeBridge {
  NativeBridge._internal();
  static final NativeBridge instance = NativeBridge._internal();

  late final DynamicLibrary _lib = _openLib();

  // 解析所有函数（延迟初始化，首次用到才 lookup）
  late final _NativeAddDart _add =
      _lib.lookup<NativeFunction<_NativeAddC>>('native_add').asFunction();

  late final _NativeFibDart _fib =
      _lib.lookup<NativeFunction<_NativeFibC>>('native_fibonacci').asFunction();

  late final _NativeReverseDart _reverse =
      _lib.lookup<NativeFunction<_NativeReverseC>>('native_reverse_string').asFunction();

  late final _NativeFreeDart _freeString =
      _lib.lookup<NativeFunction<_NativeFreeC>>('native_free_string').asFunction();

  late final _NativeVersionDart _version =
      _lib.lookup<NativeFunction<_NativeVersionC>>('native_version').asFunction();

  /// 打开动态库 / 静态符号
  DynamicLibrary _openLib() {
    if (Platform.isAndroid) {
      // Android: 以 .so 文件形式存在
      return DynamicLibrary.open('libnative_add.so');
    } else if (Platform.isIOS || Platform.isMacOS) {
      // iOS/macOS：C 源码被直接链接到主可执行文件，使用 process()
      return DynamicLibrary.process();
    } else if (Platform.isWindows) {
      return DynamicLibrary.open('native_add.dll');
    } else if (Platform.isLinux) {
      return DynamicLibrary.open('libnative_add.so');
    }
    throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
  }

  // ===========================================================================
  // 公开 API（面向 Flutter UI 层）
  // ===========================================================================

  /// 同步：两数相加
  int add(int a, int b) => _add(a, b);

  /// 同步：斐波那契（n 过大会卡主线程，建议用 fibonacciAsync）
  int fibonacci(int n) => _fib(n);

  /// 异步：在 Isolate 中执行耗时的 fibonacci，避免阻塞 UI
  static Future<int> fibonacciAsync(int n) async {
    return Isolate.run(() => NativeBridge.instance._fib(n));
  }

  /// 字符串反转（使用 Arena 自动释放 Dart 侧分配的内存）
  ///
  /// 对比：
  ///   - 旧写法：try-finally 嵌套 2 层，容易忘记 free
  ///   - Arena：作用域结束自动释放所有 Dart 侧分配，仅需手动处理 C 侧返回值
  String reverseString(String input) {
    return using((Arena arena) {
      // Arena 管理 Dart 侧分配：作用域结束自动 free
      final inputPtr = input.toNativeUtf8(allocator: arena);

      // 调 C 函数：返回的指针是 C 侧 malloc 的，Arena 管不到，必须手动调 C 的 free
      final resultPtr = _reverse(inputPtr);
      if (resultPtr == nullptr) return '';
      try {
        return resultPtr.toDartString();
      } finally {
        _freeString(resultPtr);
      }
    });
  }

  /// 压测：反复调用 reverseString N 次，用于在 DevTools 观察内存是否稳定
  ///
  /// 正确实现下，调用 10000 次后内存不会持续增长（因为 Arena + _freeString 都配对了）
  int stressReverse(String input, int times) {
    for (int i = 0; i < times; i++) {
      reverseString(input);
    }
    return times;
  }

  /// 版本号（C 端是静态常量字符串，不需要 free）
  String version() => _version().toDartString();
}
