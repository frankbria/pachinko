#!/usr/bin/env python3
"""Checks an Android App Bundle for what Google Play asks of it.

    python3 tool/check_release_bundle.py build/app/outputs/bundle/release/app-release.aab

- It asks for no permission the listing does not account for. The game is
  offline and has no ads, and the Data safety answers rest on that, so a
  library that brings INTERNET or the advertising ID in with it fails here.
- Its 64-bit native libraries work on phones with 16 KB memory pages: every
  loadable segment is aligned to 16 KB, and so is the place the bundle asks
  for the libraries in the APKs that Play makes from it.

Only the standard library is used.
"""

import re
import struct
import sys
import zipfile

PAGE = 16 * 1024
PT_LOAD = 1
# com.android.bundle.Config: UncompressNativeLibraries.PageAlignment
ALIGNED_TO_16K_OR_MORE = (2, 3)
# androidx adds this one. It is the app's own, and protects its receivers
EXPECTED = {"com.noatak.pachinko.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"}


def varint(data, at):
    value = shift = 0
    while True:
        byte = data[at]
        at += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if not byte & 0x80:
            return value, at


def fields(data):
    """The fields of one protobuf message, as (number, value) pairs."""
    at = 0
    while at < len(data):
        key, at = varint(data, at)
        kind = key & 7
        if kind == 0:
            value, at = varint(data, at)
        elif kind == 2:
            size, at = varint(data, at)
            value, at = data[at : at + size], at + size
        elif kind == 1:
            value, at = data[at : at + 8], at + 8
        elif kind == 5:
            value, at = data[at : at + 4], at + 4
        else:
            raise ValueError(f"unexpected protobuf wire type {kind}")
        yield key >> 3, value


def inside(data, *path):
    """The messages at [path], a list of field numbers, inside [data]."""
    found = [data]
    for number in path:
        found = [v for d in found for n, v in fields(d) if n == number]
    return found


def permissions(manifest):
    """Names in the manifest's <uses-permission> elements.

    The bundle's manifest is a compiled XmlNode: field 1 is an element, whose
    field 3 is its name, 4 its attributes (2 name, 3 value) and 5 its children.
    """
    names = set()

    def visit(node):
        for element in inside(node, 1):
            tag = b"".join(inside(element, 3)).decode()
            if tag.startswith("uses-permission"):
                for attribute in inside(element, 4):
                    if inside(attribute, 2) == [b"name"]:
                        names.add(inside(attribute, 3)[0].decode())
            for child in inside(element, 5):
                visit(child)

    visit(manifest)
    return names


def segment_alignments(library):
    """The alignment of each loadable segment of a 64-bit ELF library."""
    if library[:6] != b"\x7fELF\x02\x01":
        raise ValueError("not a 64-bit little-endian ELF file")
    (offset,) = struct.unpack_from("<Q", library, 32)
    size, count = struct.unpack_from("<HH", library, 54)
    for i in range(count):
        start = offset + i * size
        (kind,) = struct.unpack_from("<I", library, start)
        if kind == PT_LOAD:
            yield struct.unpack_from("<Q", library, start + 48)[0]


def main(path):
    problems = []
    with zipfile.ZipFile(path) as bundle:
        asked = permissions(bundle.read("base/manifest/AndroidManifest.xml"))
        print("Permissions:", ", ".join(sorted(asked)) or "none")
        for name in sorted(asked - EXPECTED):
            problems.append(f"asks for a permission nothing accounts for: {name}")

        libraries = [
            n
            for n in bundle.namelist()
            if re.fullmatch(r"base/lib/(arm64-v8a|x86_64)/[^/]+\.so", n)
        ]
        if not libraries:
            problems.append("has no 64-bit native libraries")
        for name in libraries:
            lowest = min(segment_alignments(bundle.read(name)))
            print(f"{name}: segments aligned to {lowest // 1024} KB")
            if lowest < PAGE:
                problems.append(f"{name} does not work with 16 KB pages")

        # BundleConfig: optimizations (2), uncompress_native_libraries (2),
        # alignment (2)
        alignment = inside(bundle.read("BundleConfig.pb"), 2, 2, 2)
        print("Alignment asked for in the APKs:", alignment)
        if not alignment or alignment[-1] not in ALIGNED_TO_16K_OR_MORE:
            problems.append("does not ask for native libraries aligned to 16 KB")

    for problem in problems:
        print(f"::error::The bundle {problem}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
