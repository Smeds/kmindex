# DetectArchitecture.cmake
# Detects CPU architecture and sets appropriate compiler flags

include(CheckCXXSourceCompiles)
include(CheckCXXCompilerFlag)

# Detect system processor architecture
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)")
    set(ARCH_ARM64 TRUE)
    set(ARCH_X86_64 FALSE)
    message(STATUS "Detected ARM64 architecture")
elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64|x64)")
    set(ARCH_ARM64 FALSE)
    set(ARCH_X86_64 TRUE)
    message(STATUS "Detected x86_64 architecture")
else()
    message(WARNING "Unknown architecture: ${CMAKE_SYSTEM_PROCESSOR}")
    set(ARCH_ARM64 FALSE)
    set(ARCH_X86_64 FALSE)
endif()

# Function to set architecture-specific march flags
function(set_architecture_flags target_name portable_build)
    if(ARCH_X86_64)
        if(portable_build)
            target_compile_options(${target_name} INTERFACE -march=x86-64)
            message(STATUS "Using portable x86-64 build")
        else()
            target_compile_options(${target_name} INTERFACE -march=native)
            message(STATUS "Using native x86-64 optimizations")
        endif()
    elseif(ARCH_ARM64)
        if(portable_build)
            # Generic ARMv8-A without specific CPU features
            target_compile_options(${target_name} INTERFACE -march=armv8-a)
            message(STATUS "Using portable ARM64 build")
        else()
            # Use native CPU features on ARM
            target_compile_options(${target_name} INTERFACE -march=native)
            message(STATUS "Using native ARM64 optimizations")
        endif()
    endif()
endfunction()

# Check for SIMD support
function(detect_simd_support)
    if(ARCH_X86_64)
        # Check for AVX2 support
        check_cxx_compiler_flag("-mavx2" COMPILER_SUPPORTS_AVX2)
        if(COMPILER_SUPPORTS_AVX2)
            set(HAS_AVX2 TRUE PARENT_SCOPE)
            message(STATUS "AVX2 support: YES")
        else()
            set(HAS_AVX2 FALSE PARENT_SCOPE)
            message(STATUS "AVX2 support: NO")
        endif()

        # Check for SSE4.2 as fallback
        check_cxx_compiler_flag("-msse4.2" COMPILER_SUPPORTS_SSE42)
        if(COMPILER_SUPPORTS_SSE42)
            set(HAS_SSE42 TRUE PARENT_SCOPE)
            message(STATUS "SSE4.2 support: YES")
        else()
            set(HAS_SSE42 FALSE PARENT_SCOPE)
            message(STATUS "SSE4.2 support: NO")
        endif()

    elseif(ARCH_ARM64)
        # Check for NEON support (standard on ARMv8)
        check_cxx_source_compiles("
            #include <arm_neon.h>
            int main() {
                uint8x16_t v = vdupq_n_u8(0);
                (void)v;
                return 0;
            }
        " HAS_NEON)

        if(HAS_NEON)
            set(HAS_NEON TRUE PARENT_SCOPE)
            message(STATUS "ARM NEON support: YES")
        else()
            set(HAS_NEON FALSE PARENT_SCOPE)
            message(STATUS "ARM NEON support: NO")
        endif()
    endif()
endfunction()

# Export architecture flags as compile definitions
macro(export_architecture_definitions)
    if(ARCH_X86_64)
        add_compile_definitions(ARCH_X86_64=1)
        if(HAS_AVX2)
            add_compile_definitions(HAS_AVX2=1)
        endif()
        if(HAS_SSE42)
            add_compile_definitions(HAS_SSE42=1)
        endif()
    elseif(ARCH_ARM64)
        add_compile_definitions(ARCH_ARM64=1)
        if(HAS_NEON)
            add_compile_definitions(HAS_NEON=1)
        endif()
    endif()
endmacro()
