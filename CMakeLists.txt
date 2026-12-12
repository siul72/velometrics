# ============================================================================
# Qt Licensing Notes
# ============================================================================
#
# This project currently uses:
#
#   - QtCore
#   - QtNetwork
#   - QtDBus
#
# These modules are available under the Qt Commercial License,
# LGPLv3 and GPLv3 licensing options. They may be used in
# proprietary applications provided that the requirements of
# LGPLv3 are fully respected.
#
# Developers adding new Qt modules should verify the licensing
# terms of each module before introducing additional dependencies.
# Some Qt add-on modules are available only under GPL or commercial
# licensing terms and may not be suitable for proprietary products.
#
# When using Qt under LGPLv3, typical obligations include:
#
#   - Dynamic linking to Qt libraries.
#   - Distribution of applicable LGPL notices.
#   - Providing access to the Qt source code used, including any
#     modifications made to Qt itself.
#   - Allowing end users to replace the LGPL Qt libraries with
#     compatible versions.
#
# References:
#   https://doc.qt.io/qt-6/licensing.html
#   https://www.qt.io/development/open-source-lgpl-obligations
#
# ============================================================================

cmake_minimum_required(VERSION 3.24)

file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/debian/changelog" DEBIAN_CHANGELOG_LINE LIMIT_COUNT 1)
string(REGEX MATCH "\\(([0-9]+([.][0-9]+){1,2})[^)]*\\)" DEBIAN_VERSION_MATCH "${DEBIAN_CHANGELOG_LINE}")
set(VELOMETRICS_VERSION "${CMAKE_MATCH_1}")
if(NOT VELOMETRICS_VERSION)
    message(FATAL_ERROR "Could not determine project version from debian/changelog")
endif()
project(velometrics VERSION ${VELOMETRICS_VERSION})

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

enable_testing()
add_subdirectory(tests)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Svg  )
find_package(yaml-cpp REQUIRED)

if(WIN32)
    find_path(FFMPEG_INCLUDE_DIR libavcodec/avcodec.h)
    find_library(AVCODEC_LIBRARY NAMES avcodec libavcodec)
    find_library(AVFORMAT_LIBRARY NAMES avformat libavformat)
    find_library(AVUTIL_LIBRARY NAMES avutil libavutil)
    find_library(SWSCALE_LIBRARY NAMES swscale libswscale)

    if(NOT FFMPEG_INCLUDE_DIR OR NOT AVCODEC_LIBRARY OR NOT AVFORMAT_LIBRARY
       OR NOT AVUTIL_LIBRARY OR NOT SWSCALE_LIBRARY)
        message(FATAL_ERROR "FFmpeg libraries were not found")
    endif()

    set(FFMPEG_INCLUDE_DIRS "${FFMPEG_INCLUDE_DIR}")
    set(FFMPEG_LIBRARIES
        "${AVCODEC_LIBRARY}" "${AVFORMAT_LIBRARY}"
        "${AVUTIL_LIBRARY}" "${SWSCALE_LIBRARY}")
else()
    find_package(PkgConfig REQUIRED)

    pkg_check_modules(FFMPEG REQUIRED
            libavcodec
            libavformat
            libavutil
            libswscale
    )
endif()

