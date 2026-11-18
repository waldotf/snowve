"""Read and edit the little-endian, 32-bit Granny 7 files used by Civ V."""

import struct
import subprocess
import zlib
from functools import lru_cache


MAGIC = bytes.fromhex('29de6cc0baa4532b25f5b7a5f666e2ee')
SIZES = {2: 4, 3: 8, 4: 8, 5: 8, 7: 12, 8: 4, 9: 68, 10: 4,
         11: 1, 12: 1, 13: 1, 14: 1, 15: 2, 16: 2, 17: 2, 18: 2,
         19: 4, 20: 4, 21: 2, 22: 4}


def offset(address, step):
    return address[0], address[1] + step


class Granny:
    def __init__(self, path, decoder=None, strings=None):
        self.path = path
        self.strings = strings or {}
        data = path.read_bytes()
        self.header = bytearray(data[:104])
        version, length, crc, header_size, count = struct.unpack_from('<5I', data, 32)
        assert data[:16] == MAGIC and version == 7 and header_size == 72
        assert length == len(data) and crc == zlib.crc32(data[104:])
        self.root_type = struct.unpack_from('<2I', data, 52)
        self.root = struct.unpack_from('<2I', data, 60)
        self.sections = []
        self.relocations = []
        self.marshalling = []
        self.alignments = []
        for index in range(count):
            section = struct.unpack_from('<11I', data, 104 + index * 44)
            codec, start, packed, size, alignment, stop16, stop8, reloc, nr, marshal, nm = section
            if codec == 0 or size == 0:
                raw = data[start:start + packed]
            elif codec == 2 and decoder is not None:
                args = [start, packed, stop16, stop8, size]
                raw = subprocess.check_output([str(decoder), str(path), *map(str, args)])
            else:
                raise ValueError(f'{path}: unsupported section compression {codec}')
            assert len(raw) == size
            self.sections.append(bytearray(raw))
            self.relocations.append({pos: (target, dest) for pos, target, dest in
                                     struct.iter_unpack('<3I', data[reloc:reloc + 12 * nr])})
            self.marshalling.append(list(struct.iter_unpack('<4I', data[marshal:marshal + 16 * nm])))
            self.alignments.append(alignment)
        for section, fixups in zip(self.sections, self.relocations):
            for pos, (target, dest) in fixups.items():
                assert pos + 4 <= len(section) and dest < len(self.sections[target])

    def unpack(self, address, fmt):
        return struct.unpack_from('<' + fmt, self.sections[address[0]], address[1])

    def pack(self, address, fmt, *values):
        struct.pack_into('<' + fmt, self.sections[address[0]], address[1], *values)

    def pointer(self, address):
        return self.relocations[address[0]].get(address[1])

    def link(self, address, target):
        self.pack(address, 'I', 0)
        self.relocations[address[0]].pop(address[1], None)
        if target is not None:
            self.relocations[address[0]][address[1]] = target

    def string(self, address):
        target = self.pointer(address)
        if target is None:
            code, = self.unpack(address, 'I')
            return self.strings.get(code)
        section, start = target
        end = self.sections[section].index(0, start)
        return self.sections[section][start:end].decode('latin1')

    @lru_cache(maxsize=None)
    def fields(self, schema):
        fields = {}
        pos = 0
        while True:
            kind, _, _, width = self.unpack(schema, '4I')
            if kind == 0:
                return fields, pos
            name = self.string(offset(schema, 4))
            child = self.pointer(offset(schema, 8))
            unit = self.fields(child)[1] if kind == 1 else SIZES[kind]
            fields[name] = (pos, kind, child, width or 1)
            pos += unit * (width or 1)
            schema = offset(schema, 32)

    def field(self, obj, name):
        address, schema = obj
        pos, kind, child, width = self.fields(schema)[0][name]
        return offset(address, pos), kind, child, width

    def value(self, obj, name):
        address, kind, child, width = self.field(obj, name)
        if kind == 8:
            return self.string(address)
        if kind == 1:
            return address, child
        if kind == 2:
            target = self.pointer(address)
            return (target, child) if target is not None else None
        if kind == 5:
            target = self.pointer(offset(address, 4))
            return (target, self.pointer(address)) if target is not None else None
        if kind in (3, 4, 7):
            if kind == 7:
                child = self.pointer(address)
                address = offset(address, 4)
            count, = self.unpack(address, 'I')
            if not count:
                return []
            target = self.pointer(offset(address, 4))
            if kind == 4:
                return [(self.pointer(offset(target, index * 4)), child) for index in range(count)]
            stride = self.fields(child)[1]
            return [(offset(target, index * stride), child) for index in range(count)]
        fmt = {10: 'f', 11: 'b', 12: 'B', 13: 'b', 14: 'B', 15: 'h', 16: 'H',
               17: 'h', 18: 'H', 19: 'i', 20: 'I', 21: 'e'}.get(kind)
        if fmt:
            values = self.unpack(address, fmt * width)
            return values[0] if width == 1 else values
        if kind == 9:
            return self.unpack(address, 'I16f')
        raise ValueError(f'Unsupported value type {kind}')

    @property
    def info(self):
        return self.root, self.root_type

    def allocate(self, data, section=0, alignment=4):
        raw = self.sections[section]
        raw.extend(b'\0' * (-len(raw) % alignment))
        address = section, len(raw)
        raw.extend(data)
        return address

    def raw(self, address, size):
        section, start = address
        data = self.sections[section][start:start + size]
        assert len(data) == size
        return data

    def add_string(self, value):
        return self.allocate(value.encode('latin1') + b'\0')

    def set_reference_array(self, address, targets):
        array = self.allocate(bytes(4 * len(targets))) if targets else None
        self.pack(address, 'I', len(targets))
        self.link(offset(address, 4), array)
        for index, target in enumerate(targets):
            self.link(offset(array, index * 4), target)

    def set_struct_array(self, address, count, array):
        self.pack(address, 'I', count)
        self.link(offset(address, 4), array)

    def schema_signature(self, schema, ancestors=()):
        if schema in ancestors:
            return ('recursive',)
        return tuple((name, pos, kind, width, self.schema_signature(child, (*ancestors, schema)) if child else None)
                     for name, (pos, kind, child, width) in self.fields(schema)[0].items())

    def save(self, path):
        header = self.header.copy()
        table = bytearray(44 * len(self.sections))
        data = bytearray()
        base = len(header) + len(table)
        starts = []
        for raw, alignment in zip(self.sections, self.alignments):
            data.extend(b'\0' * (-(base + len(data)) % alignment))
            starts.append(base + len(data))
            data.extend(raw)
        for index, raw in enumerate(self.sections):
            alignment = self.alignments[index]
            fixups = self.relocations[index]
            marshalling = self.marshalling[index]
            data.extend(b'\0' * (-(base + len(data)) % 4))
            reloc = base + len(data)
            for pos, target in sorted(fixups.items()):
                data.extend(struct.pack('<3I', pos, *target))
            marshal = base + len(data)
            for entry in marshalling:
                data.extend(struct.pack('<4I', *entry))
            struct.pack_into('<11I', table, index * 44, 0, starts[index], len(raw), len(raw),
                             alignment, len(raw), len(raw), reloc, len(fixups), marshal, len(marshalling))
        body = table + data
        struct.pack_into('<2I', header, 36, len(header) + len(body), zlib.crc32(body))
        path.write_bytes(header + body)


