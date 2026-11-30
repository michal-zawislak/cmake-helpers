include_guard(GLOBAL)

include(GenerateExportHeader)
include("${CMAKE_CURRENT_LIST_DIR}/CompilerOptions.cmake")

# mz_add_layer(PREFIX <prefix> LAYER <layer>)
#
# Creates the layer library `<prefix>_<layer>` (alias `<prefix>::<layer>`) and
# applies the policy shared by all layers:
#
#   * mz::compile_options, linked PUBLIC: the layer is built with the project
#     warnings, and importers compile with the same flags, so they reuse the
#     layer's BMIs instead of CMake synthesizing a copy per consumer;
#   * hidden symbol visibility: only declarations marked <PREFIX>_<LAYER>_EXPORT
#     leave a shared library. The module keyword `export` controls *name*
#     visibility for importers; it does not export *symbols* from a DSO/DLL;
#   * a generated <prefix>/<layer>/export.hpp defining that macro, on the
#     layer's PUBLIC include path. Module units include it in their global
#     module fragment. Static builds define <PREFIX>_<LAYER>_STATIC_DEFINE so
#     the macro expands to nothing;
#   * shared library versioning (VERSION/SOVERSION from PROJECT_VERSION);
#   * on Linux shared builds: --no-undefined and --exclude-libs,ALL.
#
# The library type follows BUILD_SHARED_LIBS. The caller is responsible for the
# C++ standard and `import std` (CMAKE_CXX_STANDARD, CMAKE_CXX_MODULE_STD), for
# adding sources (e.g. a CXX_MODULES file set) and for install/export rules.
#
function(mz_add_layer)
    cmake_parse_arguments(PARSE_ARGV 0 ARG "" "PREFIX;LAYER" "")
    if(ARG_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "mz_add_layer: unknown arguments: ${ARG_UNPARSED_ARGUMENTS}")
    endif()
    if(NOT ARG_PREFIX)
        message(FATAL_ERROR "mz_add_layer: PREFIX is required")
    endif()
    if(NOT ARG_LAYER)
        message(FATAL_ERROR "mz_add_layer: LAYER is required")
    endif()
    if(NOT PROJECT_VERSION)
        message(FATAL_ERROR "mz_add_layer: project() must specify VERSION")
    endif()

    set(target "${ARG_PREFIX}_${ARG_LAYER}")
    string(TOUPPER "${target}" macro_prefix)

    add_library(${target})
    add_library(${ARG_PREFIX}::${ARG_LAYER} ALIAS ${target})
    target_link_libraries(${target} PUBLIC mz::compile_options)

    set_target_properties(${target} PROPERTIES
        CXX_VISIBILITY_PRESET hidden
        VISIBILITY_INLINES_HIDDEN ON
        VERSION ${PROJECT_VERSION}
        SOVERSION ${PROJECT_VERSION_MAJOR}
        EXPORT_NAME ${ARG_LAYER}
    )

    set(include_dir "${CMAKE_CURRENT_BINARY_DIR}/include")
    set(export_header "${include_dir}/${ARG_PREFIX}/${ARG_LAYER}/export.hpp")
    generate_export_header(${target} EXPORT_FILE_NAME "${export_header}")
    target_sources(${target}
        PUBLIC
            FILE_SET HEADERS
            BASE_DIRS "${include_dir}"
            FILES "${export_header}"
    )

    get_target_property(type ${target} TYPE)
    if(type STREQUAL "STATIC_LIBRARY")
        target_compile_definitions(${target} PUBLIC ${macro_prefix}_STATIC_DEFINE)
    elseif(type STREQUAL "SHARED_LIBRARY" AND CMAKE_SYSTEM_NAME STREQUAL "Linux")
        target_link_options(${target} PRIVATE LINKER:--no-undefined)
        target_link_options(${target} PRIVATE LINKER:--exclude-libs,ALL)
    endif()
endfunction()
