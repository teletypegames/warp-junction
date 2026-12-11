// Package sim is the rule book of Warp Junction. The C64 runs the same rules frame by frame with the same
// numbers, so a replay (a level and the frames its gates were flipped) gives the same game on both.
package sim

// Rule constants.
const (
	Gap         = 4   // units between a ship and the one ahead
	SwitchTime  = 25  // frames a gate is closed both ways while it flips
	FlareSwitch = 75  // the same during a solar flare
	MeterMax    = 48  // a full overload meter collapses the gate
	MaxShips    = 48  // ships alive at once
	MaxPending  = 9   // ships waiting off screen at an entry
	FlareTicks  = 125 // a flare lasts this many ticks
	MeteorTicks = 63  // a meteor swarm closes a lane this many ticks
	FlareFirst  = 150 // ticks before the first flare
	MeteorFirst = 200
	FlareEvery  = 200 // ticks between flares, plus up to 127
	MeteorEvery = 250
	NoGate      = 0xff
)

// Points.
const (
	PointsNormal  = 10
	PointsCourier = 25
	PointsBarge   = 40
	PointsGreen   = 15 // a ship that never stopped and passed two gates or more
)

// Outcome of a game.
const (
	Running = 0
	Won     = 1
	Lost    = 2
)

// Ship is one ship on a lane.
type Ship struct {
	Used    bool
	Lane    uint8
	D       uint8 // rear of the ship, units from the lane's entry
	Len     uint8
	Type    uint8
	NG      uint8 // index (on the lane) of the next gate the ship has not entered
	Turn    uint8 // index (on the lane) of the gate where it turns, or NoGate
	Waiting bool
	Stopped bool // it has stopped at least once
	Passed  uint8
	Stamp   uint8
}

// Gate is a jump gate where a horizontal and a vertical lane cross.
type Gate struct {
	Open    uint8 // 0: the horizontal lane may pass, 1: the vertical one
	Timer   uint8 // frames left of a flip
	Occ     bool  // a ship is inside the gate cell
	Meter   uint8
	Flare   uint8 // ticks of solar flare left
	Q       [2]uint8
	Courier bool // a courier waits for it
}

// Lane is a one-way hyperspace lane.
type Lane struct {
	Axis    uint8 // 0 horizontal, 1 vertical
	Len     uint8 // units
	Ships   []uint8
	Gates   []uint8 // global gate indexes in the order the lane meets them
	GPos    []uint8 // where the gate cells start, in lane units
	Spawn   uint8   // ticks to the next ship
	Pending uint8
	Frozen  uint8 // ticks of meteor swarm left
}

// Game is the state of a level being played.
type Game struct {
	L         *Level
	R         Rng
	Frame     uint16
	Ships     [MaxShips]Ship
	Gates     []Gate
	Lanes     []Lane
	Iv        uint8
	RampCnt   uint8
	FlareCD   uint8
	MeteorCD  uint8
	Delivered uint16
	Score     uint16
	Outcome   uint8
	Exits     int // ships that left the screen, for the display
}

// NewGame sets up a level for play.
func NewGame(l *Level) *Game {
	g := &Game{L: l, R: Rng{l.Seed}, Iv: l.IvStart, FlareCD: FlareFirst, MeteorCD: MeteorFirst}
	nh, nv := len(l.HRows), len(l.VCols)
	g.Gates = make([]Gate, nh*nv)
	for h := 0; h < nh; h++ {
		ln := Lane{Axis: 0, Len: HLaneLen}
		for k := 0; k < nv; k++ {
			v := k
			if !l.HEast[h] {
				v = nv - 1 - k
			}
			ln.Gates = append(ln.Gates, uint8(h*nv+v))
			c := l.VCols[v]
			pos := 4 * int(c)
			if !l.HEast[h] {
				pos = HLaneLen - 4*int(c) - 4
			}
			ln.GPos = append(ln.GPos, uint8(pos))
		}
		g.Lanes = append(g.Lanes, ln)
	}
	for v := 0; v < nv; v++ {
		ln := Lane{Axis: 1, Len: VLaneLen}
		for k := 0; k < nh; k++ {
			h := k
			if !l.VSouth[v] {
				h = nh - 1 - k
			}
			ln.Gates = append(ln.Gates, uint8(h*nv+v))
			r := int(l.HRows[h]) - FirstRow
			pos := 4 * r
			if !l.VSouth[v] {
				pos = VLaneLen - 4*r - 4
			}
			ln.GPos = append(ln.GPos, uint8(pos))
		}
		g.Lanes = append(g.Lanes, ln)
	}
	for i := range g.Lanes {
		g.Lanes[i].Spawn = (g.R.Next() & 15) + 1
	}
	return g
}

