cmake_minimum_required(VERSION 3.10)

# 明确只启用 C 语言，避免 CMake 去探测 C++ 编译器导致 ABI 检测失败
project(native_add LANGUAGES C)

# native_add.c 位于项目根目录的 native/ 下
# 层级：<proj>/android/app/src/main/cpp/CMakeLists.txt
#              ^    ^   ^   ^    ^
# 退 5 层到达 <proj>，再进入 native
set(NATIVE_SRC "${CMAKE_CURRENT_SOURCE_DIR}/../../../../../native/native_add.c")

add_library(native_add SHARED "${NATIVE_SRC}")

set_target_properties(native_add PROPERTIES
    C_STANDARD 11
    POSITION_INDEPENDENT_CODE ON
)

# 不链接 log 库也可以，这里留空即可