def string_database(granny):
    strings = [granny.value(entry, 'String') for entry in granny.value(granny.info, 'Strings')]
    return {zlib.crc32(value.encode('latin1')) ^ 0xffffffff: value for value in strings}


class Importer:
    """Copy reachable data and type definitions, rebuilding their pointer relocations."""

    def __init__(self, source, destination, rename):
        self.source = source
        self.destination = destination
        self.rename = rename
        self.copied = {}

    def string(self, address):
        value = self.source.string(address)
        if value is None:
            return None
        target = self.source.pointer(address)
        if target not in self.copied:
            self.copied[target] = self.destination.add_string(self.rename.get(value, value))
        return self.copied[target]

    def schema(self, address):
        if address is None:
            return None
        if address in self.copied:
            return self.copied[address]
        count = len(self.source.fields(address)[0])
        result = self.destination.allocate(self.source.raw(address, 32 * (count + 1)), section=6)
        self.copied[address] = result
        for index in range(count):
            member = offset(address, 32 * index)
            copied = offset(result, 32 * index)
            self.destination.link(offset(copied, 4), self.string(offset(member, 4)))
            self.destination.link(offset(copied, 8), self.schema(self.source.pointer(offset(member, 8))))
        return result

    def array(self, address, schema, count=1):
        if address is None:
            return None
        if address in self.copied:
            return self.copied[address]
        fields, stride = self.source.fields(schema)
        result = self.destination.allocate(self.source.raw(address, stride * count))
        self.copied[address] = result
        for index in range(count):
            self.copy_fields(offset(address, stride * index), offset(result, stride * index), fields)
        return result

    def copy_fields(self, address, result, fields):
        src, dst = self.source, self.destination
        for pos, kind, schema, width in fields.values():
            field, copied = offset(address, pos), offset(result, pos)
            if kind == 1:
                assert width == 1
                self.copy_fields(field, copied, src.fields(schema)[0])
            elif kind == 2:
                dst.link(copied, self.array(src.pointer(field), schema))
            elif kind in (5, 7):
                schema = src.pointer(field)
                dst.link(copied, self.schema(schema))
                if kind == 5:
                    dst.link(offset(copied, 4), self.array(src.pointer(offset(field, 4)), schema))
                else:
                    self.copy_array(offset(field, 4), offset(copied, 4), schema, False)
            elif kind in (3, 4):
                self.copy_array(field, copied, schema, kind == 4)
            elif kind == 8:
                dst.link(copied, self.string(field))
            elif kind == 22:
                assert src.pointer(field) is None

    def copy_array(self, field, copied, schema, indirect):
        count, = self.source.unpack(field, 'I')
        pointer = self.source.pointer(offset(field, 4))
        if indirect:
            targets = [self.array(self.source.pointer(offset(pointer, i * 4)), schema) for i in range(count)]
            self.destination.set_reference_array(copied, targets)
        else:
            self.destination.set_struct_array(copied, count, self.array(pointer, schema, count))
