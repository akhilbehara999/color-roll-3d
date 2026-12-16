#!/usr/bin/env python3
"""Repair Godot 4.8's prebuilt APK export before zipalign and signing.

The prebuilt exporter writes the same authority on every provider. Preserve
FileProvider and restore the standard AndroidX Startup authority. It also
rewrites the active adaptive icon XML but can omit its alternate resource.
No game data or executable content is changed.
"""
import argparse
import copy
import struct
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

STRING_POOL = 0x0001
START_ELEMENT = 0x0102
NONE = 0xFFFFFFFF

def u32(b, p):
    return struct.unpack_from("<I", b, p)[0]

def put32(b, p, value):
    struct.pack_into("<I", b, p, value)

def chunks(b, p):
    while p < len(b):
        kind, header, size = struct.unpack_from("<HHI", b, p)
        if size < header or p + size > len(b):
            raise ValueError("Malformed Android binary XML")
        yield p, kind, header, size
        p += size

def length(data, p, width):
    code = "<B" if width == 1 else "<H"
    first = struct.unpack_from(code, data, p)[0]
    flag = 1 << (width * 8 - 1)
    p += width
    if first & flag:
        first = ((first & (flag-1)) << (width*8)) | struct.unpack_from(code, data, p)[0]
        p += width
    return first, p

def length_bytes(n, width):
    flag = 1 << (width * 8 - 1)
    code = "<B" if width == 1 else "<H"
    if n < flag:
        return struct.pack(code, n)
    return struct.pack(code[0] + code[1]*2, (n >> (width*8)) | flag, n & ((1<<(width*8))-1))

def pool_strings(chunk, header):
    count, style_count, flags, start, styles = struct.unpack_from("<IIIII", chunk, 8)
    texts = []
    for i in range(count):
        at = start + u32(chunk, header+4*i)
        if flags & 0x100:
            _, at = length(chunk, at, 1)
            size, at = length(chunk, at, 1)
            texts.append(bytes(chunk[at:at+size]).decode("utf-8"))
        else:
            size, at = length(chunk, at, 2)
            texts.append(bytes(chunk[at:at+size*2]).decode("utf-16le"))
    return texts, count, style_count, flags, styles

def rebuilt_pool(chunk, header, strings, old_count, styles_n, flags, styles_offset):
    block = bytearray(chunk[:header])
    data, offsets = bytearray(), bytearray()
    for txt in strings:
        offsets += struct.pack("<I", len(data))
        utf16 = txt.encode("utf-16le")
        if flags & 0x100:
            utf8 = txt.encode("utf-8")
            data += length_bytes(len(utf16)//2, 1) + length_bytes(len(utf8), 1) + utf8 + b"\0"
        else:
            data += length_bytes(len(utf16)//2, 2) + utf16 + b"\0\0"
    data += b"\0" * (-len(data) % 4)
    style_start = header + old_count*4
    style_table = chunk[style_start:style_start+styles_n*4]
    start = header + len(offsets) + len(style_table)
    style_data = chunk[styles_offset:] if styles_offset else b""
    size = start + len(data) + len(style_data)
    put32(block, 4, size)
    struct.pack_into("<IIIII", block, 8, len(strings), styles_n, flags & ~1,
                     start, start+len(data) if styles_offset else 0)
    return block + offsets + style_table + data + style_data

def rebuild_manifest(blob):
    result = bytearray(blob)
    _, root_header, _ = struct.unpack_from("<HHI", result)
    pool = None
    for at, kind, header, size in chunks(result, root_header):
        if kind == STRING_POOL:
            pool = (at, header, size)
            break
    if not pool:
        raise ValueError("Android manifest string pool was not found")
    start, hdr, size = pool
    old = result[start:start+size]
    strings, old_count, styles_n, flags, styles = pool_strings(old, hdr)
    package = None
    provider = None
    other_providers = set()
    for at, kind, header, _ in chunks(result, root_header):
        if kind != START_ELEMENT:
            continue
        ext = at + header
        element = strings[u32(result, ext+4)]
        attrs_start, attrs_width, count = struct.unpack_from("<HHH", result, ext+8)
        attrs = {}
        for i in range(count):
            attr = ext + attrs_start + i*attrs_width
            label = strings[u32(result, attr+4)]
            value_id = u32(result, attr+8)
            if value_id == NONE and result[attr+15] == 3:
                value_id = u32(result, attr+16)
            if value_id != NONE and value_id < len(strings):
                attrs[label] = (attr, strings[value_id])
        if element == "manifest":
            package = attrs["package"][1]
        if element == "provider" and attrs.get("authorities"):
            if attrs.get("name", (0,""))[1] == "androidx.startup.InitializationProvider":
                provider = attrs["authorities"]
            else:
                other_providers.add(attrs["authorities"][1])
    if not package or not provider:
        raise ValueError("Expected AndroidX Startup declaration was not found")
    wanted = package + ".androidx-startup"
    attr, previous = provider
    if previous == wanted:
        return blob
    if previous != package + ".fileprovider" or previous not in other_providers:
        raise ValueError("Unexpected Startup authority: " + previous)
    new_id = len(strings)
    strings.append(wanted)
    put32(result, attr+8, new_id)
    put32(result, attr+16, new_id)
    new = rebuilt_pool(old, hdr, strings, old_count, styles_n, flags, styles)
    result[start:start+size] = new
    put32(result, 4, len(result))
    return result

def run(source, destination):
    if source.resolve() == destination.resolve():
        raise ValueError("Use a separate output file")
    icon = "res/mipmap-anydpi-v26/icon.xml"
    themed = "res/mipmap-anydpi-v26/themed_icon.xml"
    with ZipFile(source) as src, ZipFile(destination, "w", compresslevel=6) as out:
        for entry in src.infolist():
            data = src.read(entry)
            if entry.filename == "AndroidManifest.xml":
                data = rebuild_manifest(data)
            out.writestr(copy.copy(entry), data)
        if icon in src.namelist() and themed not in src.namelist():
            out.writestr(themed, src.read(icon), compress_type=ZIP_DEFLATED)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Unsigned Godot APK")
    parser.add_argument("destination", type=Path, help="Unsigned APK to align and sign")
    args = parser.parse_args()
    run(args.source, args.destination)
