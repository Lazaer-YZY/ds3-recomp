/* PC check of runtime_build.c (0521): every checked site of the port's patches, expected bytes = the 01.00 image's. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <inttypes.h>
#include "runtime.h"
static unsigned char *load(const char *path, uint64_t *size) {
    FILE *f = fopen(path, "rb"); fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    unsigned char *d = malloc(n); if (fread(d, 1, n, f) != (size_t)n) exit(2); fclose(f);
    uint64_t phoff; uint16_t phn; memcpy(&phoff, d + 0x20, 8); memcpy(&phn, d + 0x38, 2);
    uint64_t top = 0;
    for (int i = 0; i < phn; ++i) { uint32_t t; uint64_t va, msz; unsigned char *p = d + phoff + 56 * i;
        memcpy(&t, p, 4); memcpy(&va, p + 16, 8); memcpy(&msz, p + 40, 8);
        if ((t == 1 || t == 0x61000010) && va + msz > top) top = va + msz; }
    unsigned char *img = calloc(1, top + 0x1000);
    for (int i = 0; i < phn; ++i) { uint32_t t; uint64_t off, va, fsz; unsigned char *p = d + phoff + 56 * i;
        memcpy(&t, p, 4); memcpy(&off, p + 8, 8); memcpy(&va, p + 16, 8); memcpy(&fsz, p + 32, 8);
        if (t == 1 || t == 0x61000010) memcpy(img + va, d + off, fsz); }
    free(d); *size = top; return img;
}
static const struct { uint32_t at, n; const char *what; } sites[] = {
    {0x210f237, 12, "scene view"}, {0x210f4a0, 21, "scene depth"}, {0x15ad20d, 22, "aspect code"}, {0x15ad229, 2, "aspect branch"},
    {0x4c97b40, 16, "aspect slot (zero)"}, {0x403c7a0, 16, "marker vector a"}, {0x4014a80, 16, "marker vector b"},
    {0x2371d89, 8, "motion blur read"}, {0x22c9b36, 7, "quality compare"}, {0x2373bb1, 13, "dof gate"}, {0x231f140, 4, "ssao test"},
    {0x4090ea0, 32, "levels a"}, {0x4071880, 16, "levels b"}, {0x226d3ec, 4, "gpub ctor byte"}, {0x226d424, 7, "gpub ctor store"},
    {0x23fe1af, 7, "submit load"}, {0x23fe1ec, 8, "submit scale"}, {0x23fe577, 7, "blend test"}, {0x23a2369, 7, "blend reg"},
    {0x21331cd, 9, "spin check-in"}, {0x2133200, 7, "spin worker wait"}, {0x51ef7c, 11, "cloth call"},
    {0xa00301, 7, "god/hud WorldChrMan load"}, {0xa08812, 17, "god/hud HP read"}, {0xc6f26d, 31, "god max-HP"},
    {0x125ec8c, 7, "god IsNoDead player"}, {0x125eca3, 7, "god IsNoDead flag"}, {0x1226d1c, 32, "god damage"},
    {0xc4f4e9, 7, "god durability"}, {0xeaa5af, 12, "FE filler call"},
};
int main(int argc, char **argv) {
    uint64_t sa, sb; unsigned char *a = load(argv[1], &sa), *b = load(argv[2], &sb);
    int bad = 0;
    for (size_t i = 0; i < sizeof(sites) / sizeof(*sites); ++i) {
        int same0100 = ds3_differs(a, sa, sites[i].at, a + sites[i].at, sites[i].n);       /* no map: identity */
        int raw0103 = ds3_differs(b, sb, sites[i].at, a + sites[i].at, sites[i].n);        /* no map: today's refusal */
        printf("%-26s +%#09x  01.00 %s  1.03 without map %s\n", sites[i].what, sites[i].at, same0100 ? "DIFFERS" : "same", raw0103 ? "refused" : "same");
        bad |= same0100;
    }
    sa += 0x1000; sb += 0x1000; /* the runtime's size runs on into the system modules */
    setenv("DS3_BUILD_MAP", argv[3], 1);
    ds3_build_setup(a, (sa - 0x1000 + 0x3fff) & ~0x3fffull);   /* the 1.03 map on 01.00: must be refused */
    if (ds3_build_active()) { puts("WRONG: the 1.03 map accepted for 01.00"); return 1; }
    ds3_build_setup(b, (sb - 0x1000 + 0x3fff) & ~0x3fffull);
    if (!ds3_build_active()) { puts("map not active"); return 1; }
    for (size_t i = 0; i < sizeof(sites) / sizeof(*sites); ++i) {
        unsigned char e[64]; memcpy(e, a + sites[i].at, sites[i].n);
        if (sites[i].at == 0xa08812 || sites[i].at == 0xc6f26d) { uint32_t m = (uint32_t)ds3_build_value("player_modules", 0x18c0); memcpy(e + 3, &m, 4); }
        int d = ds3_differs(b, sb, sites[i].at, e, sites[i].n);
        printf("%-26s +%#09x -> +%#09x  1.03 with map: %s\n", sites[i].what, sites[i].at, ds3_at(sites[i].at), d ? "REFUSED" : "accepted");
        bad |= d;
    }
    /* A corrupted byte must still be refused. */
    unsigned char e[12]; memcpy(e, a + 0x210f237, 12); e[1] ^= 0x10;
    printf("scene view with a changed byte: %s\n", ds3_differs(b, sb, 0x210f237, e, 12) ? "refused (right)" : "ACCEPTED (wrong)");
    uint64_t h = 0xcbf29ce484222325ull; const uint32_t lo = ds3_at(0x17fea50);
    for (uint32_t i = 0; i < 0x17fef1e - 0x17fea50; ++i) { h ^= b[lo + i]; h *= 0x100000001b3ull; }
    printf("pacer FNV in 1.03 %016" PRIx64 ", map says %016" PRIx64 "\n", h, ds3_build_fnv("pacer", 0x0aa55fd7f641e611ull));
    printf("aspect fields: value %08x ratio %08x\n", ds3_rel32(0x15ad20d + 8, 0x4c97b40), ds3_rel32(0x15ad20d + 22, 0x4087ea0));
    printf("functions: 0x227ff00 -> %#x, 0x22687f0 -> %#x, hook 0xeaa5b4 -> %#x, cloth 0x51ef82 -> %#x\n",
           ds3_at(0x227ff00), ds3_at(0x22687f0), ds3_at(0xeaa5b4), ds3_at(0x51ef82));
    for (uint32_t f = 0; f < 2; ++f) { uint32_t x = f ? 0x22687f0 : 0x227ff00;
        printf("  prologue %#x: %s\n", x, memcmp(a + x, b + ds3_at(x), 16) ? "differs" : "same 16 bytes"); }
    return bad;
}
