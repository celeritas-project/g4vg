#------------------------------- -*- cmake -*- -------------------------------#
# Copyright G4VG contributors: see top-level COPYRIGHT file for details
# SPDX-License-Identifier: (Apache-2.0 OR MIT)
#-----------------------------------------------------------------------------#

if(BUILD_SHARED_LIBS)
  set(CMAKE_POSITION_INDEPENDENT_CODE ON)
endif()

#-----------------------------------------------------------------------------#
# IMPLEMENTATION CODE
#-----------------------------------------------------------------------------#

add_library(g4vg_impl OBJECT
  g4vg_impl/Assert.cc
  g4vg_impl/Converter.cc
  g4vg_impl/LogicalVolumeConverter.cc
  g4vg_impl/SolidConverter.cc
)
target_include_directories(g4vg_impl
  PRIVATE
    "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/src>"
    "$<BUILD_INTERFACE:${PROJECT_BINARY_DIR}/include>" # G4VGVersion.hh
)
target_compile_features(g4vg_impl PUBLIC cxx_std_17)
target_compile_definitions(g4vg_impl PRIVATE G4VG_DEBUG=$<BOOL:${G4VG_DEBUG}>)

install(TARGETS g4vg_impl
  EXPORT g4vg-targets
  ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  COMPONENT runtime
)

if(Geant4_VERSION VERSION_LESS 10.6)
  set(_g4vg_impl_libs ${Geant4_LIBRARIES})
else()
  # Geant4 might be built with static and/or shared libraries, so link
  # static-static and shared-shared if possible, falling back to shared-static if needed.
  set(_g4_link_ext )
  if((NOT Geant4_shared_FOUND) OR (Geant4_static_FOUND AND NOT BUILD_SHARED_LIBS))
    set(_g4_link_ext "-static")
  endif()

  # Whilst geocel contains the primary Geant4/VecGeom dependency, we must also
  # declare the geometry/gdml deps explicitly so that clients can pick them
  # up correctly through LINK_DEPENDENT_LIBRARIES should the linker require it.
  # See: https://discourse.cmake.org/t/use-cases-for-imported-link-dependent-libraries
  set(_g4vg_impl_libs Geant4::G4geometry${_g4_link_ext})
  if(TARGET Geant4::G4gdml${_g4_link_ext})
    list(APPEND _g4vg_impl_libs Geant4::G4gdml${_g4_link_ext})
  else()
    list(APPEND _g4vg_impl_libs Geant4::G4persistency${_g4_link_ext})
  endif()
endif()

target_link_libraries(g4vg_impl
  PRIVATE ${_g4vg_impl_libs}
  PUBLIC VecGeom::vecgeom
)

#-----------------------------------------------------------------------------#
# Add the library
cuda_rdc_add_library(g4vg
  G4VG.cc
  $<TARGET_OBJECTS:g4vg_impl>
)
cuda_rdc_target_link_libraries(g4vg
  PRIVATE
    g4vg_impl
)
cuda_rdc_target_include_directories(g4vg
  PUBLIC
    "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/src>"
    "$<BUILD_INTERFACE:${PROJECT_BINARY_DIR}/include>"
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>"
)

# Versions of G4VG and of the VecGeom it is built with (G4VGVecGeomFwd.hh
# declares the VecGeom types for that version)
function(g4vg_version_hex var version)
  string(REGEX MATCH "^([0-9]+)\\.([0-9]+)\\.?([0-9]*)" _match "${version}")
  set(_patch "${CMAKE_MATCH_3}")
  if(NOT _patch)
    set(_patch 0)
  endif()
  math(EXPR _hex "(${CMAKE_MATCH_1} << 16) | (${CMAKE_MATCH_2} << 8) | ${_patch}"
    OUTPUT_FORMAT HEXADECIMAL)
  set(${var} "${_hex}" PARENT_SCOPE)
endfunction()
g4vg_version_hex(G4VG_VERSION_HEX "${PROJECT_VERSION}")
g4vg_version_hex(G4VG_VECGEOM_VERSION_HEX "${VecGeom_VERSION}")
configure_file(G4VGVersion.hh.in
  "${PROJECT_BINARY_DIR}/include/G4VGVersion.hh" @ONLY
)

# Alias the library for downstream code
add_library(G4VG::g4vg ALIAS g4vg)
target_compile_features(g4vg PUBLIC cxx_std_11)

cuda_rdc_set_target_properties(g4vg
  PROPERTIES
  ARCHIVE_OUTPUT_DIRECTORY "${G4VG_LIBRARY_OUTPUT_DIRECTORY}"
  LIBRARY_OUTPUT_DIRECTORY "${G4VG_LIBRARY_OUTPUT_DIRECTORY}"
)

# Install all targets to lib/
install(TARGETS g4vg
  EXPORT g4vg-targets
  ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  COMPONENT runtime
)

# Install the public headers
install(FILES
  "${CMAKE_CURRENT_SOURCE_DIR}/G4VG.hh"
  "${CMAKE_CURRENT_SOURCE_DIR}/G4VGVecGeomFwd.hh"
  "${PROJECT_BINARY_DIR}/include/G4VGVersion.hh"
  DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
  COMPONENT development
)

#-----------------------------------------------------------------------------#