add_executable(velometrics src/velometrics-designer/main.cpp
        src/velometrics-designer/MainWindow.cpp
        src/velometrics-designer/MainWindow.h
        src/velometrics-designer/PropertiesDock/PropertiesDock.cpp
        src/velometrics-designer/PropertiesDock/PropertiesDock.h
        src/velometrics-designer/ElementsDock/ElementsDock.cpp
        src/velometrics-designer/ElementsDock/ElementsDock.h
        src/velometrics-designer/MainToolBar/MainToolBar.cpp
        src/velometrics-designer/MainToolBar/MainToolBar.h
        src/velometrics-designer/Canvas/CanvasWidget.cpp
        src/velometrics-designer/Canvas/CanvasWidget.h
        src/velometrics-designer/Canvas/CanvasScene.cpp
        src/velometrics-designer/Canvas/CanvasScene.h
        src/velometrics-designer/VelometricsMenuBar/VelometricsMenuBar.cpp
        src/velometrics-designer/VelometricsMenuBar/VelometricsMenuBar.h
        src/velometrics-designer/ActionManager/ActionManager.cpp
        src/velometrics-designer/ActionManager/ActionManager.h
        src/velometrics-designer/common/ElementType.h
        src/velometrics-designer/common/ElementType.cpp
        src/velometrics-designer/common/CanvasItem.h
        src/velometrics-designer/Elements/TelemetryWidgetItem.h
        src/velometrics-designer/Elements/TelemetryWidgetItem.cpp
        src/velometrics-designer/common/ElementDefinition.h
        src/velometrics-designer/common/VeloMetricsConfig.h
        src/velometrics-core/Metrics/Telemetry.h
        src/velometrics-core/Activities/TCXLoader.cpp
        src/velometrics-core/Activities/TCXLoader.h
        src/velometrics-core/Metrics/TelemetryTrack.cpp
        src/velometrics-core/Metrics/TelemetryTrack.h
        src/velometrics-core/Metrics/TelemetrySample.cpp
        src/velometrics-core/Metrics/TelemetrySample.h
        src/velometrics-core/VelometricsCore.cpp
        src/velometrics-core/VelometricsCore.h
        src/velometrics-designer/PlayToolBar/PlayToolBar.cpp
        src/velometrics-designer/PlayToolBar/PlayToolBar.h
        src/velometrics-designer/RangeSlider/RangeSlider.cpp
        src/velometrics-designer/RangeSlider/RangeSlider.h
        src/velometrics-core/Rendering/VideoRenderService.cpp
        src/velometrics-core/Rendering/VideoRenderService.h
        src/velometrics-designer/TemplateManagement/TemplateDialog.cpp
        src/velometrics-designer/TemplateManagement/TemplateDialog.h
        src/velometrics-core/Templates/CanvasTemplateManager.cpp
        src/velometrics-core/Templates/CanvasTemplateManager.h
        src/velometrics-core/Templates/ThemeTemplateManager.cpp
        src/velometrics-core/Templates/ThemeTemplateManager.h
        src/velometrics-core/Activities/GpxLoader.cpp
        src/velometrics-core/Activities/GpxLoader.h
        src/velometrics-core/Rendering/RenderCanvasScene.cpp
        src/velometrics-core/Rendering/RenderCanvasScene.h)

target_compile_definitions(velometrics PRIVATE VELOMETRICS_VERSION="${PROJECT_VERSION}")

if(WIN32)
    target_sources(velometrics PRIVATE resources/velometrics.rc)
endif()

target_link_libraries(velometrics PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Svg   yaml-cpp
        ${AVCODEC_LIBRARIES} ${AVFORMAT_LIBRARIES} ${AVUTIL_LIBRARIES} ${SWSCALE_LIBRARIES} )

install(TARGETS velometrics RUNTIME DESTINATION bin)
install(FILES resources/velometrics-config.yaml DESTINATION share/velometrics)


target_include_directories(
        velometrics PRIVATE
        ${FFMPEG_INCLUDE_DIRS}
)

target_link_libraries(
        velometrics PRIVATE
        ${FFMPEG_LIBRARIES}
)


file(GLOB_RECURSE TEMPLATE_FILES
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/templates/*.svg"
)

qt_add_resources(velometrics
        "template_icons"
        PREFIX "/templates"
        BASE ${CMAKE_CURRENT_SOURCE_DIR}/resources/templates
        FILES ${TEMPLATE_FILES}
)

qt_add_resources(velometrics
        "app_icon"
        PREFIX "/icons"
        BASE ${CMAKE_CURRENT_SOURCE_DIR}/resources/icons
        FILES
            ${CMAKE_CURRENT_SOURCE_DIR}/resources/icons/velometrics.svg
            ${CMAKE_CURRENT_SOURCE_DIR}/resources/icons/velometrics.png
            ${CMAKE_CURRENT_SOURCE_DIR}/resources/icons/buy-me-a-coffee.png
)

install(FILES resources/icons/velometrics.svg
        DESTINATION share/icons/hicolor/scalable/apps
        RENAME velometrics.svg)
install(FILES resources/icons/velometrics.png
        DESTINATION share/icons/hicolor/512x512/apps
        RENAME velometrics.png)
install(FILES resources/velometrics.desktop
        DESTINATION share/applications)