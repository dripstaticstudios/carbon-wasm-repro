#include <stdint.h>
/* Carbon Core runtime helpers, semantics from Core's Range/InclusiveRange/String.
   Range(n) -> {0, n}; InclusiveRange(a, b) -> {a, b}; String.Size -> length field. */
void carbon_range(int32_t* out, int32_t n) __asm__("_CRange.Core");
void carbon_range(int32_t* out, int32_t n) { out[0] = 0; out[1] = n; }
void carbon_irange(int32_t* out, int32_t a, int32_t b) __asm__("_CInclusiveRange.Core");
void carbon_irange(int32_t* out, int32_t a, int32_t b) { out[0] = a; out[1] = b; }
int64_t carbon_strsize(void* s) __asm__("_CSize.String.Core");
int64_t carbon_strsize(void* s) { return *(int64_t*)((char*)s + 8); }