// Flip asks gate gi to change its polarity. It reports whether the gate took it (a flipping gate does not).
func (g *Game) Flip(gi uint8) bool {
	gt := &g.Gates[gi]
	if gt.Timer != 0 {
		return false
	}
	gt.Open ^= 1
	gt.Timer = SwitchTime
	if gt.Flare > 0 {
		gt.Timer = FlareSwitch
	}
	return true
}

// Step plays one frame. Flips for this frame are made before it.
func (g *Game) Step() {
	if g.Outcome != Running {
		return
	}
	for i := range g.Gates {
		gt := &g.Gates[i]
		if gt.Timer > 0 && !(gt.Timer == 1 && gt.Occ) {
			gt.Timer--
		}
		gt.Occ = false
		gt.Q = [2]uint8{}
		gt.Courier = false
	}
	stamp := uint8(g.Frame)
	for li := range g.Lanes {
		k := 0
		for k < len(g.Lanes[li].Ships) {
			si := g.Lanes[li].Ships[k]
			s := &g.Ships[si]
			if s.Stamp == stamp {
				k++
				continue
			}
			s.Stamp = stamp
			if g.moveShip(uint8(li), k, si) {
				k++
			}
		}
	}
	if g.Frame&3 == 0 {
		g.tick()
	}
	g.pending()
	if g.Frame&7 == 0 {
		g.meters()
	}
	for i := range g.Gates {
		if g.Gates[i].Meter >= MeterMax {
			g.Outcome = Lost
		}
	}
	if g.Outcome == Running && g.L.Quota != 0 && g.Delivered >= g.L.Quota {
		g.Outcome = Won
		bonus := uint16(0)
		for i := range g.Gates {
			bonus += uint16(MeterMax - g.Gates[i].Meter)
		}
		g.addScore(bonus)
	}
	g.Frame++
	if g.Frame == 0xffff && g.Outcome == Running {
		g.Outcome = Lost
	}
}

func (g *Game) addScore(n uint16) {
	if uint32(g.Score)+uint32(n) > 0xffff {
		g.Score = 0xffff
		return
	}
	g.Score += n
}

func moves(t uint8, frame uint16) bool {
	switch t {
	case Courier:
		return true
	case Barge:
		return frame&3 == 0
	}
	return frame&1 == 0
}

// moveShip moves ship si, the k-th on lane li. It reports false when the ship left the lane (removed or turned).
func (g *Game) moveShip(li uint8, k int, si uint8) bool {
	ln := &g.Lanes[li]
	s := &g.Ships[si]
	if ln.Frozen == 0 && moves(s.Type, g.Frame) {
		limit := int(ln.Len)
		if k > 0 {
			limit = int(g.Ships[ln.Ships[k-1]].D) - Gap
		}
		if int(s.NG) < len(ln.Gates) {
			gt := &g.Gates[ln.Gates[s.NG]]
			if !(gt.Open == ln.Axis && gt.Timer == 0) && int(ln.GPos[s.NG]) < limit {
				limit = int(ln.GPos[s.NG])
			}
		}
		if s.Turn != NoGate && s.Turn < s.NG && int(ln.GPos[s.Turn])+int(s.Len) < limit {
			limit = int(ln.GPos[s.Turn]) + int(s.Len)
		}
		if int(s.D)+int(s.Len)+1 <= limit {
			s.D++
			s.Waiting = false
		} else {
			s.Waiting = true
			s.Stopped = true
		}
		if int(s.NG) < len(ln.Gates) && int(s.D)+int(s.Len) > int(ln.GPos[s.NG]) {
			s.NG++
			s.Passed++
		}
	} else if ln.Frozen > 0 {
		s.Waiting = true
		s.Stopped = true
	}
	if s.Turn != NoGate && s.Turn < s.NG && s.D == ln.GPos[s.Turn] {
		if g.turn(li, k, si) {
			return false
		}
	}
	if int(s.D)+int(s.Len) >= int(ln.Len) {
		g.exit(li, k, si)
		return false
	}
	g.count(ln, s)
	return true
}

