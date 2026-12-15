# Copyright (C) 2026 8BITPLUS
# SPDX-License-Identifier: GPL-2.0-or-later
#
# This file is part of Outtrigger: Recompiled. It is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as published by the Free Software
# Foundation, either version 2 of the License, or (at your option) any later version. It is
# distributed WITHOUT ANY WARRANTY; see the LICENSE file for details.

"""Outtrigger installer helper: identify a Dreamcast disc image and extract its boot program.

    python disc.py <image.gdi> <out 1ST_READ.BIN> <expected sha1>

Prints one line of JSON: title, product, version, sha1 (of the plain boot program) and whether
it matched. The boot program is written only when it matches. Exit code 2: unreadable image.
Uses dcdisc from dreamcomp's engine (dreamcomp/engine/tools/dcdisc); standard library only.
"""
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "dreamcomp", "engine", "tools", "dcdisc"))

from dcdisc import open_image  # noqa: E402
from dcdisc.ipbin import parse_ipbin, read_ipbin  # noqa: E402
from dcdisc.iso9660 import Iso9660  # noqa: E402
from dcdisc.scramble import descramble  # noqa: E402


def main() -> int:
    image, out, want = sys.argv[1], sys.argv[2], sys.argv[3].lower()
    try:
        with open_image(image) as img:
            ip = parse_ipbin(read_ipbin(img))
            data = Iso9660(img).read_path(ip.boot_filename)
    except Exception as e:  # any failure to read is reported the same way
        print(json.dumps({"error": f"{type(e).__name__}: {e}"}))
        return 2
    got = hashlib.sha1(data).hexdigest()
    if got != want and hashlib.sha1(descramble(data)).hexdigest() == want:
        data, got = descramble(data), want  # MIL-CD style scrambled boot file
    ok = got == want
    # Written only when it differs: an unchanged file keeps its date, so a second install (or an
    # update that does not change the translation) does not recompile everything.
    same = False
    if ok and os.path.isfile(out):
        with open(out, "rb") as f:
            same = f.read() == data
    if ok and not same:
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        with open(out, "wb") as f:
            f.write(data)
    print(json.dumps({"title": ip.title.strip(), "product": ip.product_number.strip(),
                      "version": ip.product_version.strip(), "sha1": got, "ok": ok}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
