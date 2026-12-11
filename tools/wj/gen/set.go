package gen

import (
	"fmt"
	"sync"

	"warpjunction/wj/sim"
)

// Test is a self-test game: a level, the flips a bot made and how the game ended.
type Test struct {
	Name   string
	Level  *sim.Level
	Flips  []sim.FlipAt
	Result sim.Result
}

// Set is everything the game ships: the campaign, the endless maps and the self-tests.
type Set struct {
	Campaign []*sim.Level
	Endless  []*sim.Level
	Tests    []Test
}

// Build makes the whole set; the levels are made in parallel, each from its own seed.
func Build() (*Set, error) {
	s := &Set{Campaign: make([]*sim.Level, Levels), Endless: make([]*sim.Level, EndlessMaps)}
	errs := make([]error, Levels+EndlessMaps)
	var wg sync.WaitGroup
	for i := 0; i < Levels+EndlessMaps; i++ {
		wg.Add(1)
		go func(i int) {
			defer wg.Done()
			if i < Levels {
				s.Campaign[i], errs[i] = Campaign(i)
			} else {
				s.Endless[i-Levels], errs[i] = Endless(i - Levels)
			}
		}(i)
	}
	wg.Wait()
	for _, err := range errs {
		if err != nil {
			return nil, err
		}
	}
	add := func(name string, l *sim.Level, every int) {
		r, f := Bot{Every: every}.Play(l, MaxFrames)
		s.Tests = append(s.Tests, Test{Name: name, Level: l, Flips: f, Result: r})
	}
	add("LEVEL 1", s.Campaign[0], Reaction(0))
	add("LEVEL 3 IDLE", s.Campaign[2], 0)
	add("LEVEL 8", s.Campaign[7], Reaction(7))
	add("LEVEL 14", s.Campaign[13], Reaction(13))
	add("LEVEL 20", s.Campaign[19], Reaction(19))
	add("ENDLESS 0", s.Endless[0], 20)
	for _, t := range s.Tests {
		if t.Result.Outcome == sim.Running {
			return nil, fmt.Errorf("self-test %s did not end", t.Name)
		}
	}
	return s, nil
}
