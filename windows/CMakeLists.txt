cmake_minimum_required(VERSION 3.21)
project(KagewerkPal VERSION 1.0.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Widgets Network Svg)

qt_add_executable(KagewerkPal WIN32 src/main.cpp src/Overlay.cpp src/Overlay.h src/Senses.cpp src/Senses.h)
target_compile_definitions(KagewerkPal PRIVATE PAL_VERSION="${PROJECT_VERSION}")
target_link_libraries(KagewerkPal PRIVATE Qt6::Quick Qt6::Widgets Qt6::Network Qt6::Svg)

if(WIN32)
    target_sources(KagewerkPal PRIVATE src/Senses_win.cpp assets/app.rc)
    target_compile_definitions(KagewerkPal PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN _WIN32_WINNT=0x0A00)
    target_compile_options(KagewerkPal PRIVATE /utf-8 /EHsc)
    target_link_libraries(KagewerkPal PRIVATE dwmapi user32 shell32 wtsapi32 windowsapp)
else()
    target_sources(KagewerkPal PRIVATE src/Senses_stub.cpp)     # only to try her behaviour on Linux
endif()

# her body, moves, outfits and lines are the same files the Linux version uses
qt_add_resources(KagewerkPal "pal" PREFIX "/pal" BASE "../pal" FILES
    ../pal/Girl.qml ../pal/Joint.qml ../pal/Part.qml ../pal/Tails.qml ../pal/Looks.js ../pal/Moves.js ../pal/Palettes.js ../pal/Lines.js)
qt_add_resources(KagewerkPal "main" PREFIX "/pal" BASE "qml" FILES qml/Main.qml)
qt_add_resources(KagewerkPal "assets" PREFIX "/pal" BASE "assets" FILES assets/SpaceGrotesk.ttf assets/icon.png)