func (g *Game) count(ln *Lane, s *Ship) {
	if s.Waiting && int(s.NG) < len(ln.Gates) {
		gt := &g.Gates[ln.Gates[s.NG]]
		if gt.Q[ln.Axis] < 255 {
			gt.Q[ln.Axis]++
		}
		if s.Type == Courier {
			gt.Courier = true
		}
	}
	if s.NG > 0 && int(s.D) < int(ln.GPos[s.NG-1])+4 {
		g.Gates[ln.Gates[s.NG-1]].Occ = true
	}
}

func (g *Game) cross(li uint8, k uint8) uint8 {
	nh := len(g.L.HRows)
	ln := &g.Lanes[li]
	gi := int(ln.Gates[k])
	if ln.Axis == 0 {
		return uint8(nh + gi%len(g.L.VCols))
	}
	return uint8(gi / len(g.L.VCols))
}

// turn moves a ship that stands in its turning gate onto the crossing lane, if there is room ahead there.
func (g *Game) turn(li uint8, k int, si uint8) bool {
	s := &g.Ships[si]
	ln := &g.Lanes[li]
	gi := ln.Gates[s.Turn]
	ti := g.cross(li, s.Turn)
	tl := &g.Lanes[ti]
	idx := 0
	for idx < len(tl.Gates) && tl.Gates[idx] != gi {
		idx++
	}
	pos := tl.GPos[idx]
	j := 0
	for j < len(tl.Ships) && g.Ships[tl.Ships[j]].D >= pos {
		j++
	}
	if j > 0 && int(g.Ships[tl.Ships[j-1]].D) < int(pos)+int(s.Len)+Gap {
		return false
	}
	ln.Ships = append(ln.Ships[:k], ln.Ships[k+1:]...)
	tl.Ships = append(tl.Ships, 0)
	copy(tl.Ships[j+1:], tl.Ships[j:])
	tl.Ships[j] = si
	s.Lane = ti
	s.D = pos
	s.NG = uint8(idx) + 1
	s.Turn = NoGate
	g.count(tl, s)
	return true
}

func (g *Game) exit(li uint8, k int, si uint8) {
	ln := &g.Lanes[li]
	s := &g.Ships[si]
	ln.Ships = append(ln.Ships[:k], ln.Ships[k+1:]...)
	pts := uint16(PointsNormal)
	switch s.Type {
	case Courier:
		pts = PointsCourier
	case Barge:
		pts = PointsBarge
	}
	if !s.Stopped && s.Passed >= 2 {
		pts += PointsGreen
	}
	g.addScore(pts)
	s.Used = false
	g.Exits++
	if g.Delivered < 0xffff {
		g.Delivered++
	}
	g.RampCnt++
	if g.RampCnt >= g.L.Ramp {
		g.RampCnt = 0
		if g.Iv > g.L.IvMin {
			g.Iv--
		}
	}
}

