// Package gen makes the levels of Warp Junction: lanes from a seed, traffic tuned by bots on the simulator.
package gen

import (
	"fmt"
	"math/rand"
	"sort"

	"warpjunction/wj/sim"
)

// Campaign levels: four star systems of six.
const (
	Systems     = 4
	PerSystem   = 6
	Levels      = Systems * PerSystem
	EndlessMaps = 16
	MaxFrames   = 60000
)

// SystemNames are the star systems of the campaign, in order.
var SystemNames = []string{"KEPLER BRIDGE", "VEGA DOCKS", "HELIOS REACH", "ORION BELT"}

type shape struct{ nh, nv int }

var shapes = []shape{
	{1, 2}, {2, 2}, {2, 2}, {2, 3}, {2, 3}, {3, 3},
	{2, 3}, {3, 3}, {3, 3}, {3, 4}, {3, 4}, {3, 4},
	{3, 3}, {3, 4}, {3, 4}, {4, 4}, {3, 5}, {4, 4},
	{3, 4}, {4, 4}, {4, 4}, {4, 5}, {4, 5}, {4, 5},
}

// layout draws lanes for a shape: rows and columns spread over the screen with some play.
func layout(r *rand.Rand, nh, nv int) ([]uint8, []bool, []uint8, []bool) {
	rows := spread(r, nh, 3, 21, 4)
	cols := spread(r, nv, 2, 37, 5)
	east := make([]bool, nh)
	south := make([]bool, nv)
	for i := range east {
		east[i] = r.Intn(2) == 0
	}
	for i := range south {
		south[i] = r.Intn(2) == 0
	}
	if nh > 1 && allSame(east) {
		east[r.Intn(nh)] = !east[0]
	}
	if nv > 1 && allSame(south) {
		south[r.Intn(nv)] = !south[0]
	}
	return rows, east, cols, south
}

func allSame(b []bool) bool {
	for _, v := range b {
		if v != b[0] {
			return false
		}
	}
	return true
}

// spread places n positions in lo..hi at least minGap apart: the free room is shared out at random.
func spread(r *rand.Rand, n, lo, hi, minGap int) []uint8 {
	slack := (hi - lo) - (n-1)*minGap
	if n == 1 {
		return []uint8{uint8(lo + (hi-lo)/2 + r.Intn(5) - 2)}
	}
	offs := make([]int, n)
	for i := range offs {
		offs[i] = r.Intn(slack + 1)
	}
	sort.Ints(offs)
	mid := slack / 2
	out := make([]uint8, n)
	for i := range out {
		o := (offs[i] + mid*(i+1)/n) / 2
		if i > 0 && o < int(out[i-1])-lo-(i-1)*minGap {
			o = int(out[i-1]) - lo - (i-1)*minGap
		}
		out[i] = uint8(lo + i*minGap + o)
	}
	return out
}

func seed16(r *rand.Rand) uint16 {
	s := uint16(r.Intn(0xffff)) + 1
	return s
}

// Campaign makes level i (0-based) of the campaign.
func Campaign(i int) (*sim.Level, error) {
	r := rand.New(rand.NewSource(int64(1000 + i*7919)))
	sh := shapes[i]
	sys := i / PerSystem
	l := &sim.Level{Quota: uint16(30 + 4*i), Ramp: 6, Jitter: 7, Turn: uint8(50 + 2*i), Limit: 4}
	if i >= 2 {
		l.Courier = 24
	}
	if sys >= 1 {
		l.Barge = 24
	}
	if sys >= 2 {
		l.Flags |= sim.FlagFlare
	}
	if sys >= 3 {
		l.Flags |= sim.FlagMeteor
	}
	for every := Reaction(i); every >= Reaction(i)-15; every -= 5 {
		for try := 0; try < 100; try++ {
			l.HRows, l.HEast, l.VCols, l.VSouth = layout(r, sh.nh, sh.nv)
			l.Seed = seed16(r)
			if tune(l, i, every) {
				return l, l.Validate()
			}
		}
	}
	return nil, fmt.Errorf("level %d: no layout fits the difficulty", i+1)
}

