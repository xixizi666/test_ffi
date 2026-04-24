# test_ffi

Flutter **FFI**（Dart ↔ C）+ **MethodChannel**（Dart ↔ Kotlin/Swift）+ **防内存泄漏工程化**综合学习示例。

---

## ✨ 本项目演示了什么

| 模块 | 技术 | 代码位置 |
|---|---|---|
| 调用原生 C 代码 | `dart:ffi` | `lib/native_bridge.dart` + `native/native_add.c` |
| 纯计算 / 字符串 / 内存管理 | FFI + `package:ffi` 的 `Arena` | `native_bridge.dart` |
| 耗时运算异步化 | `Isolate.run` | `fibonacciAsync` |
| 内存泄漏对比实验室 | 反例 vs 正例 4 组 | `lib/leak_demo_page.dart` |
| 资源自动释放 | `AutoDisposeMixin` | `lib/utils/auto_dispose_mixin.dart` |
| 严格 lint 静态防御 | `analysis_options.yaml` | 根目录 |

---

## 🚀 快速开始

```bash
# 拉代码
git clone https://github.com/xixizi666/test_ffi.git
cd test_ffi

# 安装依赖
flutter pub get

# Android 运行
flutter run -d <android_device_id>

# iOS 运行（免费 Apple ID 用 Release 模式绕开 JIT 限制）
cd ios && pod install && cd ..
flutter run --release -d <ios_device_id>
```

---

## 📁 目录结构

```
test_ffi/
├── native/
│   └── native_add.c                   ← C 源码：5 个导出函数
├── android/app/src/main/cpp/
│   └── CMakeLists.txt                 ← Android CMake 构建脚本
├── ios/Runner.xcodeproj/
│   └── project.pbxproj                ← iOS 已把 native_add.c 加入 Runner target
└── lib/
    ├── main.dart
    ├── ffi_demo_page.dart             ← FFI 演示 UI
    ├── leak_demo_page.dart            ← 内存泄漏对比实验
    ├── native_bridge.dart             ← Dart ↔ C FFI 绑定层
    └── utils/
        ├── auto_dispose_mixin.dart    ← 一行托管 Controller/Timer/Subscription
        └── leak_detector.dart         ← debug 日志埋点
```

---

## 🧪 FFI 功能一览

| C 函数 | Dart API | 学习点 |
|---|---|---|
| `native_add(a, b)` | `NativeBridge.instance.add` | 基础数值类型 |
| `native_fibonacci(n)` | `NativeBridge.fibonacciAsync` | 耗时运算 + Isolate |
| `native_reverse_string(s)` | `NativeBridge.instance.reverseString` | 字符串 + Arena 自动释放 |
| `native_free_string(p)` | 内部自动调用 | C 侧 malloc 的内存所有权 |
| `native_version()` | `NativeBridge.instance.version` | 常量字符串不 free |

---

## 🛡️ 防内存泄漏的 4 层防御

1. **lint 拦截**：`analysis_options.yaml` 把 `close_sinks` / `cancel_subscriptions` 提升为 error
2. **Mixin 工程化**：`AutoDisposeMixin` 的 `bindController` / `bindSubscription` / `bindTimer` / `bindListener`
3. **运行时追踪**：`LeakDetector` 在 debug 模式下打印 create/dispose 日志
4. **可视化验证**：`LeakDemoPage` 提供 4 组反例/正例页面，配合 DevTools Memory 面板实证

### 如何动手验证泄漏

```bash
flutter run --profile
# 打开控制台输出的 DevTools URL → Memory 面板
```

1. 进入 App 右上角 🐛 图标 → "内存泄漏对比示例"
2. 反复进入"❌ 错误示例" 3 次，然后返回
3. 点 GC → Class Filter 搜 `_TimerBadPageState` 等 → 实例数 **不归零 = 泄漏**
4. 对比"✅ 正确示例"→ 实例数归零 = 已释放

---

## 🔬 FFI 类型映射速查

| C 类型 | Dart FFI 类型 | Dart 侧类型 |
|---|---|---|
| `int32_t` | `Int32` | `int` |
| `int64_t` | `Int64` | `int` |
| `float` | `Float` | `double` |
| `double` | `Double` | `double` |
| `char*` | `Pointer<Utf8>` | `Pointer<Utf8>` |
| `T*` | `Pointer<T>` | `Pointer<T>` |
| 结构体 | 继承 `Struct` | 类对象 |

---

## 📝 License

MIT
