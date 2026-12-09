//go:build s390x

package maps

import (
	"internal/cpu"
	"unsafe"
)

func hasMix48Vec() bool { return cpu.S390X.HasVXE3 }

//go:noescape
func mix48Vec(p unsafe.Pointer, l, seed uintptr) (unsafe.Pointer, uintptr, uintptr)
