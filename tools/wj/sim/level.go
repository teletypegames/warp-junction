package sim

import (
	"errors"
	"fmt"
)

// Screen geometry: the playfield is rows 1..23 of a 40x25 character screen, a unit is a quarter character.
const (
	FirstRow  = 1
	LastRow   = 23
	HLaneLen  = 160
	VLaneLen  = 92
	MaxHLanes = 4
	MaxVLanes = 5
	MaxLanes  = MaxHLanes + MaxVLanes
	MaxGates  = MaxHLanes * MaxVLanes
)

// Level flags.
const (
	FlagFlare  = 1
	FlagMeteor = 2
)

// Ship types.
const (
	Normal  = 0
	Courier = 1
	Barge   = 2
)

// Level is everything a level needs: the lanes and the traffic. Its byte form (Bytes) is what the C64 loads.
type Level struct {
	HRows   []uint8 // rows of the horizontal lanes, top to bottom
	HEast   []bool  // a horizontal lane runs left to right
	VCols   []uint8 // columns of the vertical lanes, left to right
	VSouth  []bool  // a vertical lane runs top to bottom
	Quota   uint16  // ships to deliver; 0 is endless
	IvStart uint8   // spawn interval of a lane at the start, in ticks (4 frames)
	IvMin   uint8   // the shortest spawn interval
	Ramp    uint8   // deliveries per one tick shorter interval
	Jitter  uint8   // mask of the random ticks added to an interval
	Turn    uint8   // chance in 256 that a normal ship turns
	Courier uint8   // chance in 256 of a courier
	Barge   uint8   // chance in 256 of a barge
	Flags   uint8
	Limit   uint8 // the longest queue a gate takes without overload
	Seed    uint16
	Star2   uint16
	Star3   uint16
}

// ByteLen is the size of a level's byte form.
const ByteLen = 2 + MaxHLanes + MaxVLanes + 17

// ErrBadLevel is returned for a level that breaks the geometry rules.
var ErrBadLevel = errors.New("bad level")

// Validate checks the lanes fit the screen and the gates stay apart.
func (l *Level) Validate() error {
	if len(l.HRows) < 1 || len(l.HRows) > MaxHLanes || len(l.VCols) < 1 || len(l.VCols) > MaxVLanes {
		return fmt.Errorf("%w: %d horizontal and %d vertical lanes", ErrBadLevel, len(l.HRows), len(l.VCols))
	}
	if len(l.HEast) != len(l.HRows) || len(l.VSouth) != len(l.VCols) {
		return fmt.Errorf("%w: direction lists", ErrBadLevel)
	}
	for i, r := range l.HRows {
		if r < 3 || r > 21 || (i > 0 && r < l.HRows[i-1]+4) {
			return fmt.Errorf("%w: horizontal lane on row %d", ErrBadLevel, r)
		}
	}
	for i, c := range l.VCols {
		if c < 2 || c > 37 || (i > 0 && c < l.VCols[i-1]+4) {
			return fmt.Errorf("%w: vertical lane on column %d", ErrBadLevel, c)
		}
	}
	if l.Seed == 0 || l.IvMin == 0 || l.IvStart < l.IvMin || l.Ramp == 0 || l.Limit == 0 {
		return fmt.Errorf("%w: traffic settings", ErrBadLevel)
	}
	return nil
}

// Bytes is the level as the C64 and the server read it.
func (l *Level) Bytes() []byte {
	b := make([]byte, 0, ByteLen)
	b = append(b, uint8(len(l.HRows)), uint8(len(l.VCols)))
	for i := 0; i < MaxHLanes; i++ {
		v := uint8(0)
		if i < len(l.HRows) {
			v = l.HRows[i]
			if l.HEast[i] {
				v |= 0x80
			}
		}
		b = append(b, v)
	}
	for i := 0; i < MaxVLanes; i++ {
		v := uint8(0)
		if i < len(l.VCols) {
			v = l.VCols[i]
			if l.VSouth[i] {
				v |= 0x80
			}
		}
		b = append(b, v)
	}
	b = append(b, uint8(l.Quota), uint8(l.Quota>>8), l.IvStart, l.IvMin, l.Ramp, l.Jitter, l.Turn,
		l.Courier, l.Barge, l.Flags, l.Limit, uint8(l.Seed), uint8(l.Seed>>8),
		uint8(l.Star2), uint8(l.Star2>>8), uint8(l.Star3), uint8(l.Star3>>8))
	return b
}

// ParseLevel reads the byte form back.
func ParseLevel(b []byte) (*Level, error) {
	if len(b) != ByteLen {
		return nil, fmt.Errorf("%w: %d bytes", ErrBadLevel, len(b))
	}
	l := &Level{}
	nh, nv := int(b[0]), int(b[1])
	if nh > MaxHLanes || nv > MaxVLanes {
		return nil, fmt.Errorf("%w: lane counts", ErrBadLevel)
	}
	for i := 0; i < nh; i++ {
		l.HRows = append(l.HRows, b[2+i]&0x7f)
		l.HEast = append(l.HEast, b[2+i]&0x80 != 0)
	}
	for i := 0; i < nv; i++ {
		l.VCols = append(l.VCols, b[2+MaxHLanes+i]&0x7f)
		l.VSouth = append(l.VSouth, b[2+MaxHLanes+i]&0x80 != 0)
	}
	p := b[2+MaxHLanes+MaxVLanes:]
	w := func(i int) uint16 { return uint16(p[i]) | uint16(p[i+1])<<8 }
	l.Quota = w(0)
	l.IvStart, l.IvMin, l.Ramp, l.Jitter, l.Turn = p[2], p[3], p[4], p[5], p[6]
	l.Courier, l.Barge, l.Flags, l.Limit = p[7], p[8], p[9], p[10]
	l.Seed, l.Star2, l.Star3 = w(11), w(13), w(15)
	return l, l.Validate()
}
