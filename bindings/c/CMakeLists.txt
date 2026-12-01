# Copyright 2024 The Manifold Authors.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

include_directories(
  ${CMAKE_CURRENT_SOURCE_DIR}
  ${CMAKE_CURRENT_SOURCE_DIR}/include
  ${CMAKE_CURRENT_SOURCE_DIR}/../../include
)

option(MANIFOLD_PAPER_SHARED_CAPI "Build the C API shared with a static core" OFF)
if(MANIFOLD_PAPER_SHARED_CAPI)
  get_target_property(MANIFOLD_CORE_TYPE manifold TYPE)
  if(NOT MANIFOLD_CORE_TYPE STREQUAL "STATIC_LIBRARY")
    message(FATAL_ERROR "MANIFOLD_PAPER_SHARED_CAPI requires a static manifold core")
  endif()
  set(MANIFOLD_CAPI_TYPE SHARED)
endif()

add_library(
  manifoldc
  ${MANIFOLD_CAPI_TYPE}
  manifoldc.cpp
  conv.cpp
  box.cpp
  cross.cpp
  rect.cpp
)
exportlib(manifoldc)

target_link_libraries(manifoldc PRIVATE manifold)

target_include_directories(
  manifoldc
  PUBLIC
    $<INSTALL_INTERFACE:include>
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
)
target_compile_options(manifoldc PRIVATE ${MANIFOLD_FLAGS})

install(TARGETS manifoldc EXPORT manifoldTargets)
install(
  FILES include/manifold/manifoldc.h include/manifold/types.h
  DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/manifold
)