func (g *Game) tick() {
	if g.L.Flags&FlagFlare != 0 {
		g.FlareCD--
		if g.FlareCD == 0 {
			gi := g.R.Below(uint8(len(g.Gates)))
			g.Gates[gi].Flare = FlareTicks
			g.FlareCD = FlareEvery + (g.R.Next() & 127)
		}
	}
	for i := range g.Gates {
		if g.Gates[i].Flare > 0 {
			g.Gates[i].Flare--
		}
	}
	if g.L.Flags&FlagMeteor != 0 {
		g.MeteorCD--
		if g.MeteorCD == 0 {
			li := g.R.Below(uint8(len(g.Lanes)))
			g.Lanes[li].Frozen = MeteorTicks
			g.MeteorCD = MeteorEvery + (g.R.Next() & 127)
		}
	}
	for li := range g.Lanes {
		ln := &g.Lanes[li]
		if ln.Frozen > 0 {
			ln.Frozen--
		}
		if ln.Spawn > 0 {
			ln.Spawn--
		}
		if ln.Spawn == 0 {
			if ln.Pending < MaxPending {
				ln.Pending++
			}
			ln.Spawn = g.Iv + (g.R.Next() & g.L.Jitter)
		}
		if ln.Pending > 0 && ln.Frozen == 0 {
			g.spawn(uint8(li))
		}
	}
}

func (g *Game) spawn(li uint8) {
	ln := &g.Lanes[li]
	if n := len(ln.Ships); n > 0 && g.Ships[ln.Ships[n-1]].D < 8+Gap {
		return
	}
	si := -1
	for i := range g.Ships {
		if !g.Ships[i].Used {
			si = i
			break
		}
	}
	if si < 0 {
		return
	}
	r := g.R.Next()
	t := uint8(Normal)
	if r < g.L.Courier {
		t = Courier
	} else if int(r) < int(g.L.Courier)+int(g.L.Barge) {
		t = Barge
	}
	s := Ship{Used: true, Lane: li, Type: t, Len: 4, Turn: NoGate, Stamp: uint8(g.Frame)}
	if t == Barge {
		s.Len = 8
	}
	if t == Normal && g.R.Next() < g.L.Turn {
		s.Turn = g.R.Below(uint8(len(ln.Gates)))
	}
	g.Ships[si] = s
	ln.Ships = append(ln.Ships, uint8(si))
	ln.Pending--
}

// pending adds the ships waiting off screen to the queue of their lane's first gate.
func (g *Game) pending() {
	for li := range g.Lanes {
		ln := &g.Lanes[li]
		if ln.Pending > 0 {
			gt := &g.Gates[ln.Gates[0]]
			q := uint16(gt.Q[ln.Axis]) + uint16(ln.Pending)
			if q > 255 {
				q = 255
			}
			gt.Q[ln.Axis] = uint8(q)
		}
	}
}

func (g *Game) meters() {
	for i := range g.Gates {
		gt := &g.Gates[i]
		q := gt.Q[0]
		if gt.Q[1] > q {
			q = gt.Q[1]
		}
		m := int(gt.Meter)
		if q > g.L.Limit {
			m += int(q - g.L.Limit)
		} else if m > 0 {
			m--
		}
		if gt.Courier {
			m += 2
		}
		if m > MeterMax {
			m = MeterMax
		}
		gt.Meter = uint8(m)
	}
}

// Flip is a gate flip at a frame, the unit of a replay.
type FlipAt struct {
	Frame uint16
	Gate  uint8
}

// Result is how a replay ended.
type Result struct {
	Outcome   uint8
	Frame     uint16
	Score     uint16
	Delivered uint16
	Rng       uint16
}

// Play runs a level with the given flips until it ends or the flips run out and maxFrames pass.
func Play(l *Level, flips []FlipAt, maxFrames int) Result {
	g := NewGame(l)
	fi := 0
	for g.Outcome == Running && int(g.Frame) < maxFrames {
		for fi < len(flips) && flips[fi].Frame == g.Frame {
			if int(flips[fi].Gate) < len(g.Gates) {
				g.Flip(flips[fi].Gate)
			}
			fi++
		}
		g.Step()
	}
	return g.Result()
}

// Result reports the state of the game.
func (g *Game) Result() Result {
	return Result{g.Outcome, g.Frame, g.Score, g.Delivered, g.R.S}
}
