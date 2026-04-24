// 原生 C 代码，所有导出函数必须加 FFI_EXPORT 以便 Dart 侧能动态查找到符号。
// 构建后会被编译为:
//   - Android: libnative_add.so
//   - iOS/macOS: 作为 Runner target 的源码一起静态链接到 App
//   - Windows:  native_add.dll
//   - Linux:    libnative_add.so

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#if defined(_WIN32) || defined(_WIN64)
  #define FFI_EXPORT __declspec(dllexport)
#else
  #define FFI_EXPORT __attribute__((visibility("default"))) __attribute__((used))
#endif

/// 两数相加：最基础的 FFI 调用示例
FFI_EXPORT int32_t native_add(int32_t a, int32_t b) {
    return a + b;
}

/// 计算第 n 项斐波那契数。
/// 用递归实现，n 较大时计算耗时，便于演示"FFI + Isolate"异步调用。
FFI_EXPORT int64_t native_fibonacci(int32_t n) {
    if (n < 2) return n;
    return native_fibonacci(n - 1) + native_fibonacci(n - 2);
}

/// 反转 C 字符串：返回值是 malloc 出来的，调用方必须调用 native_free_string 释放。
FFI_EXPORT char* native_reverse_string(const char* input) {
    if (input == NULL) return NULL;
    size_t len = strlen(input);
    char* out = (char*)malloc(len + 1);
    if (out == NULL) return NULL;
    for (size_t i = 0; i < len; i++) {
        out[i] = input[len - 1 - i];
    }
    out[len] = '\0';
    return out;
}

/// 释放 native_reverse_string 返回的指针
FFI_EXPORT void native_free_string(char* ptr) {
    if (ptr != NULL) free(ptr);
}

/// 返回一个静态常量字符串（Dart 侧不需要 free）
FFI_EXPORT const char* native_version(void) {
    return "test_ffi native lib v1.0.0";
}
