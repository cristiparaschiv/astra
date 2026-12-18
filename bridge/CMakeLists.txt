# Astra.Bridge — small C++ QML module for what QML/Quickshell can't do (ARCHITECTURE §3.4):
# Plasma shell D-Bus compatibility (OSD, Meta key), KWin control, generic D-Bus access.
# Public Qt APIs only.
cmake_minimum_required(VERSION 3.21)
project(astra-shell-bridge VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Core DBus Qml)
qt_standard_project_setup(REQUIRES 6.5)

# Single plugin library: the backing target is the plugin.
qt_add_qml_module(astrabridge
    URI Astra.Bridge
    VERSION 1.0
    PLUGIN_TARGET astrabridge
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Astra/Bridge
    SOURCES
        src/shellcompat.h src/shellcompat.cpp
        src/kwin.h src/kwin.cpp
        src/dbus.h src/dbus.cpp
        src/dbusproperty.h src/dbusproperty.cpp
        src/i18n.h src/i18n.cpp
)
target_link_libraries(astrabridge PRIVATE Qt6::Core Qt6::DBus Qt6::Qml)
# qmltyperegistrar includes headers by bare file name
target_include_directories(astrabridge PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_compile_options(astrabridge PRIVATE -Wall -Wextra)

include(GNUInstallDirs)
set(ASTRA_QML_DIR "${CMAKE_INSTALL_LIBDIR}/qt6/qml/Astra/Bridge")
install(TARGETS astrabridge LIBRARY DESTINATION ${ASTRA_QML_DIR})
install(FILES
    ${CMAKE_BINARY_DIR}/qml/Astra/Bridge/qmldir
    ${CMAKE_BINARY_DIR}/qml/Astra/Bridge/astrabridge.qmltypes
    DESTINATION ${ASTRA_QML_DIR})
