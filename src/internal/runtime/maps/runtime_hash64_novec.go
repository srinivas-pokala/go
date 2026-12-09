//go:build amd64 || arm64 || loong64 || mips64 || mips64le || ppc64 || ppc64le || riscv64

package maps

import "unsafe"

func hasMix48Vec() bool { return false }

func mix48Vec(p unsafe.Pointer, l, seed uintptr) (unsafe.Pointer, uintptr, uintptr) {
		panic("mix48Vec not implemented")
	}
