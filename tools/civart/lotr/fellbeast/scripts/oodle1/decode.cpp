// Expand one Oodle1 section to stdout. The Python reader supplies the section
// offsets and the three uncompressed boundaries from the Granny header.
#include "oodle1.h"

#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <io.h>
#include <vector>

int main(int argc, char** argv) {
    if (argc != 7) {
        return 1;
    }
    const long offset = strtol(argv[2], NULL, 10);
    const size_t length = strtoul(argv[3], NULL, 10);
    const size_t raw_length = strtoul(argv[6], NULL, 10);
    const size_t stops[] = {strtoul(argv[4], NULL, 10), strtoul(argv[5], NULL, 10), raw_length};
    TParameter parameters[3];
    if (offset < 0 || length <= sizeof(parameters) || stops[0] > stops[1] || stops[1] > stops[2]) {
        return 2;
    }

    std::vector<uint8_t> packed(length + 4);
    std::vector<uint8_t> raw(raw_length);
    FILE* stream = fopen(argv[1], "rb");
    if (!stream) {
        return 3;
    }
    const bool read = fseek(stream, offset, SEEK_SET) == 0
        && fread(&packed[0], 1, length, stream) == length;
    fclose(stream);
    if (!read) {
        return 3;
    }

    memcpy(parameters, &packed[0], sizeof(parameters));
    TDecoder decoder;
    Decoder_Init(&decoder, &packed[sizeof(parameters)]);
    size_t position = 0;
    for (size_t i = 0; i < 3; ++i) {
        TDictionary dictionary;
        Dictionary_Init(&dictionary, &parameters[i]);
        while (position < stops[i]) {
            const size_t count = Dictionary_Decompress_Block(&dictionary, &decoder, &raw[position]);
            if (!count || count > stops[i] - position) {
                Dictionary_Free(&dictionary);
                return 4;
            }
            position += count;
        }
        Dictionary_Free(&dictionary);
    }
    _setmode(_fileno(stdout), _O_BINARY);
    return fwrite(&raw[0], 1, raw_length, stdout) == raw_length ? 0 : 5;
}
