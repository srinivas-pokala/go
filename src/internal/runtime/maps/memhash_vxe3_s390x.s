#include "textflag.h"

// The assembler does not yet know VMLHG and VMLG (VRR-c, opcodes E7..A1 and
// E7..A2, M4 = 3), so they are encoded by hand. Both operate on
// V20 and V21 and write V22 and V23 (RXB = 0xE).
#define VMLHG_V20_V21_V22 \
	BYTE $0xe7; BYTE $0x64; BYTE $0x50; BYTE $0x00; BYTE $0x3e; BYTE $0xa1
#define VMLG_V20_V21_V23 \
	BYTE $0xe7; BYTE $0x74; BYTE $0x50; BYTE $0x00; BYTE $0x3e; BYTE $0xa2

// func mix48Vec(p unsafe.Pointer, l, seed uintptr) (unsafe.Pointer, uintptr, uintptr)
//
// l must be > 48. Returns p advanced by a multiple of 48, the remaining
// l (<= 48) and seed ^ seed1 ^ seed2.
//
// Implements, bit-for-bit, the l > 48 loop of memHashFallback:
//
//	for ; l > 48; l -= 48 {
//		seed  = mix(r8(p)^hashkey[1],     r8(p+8)^seed)
//		seed1 = mix(r8(p+16)^hashkey[2],  r8(p+24)^seed1)
//		seed2 = mix(r8(p+32)^hashkey[3],  r8(p+40)^seed2)
//		p += 48
//	}
//
// mix(a, b) is hi64(a*b) ^ lo64(a*b). The lanes for seed and seed1 are
// computed together in vector registers with VMLHG (high 64 bits of each
// doubleword product) and VMLG (low 64 bits), both of which need the
// vector-enhancements facility 3. The seed2 lane uses scalar MLGR.
//
// s390x is big-endian, as is VL, so the doublewords loaded by VL are the
// same values r8 would return.
TEXT ·mix48Vec(SB), NOSPLIT|NOFRAME, $0-48
	MOVD	p+0(FP), R2
	MOVD	l+8(FP), R3
	//MOVD	seed+16(FP), R4
	MOVD	seed+16(FP), R6		// seed2
	MOVD	$·hashkey(SB), R1
	VL	8(R1), V16		// {hashkey[1], hashkey[2]}
	MOVD	24(R1), R5		// hashkey[3]
	//MOVD	R4, R6			// seed2
	VLVGP	R6, R6, V17		// {seed, seed1}

loop:
	VL	0(R2), V18		// {w0, w1}
	VL	16(R2), V19		// {w2, w3}
	MOVD	32(R2), R9
	MOVD	40(R2), R7

	VPDI	$0, V18, V19, V20	// {w0, w2}
	VPDI	$5, V18, V19, V21	// {w1, w3}
	VX	V16, V20, V20		// {w0^hashkey[1], w2^hashkey[2]}
	VX	V17, V21, V21		// {w1^seed, w3^seed1}
	VMLHG_V20_V21_V22	// high halves of the two products
	VMLG_V20_V21_V23	// low halves of the two products
	VX	V22, V23, V17		// {seed, seed1}

	XOR	R5, R9			// w4 ^ hashkey[3]
	XOR	R7, R6			// w5 ^ seed2
	MLGR	R6, R8			// R8:R9 = R9 * R6
	XOR	R8, R9
	MOVD	R9, R6			// seed2

	ADD	$48, R2
	SUB	$48, R3
	CMPUBGT	R3, $48, loop

	MOVD	R2, ret+24(FP)
	MOVD	R3, ret1+32(FP)
	VLGVG	$0, V17, R4		// seed
	VLGVG	$1, V17, R7		// seed1
	XOR	R7, R4
	XOR	R6, R4
	MOVD	R4, ret2+40(FP)
	RET

