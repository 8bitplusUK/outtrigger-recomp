# Copyright (C) 2026 8BITPLUS
# SPDX-License-Identifier: GPL-2.0-or-later
#
# This file is part of Outtrigger: Recompiled. It is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as published by the Free Software
# Foundation, either version 2 of the License, or (at your option) any later version. It is
# distributed WITHOUT ANY WARRANTY; see the LICENSE file for details.

cmake_minimum_required(VERSION 3.24)
project(outtrigger_recomp VERSION 1.1.1 LANGUAGES C CXX)

# Outtrigger (Dreamcast) as a native PC port, built with dreamcomp.
# dreamcomp is the `dreamcomp/` submodule; a local checkout elsewhere can be used instead with
# -DDREAMCOMP_DIR=<path> (tools/dc.py passes the checkout it lives in).
# Local layout: C:\Outtrigger-project\tools\dreamcomp sits beside this repo; used when no submodule.
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/dreamcomp/cmake/DreamcompPort.cmake")
  set(_dreamcomp_default "${CMAKE_CURRENT_SOURCE_DIR}/dreamcomp")
else()
  set(_dreamcomp_default "${CMAKE_CURRENT_SOURCE_DIR}/../tools/dreamcomp")
endif()
set(DREAMCOMP_DIR "${_dreamcomp_default}" CACHE PATH "dreamcomp checkout")
if(NOT EXISTS "${DREAMCOMP_DIR}/cmake/DreamcompPort.cmake")
  message(FATAL_ERROR "dreamcomp not found at ${DREAMCOMP_DIR}: git submodule update --init --recursive")
endif()
add_subdirectory(${DREAMCOMP_DIR} dreamcomp)
add_subdirectory(game)