// Reaction is the frames between two decisions of the bot that must win level i: slow early, quick late.
func Reaction(i int) int { return 60 - (i*30)/(Levels-1) }

// tune sets the traffic of level i from its target rate (ships a tick over all lanes), slows it until the
// reference bot wins, and rejects layouts an idle player could win. The star scores come from the bots.
func tune(l *sim.Level, i, every int) bool {
	lanes := len(l.HRows) + len(l.VCols)
	rate := 0.06 + 0.10*float64(i)/float64(Levels-1)
	iv := int(float64(lanes)/rate+0.5) &^ 1
	for ; iv <= 160; iv += 2 {
		setIv(l, iv)
		if allWin(l, every) {
			break
		}
	}
	if iv > 160 {
		return false
	}
	idle, _ := Bot{}.Play(l, MaxFrames)
	if idle.Outcome == sim.Won {
		return false
	}
	ref, _ := Bot{Every: every}.Play(l, MaxFrames)
	best := ref.Score
	for _, e := range []int{10, 16, 24} {
		res, _ := Bot{Every: e}.Play(l, MaxFrames)
		if res.Outcome == sim.Won && res.Score > best {
			best = res.Score
		}
	}
	l.Star2 = ref.Score
	l.Star3 = best + best/20
	return true
}

// Endless makes endless map n: a level with no quota whose traffic grows until it cannot be held.
func Endless(n int) (*sim.Level, error) {
	r := rand.New(rand.NewSource(int64(50000 + n*104729)))
	sh := []shape{{2, 3}, {3, 3}, {3, 4}, {4, 4}}[n%4]
	return endless(r, sh, sim.FlagFlare|sim.FlagMeteor)
}

// Daily makes the daily challenge of a day, given as days since 2026-01-01.
func Daily(day int) (*sim.Level, error) {
	r := rand.New(rand.NewSource(int64(900000 + day*15485863)))
	sh := []shape{{2, 3}, {3, 3}, {3, 4}, {4, 4}, {3, 5}, {4, 5}}[r.Intn(6)]
	return endless(r, sh, sim.FlagFlare|sim.FlagMeteor)
}

func endless(r *rand.Rand, sh shape, flags uint8) (*sim.Level, error) {
	lanes := sh.nh + sh.nv
	l := &sim.Level{Quota: 0, IvStart: uint8(lanes * 14), IvMin: uint8(lanes * 3), Ramp: 4, Jitter: 7, Turn: 70,
		Courier: 24, Barge: 24, Flags: flags, Limit: 4}
	for try := 0; try < 200; try++ {
		l.HRows, l.HEast, l.VCols, l.VSouth = layout(r, sh.nh, sh.nv)
		l.Seed = seed16(r)
		res, _ := Bot{Every: 30}.Play(l, MaxFrames)
		if res.Delivered >= 100 && res.Outcome == sim.Lost {
			l.Star2 = res.Score
			best := res.Score
			for _, e := range []int{10, 16, 24} {
				b, _ := Bot{Every: e}.Play(l, MaxFrames)
				if b.Score > best {
					best = b.Score
				}
			}
			l.Star3 = best
			return l, l.Validate()
		}
	}
	return nil, fmt.Errorf("no endless layout")
}

func setIv(l *sim.Level, iv int) {
	l.IvStart = uint8(iv)
	l.IvMin = uint8(iv * 2 / 3)
	if l.IvMin < 4 {
		l.IvMin = 4
	}
}

func allWin(l *sim.Level, every int) bool {
	for _, e := range []int{every, every + 6} {
		res, _ := Bot{Every: e}.Play(l, MaxFrames)
		if res.Outcome != sim.Won {
			return false
		}
	}
	return true
}
