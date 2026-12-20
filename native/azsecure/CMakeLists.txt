# Yalnız masaüstü (Linux) sınama derlemesi içindir. iOS derlemesi build_ios.sh + SConstruct ile yapılır.
cmake_minimum_required(VERSION 3.17)
project(azsecure LANGUAGES CXX)
set(GODOTCPP_CUSTOM_API_FILE "" CACHE FILEPATH "")
add_subdirectory(${GODOT_CPP_DIR} godot-cpp)
add_library(azsecure SHARED src/az_secure.cpp src/az_monetize.cpp src/register_types.cpp src/backend_stub.cpp src/monetize_stub.cpp)
target_link_libraries(azsecure PRIVATE godot-cpp)
set_target_properties(azsecure PROPERTIES CXX_STANDARD 17 CXX_VISIBILITY_PRESET hidden PREFIX "lib" OUTPUT_NAME "azsecure.linux")
