package sim

import "testing"

func testLevel() *Level {
	return &Level{HRows: []uint8{7, 15}, HEast: []bool{true, false}, VCols: []uint8{12, 27}, VSouth: []bool{true, false},
		Quota: 40, IvStart: 40, IvMin: 26, Ramp: 6, Jitter: 7, Turn: 80, Courier: 30, Barge: 30,
		Flags: FlagFlare | FlagMeteor, Limit: 4, Seed: 0x1234, Star2: 500, Star3: 700}
}

func TestRngSequence(t *testing.T) {
	r := Rng{1}
	want := []uint8{0x81, 0x21, 0x99, 0x0b, 0x9e}
	for i, w := range want {
		if got := r.Next(); got != w {
			t.Fatalf("step %d: got %#x, want %#x (state %#x)", i, got, w, r.S)
		}
	}
}

func TestLevelBytesRoundTrip(t *testing.T) {
	l := testLevel()
	b := l.Bytes()
	if len(b) != ByteLen {
		t.Fatalf("%d bytes, want %d", len(b), ByteLen)
	}
	back, err := ParseLevel(b)
	if err != nil {
		t.Fatal(err)
	}
	if string(back.Bytes()) != string(b) {
		t.Fatal("round trip changed the level")
	}
}

func TestValidateRejectsCloseLanes(t *testing.T) {
	l := testLevel()
	l.HRows = []uint8{7, 9}
	if l.Validate() == nil {
		t.Fatal("lanes two rows apart passed")
	}
}

func TestIdleLoses(t *testing.T) {
	r := Play(testLevel(), nil, 60000)
	if r.Outcome != Lost {
		t.Fatalf("an idle game ended %d", r.Outcome)
	}
}

func TestPlayIsDeterministic(t *testing.T) {
	flips := []FlipAt{{100, 0}, {300, 3}, {301, 3}, {500, 1}, {900, 2}}
	a := Play(testLevel(), flips, 60000)
	b := Play(testLevel(), flips, 60000)
	if a != b {
		t.Fatalf("%+v != %+v", a, b)
	}
}

func TestFlipIgnoredWhileFlipping(t *testing.T) {
	g := NewGame(testLevel())
	if !g.Flip(0) {
		t.Fatal("first flip refused")
	}
	if g.Flip(0) {
		t.Fatal("a flipping gate took another flip")
	}
	for i := 0; i < SwitchTime; i++ {
		g.Step()
	}
	if g.Gates[0].Timer != 0 || g.Gates[0].Open != 1 {
		t.Fatalf("gate after the flip: %+v", g.Gates[0])
	}
}

func TestShipsKeepTheirDistance(t *testing.T) {
	g := NewGame(testLevel())
	for g.Outcome == Running && g.Frame < 3000 {
		if g.Frame%40 == 0 {
			g.Flip(uint8(g.Frame/40) % uint8(len(g.Gates)))
		}
		g.Step()
		for li, ln := range g.Lanes {
			for k := 1; k < len(ln.Ships); k++ {
				a, b := g.Ships[ln.Ships[k-1]], g.Ships[ln.Ships[k]]
				if int(b.D)+int(b.Len) > int(a.D) {
					t.Fatalf("frame %d lane %d: ships overlap (%d+%d > %d)", g.Frame, li, b.D, b.Len, a.D)
				}
			}
		}
	}
}
