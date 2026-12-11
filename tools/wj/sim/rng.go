package sim

// Rng is the 16-bit xorshift (7, 9, 8) the C64 code runs too. The state is never zero.
type Rng struct{ S uint16 }

// Next steps the generator and returns the low byte of the new state.
func (r *Rng) Next() uint8 {
	x := r.S
	x ^= x << 7
	x ^= x >> 9
	x ^= x << 8
	r.S = x
	return uint8(x)
}

// Below returns a number in 0..n-1: the high byte of a random byte times n, as the C64 multiplies.
func (r *Rng) Below(n uint8) uint8 {
	return uint8((uint16(r.Next()) * uint16(n)) >> 8)
}
