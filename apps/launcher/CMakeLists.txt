cmake_minimum_required(VERSION 3.21)
project(lunaria-app LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Gui Qml Quick QuickControls2)

add_executable(lunaria-app main.cpp)
target_link_libraries(lunaria-app PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)

install(TARGETS lunaria-app RUNTIME DESTINATION bin)
