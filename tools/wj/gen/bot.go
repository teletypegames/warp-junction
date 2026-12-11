package gen

import "warpjunction/wj/sim"

// Hold is how long the bot keeps a gate before it flips it again, unless the open side is empty.
const Hold = 60

// Bot plays a level like an attentive player: every few frames it flips the one gate whose closed side has the
// longest queue compared to its open side, and gives a flipped gate time to empty its queue.
type Bot struct {
	Every int // frames between two decisions; 0 never flips
}

// Play runs the level to the end (or maxFrames) and returns the result and the flips it made.
func (b Bot) Play(l *sim.Level, maxFrames int) (sim.Result, []sim.FlipAt) {
	g := sim.NewGame(l)
	var flips []sim.FlipAt
	last := make([]int, len(g.Gates))
	for i := range last {
		last[i] = -Hold
	}
	for g.Outcome == sim.Running && int(g.Frame) < maxFrames {
		if b.Every > 0 && int(g.Frame)%b.Every == 0 {
			if gi, ok := b.pick(g, last); ok && g.Flip(gi) {
				last[gi] = int(g.Frame)
				flips = append(flips, sim.FlipAt{Frame: g.Frame, Gate: gi})
			}
		}
		g.Step()
	}
	return g.Result(), flips
}

func (b Bot) pick(g *sim.Game, last []int) (uint8, bool) {
	best, bi := 0, -1
	for i := range g.Gates {
		gt := &g.Gates[i]
		if gt.Timer != 0 {
			continue
		}
		open := int(gt.Q[gt.Open])
		closed := int(gt.Q[1-gt.Open])
		if closed == 0 {
			continue
		}
		d := closed - open
		if open == 0 {
			d += 3
		} else if int(g.Frame)-last[i] < Hold {
			continue
		}
		if d > 1 && d > best {
			best, bi = d, i
		}
	}
	if bi < 0 {
		return 0, false
	}
	return uint8(bi), true
}
