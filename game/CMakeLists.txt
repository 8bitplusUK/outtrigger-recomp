# Copyright (C) 2026 8BITPLUS
# SPDX-License-Identifier: GPL-2.0-or-later
#
# This file is part of Outtrigger: Recompiled. It is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as published by the Free Software
# Foundation, either version 2 of the License, or (at your option) any later version. It is
# distributed WITHOUT ANY WARRANTY; see the LICENSE file for details.

dreamcomp_add_port(outtrigger
  TITLE "Outtrigger"
  OUTPUT_NAME outtrigger-recomp
  LAUNCHER_DIR ${PROJECT_SOURCE_DIR}/frontend
  SOURCES ${PROJECT_SOURCE_DIR}/src/outtrigger.cpp)
