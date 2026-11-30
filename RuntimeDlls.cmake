include_guard(GLOBAL)

# --------------------------------------------------------------------------
# mz_target_copy_runtime_dlls(TARGETS <target>...)
#
# On Windows, copies the DLLs each <target> needs at run time into the
# directory of its binary, after every build of <target>. Windows has no
# RPATH: the loader looks for a DLL next to the executable, in the system
# directories and on PATH. A binary linked to an imported shared library
# that lives outside the build tree (e.g. a vendor SDK) would build fine but
# fail to start.
#
# The DLLs come from $<TARGET_RUNTIME_DLLS:<target>>: every shared library in
# the link closure, including those reached through a static library's
# $<LINK_ONLY:> dependency, resolved for the configuration being built
# (IMPORTED_LOCATION_<CONFIG>, e.g. a debug DLL in Debug). A DLL is rewritten
# only when it differs, and a target without DLLs is fine.
#
# <target> must be an executable, a shared or a module library. On other
# platforms the call only validates its arguments: the build-tree RPATH
# already lets the binary find its libraries.
#
# The copy runs only when <target> is relinked, and covers the build tree
# only; for an install use install(IMPORTED_RUNTIME_ARTIFACTS) or
# install(TARGETS ... RUNTIME_DEPENDENCIES).
# --------------------------------------------------------------------------
function(mz_target_copy_runtime_dlls)
    cmake_parse_arguments(PARSE_ARGV 0 ARG "" "" "TARGETS")
    if(ARG_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "mz_target_copy_runtime_dlls: unexpected arguments: ${ARG_UNPARSED_ARGUMENTS}")
    endif()
    if(NOT ARG_TARGETS)
        message(FATAL_ERROR "mz_target_copy_runtime_dlls: no TARGETS given")
    endif()

    foreach(target IN LISTS ARG_TARGETS)
        if(NOT TARGET ${target})
            message(FATAL_ERROR "mz_target_copy_runtime_dlls: '${target}' is not a target")
        endif()
        get_target_property(type ${target} TYPE)
        if(NOT type MATCHES "^(EXECUTABLE|SHARED_LIBRARY|MODULE_LIBRARY)$")
            message(FATAL_ERROR "mz_target_copy_runtime_dlls: '${target}' is a ${type}, "
                                "not an executable, shared or module library")
        endif()

        if(WIN32)
            add_custom_command(TARGET ${target} POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different -t
                    $<TARGET_FILE_DIR:${target}> $<TARGET_RUNTIME_DLLS:${target}>
                COMMAND_EXPAND_LISTS
            )
        endif()
    endforeach()
endfunction()
