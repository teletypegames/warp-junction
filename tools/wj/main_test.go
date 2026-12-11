package main

import (
	"encoding/hex"
	"fmt"
	"testing"

	"warpjunction/wj/gen"
)

func TestVerifyAcceptsABotGame(t *testing.T) {
	l, err := gen.Endless(3)
	if err != nil {
		t.Fatal(err)
	}
	r, flips := gen.Bot{Every: 20}.Play(l, gen.MaxFrames)
	raw := []byte{}
	for _, f := range flips {
		raw = append(raw, uint8(f.Frame), uint8(f.Frame>>8), f.Gate)
	}
	v := check(fmt.Sprintf("endless 3 %d %s", r.Frame, hex.EncodeToString(raw)))
	if !v.OK || v.Score != r.Score {
		t.Fatalf("verdict %+v, bot result %+v", v, r)
	}
	v = check(fmt.Sprintf("endless 3 %d %s", r.Frame+1, hex.EncodeToString(raw)))
	if v.OK {
		t.Fatal("a wrong end frame passed")
	}
}

func TestVerifyRejectsJunk(t *testing.T) {
	for _, line := range []string{"", "daily x 10 00", "endless 99 10 ", "endless 0 10 zz", "endless 0 10 0102"} {
		if v := check(line); v.OK {
			t.Fatalf("%q passed", line)
		}
	}
}

func TestVerifyTakesAGameWithoutFlips(t *testing.T) {
	l, err := gen.Endless(0)
	if err != nil {
		t.Fatal(err)
	}
	r, _ := gen.Bot{Every: 1 << 30}.Play(l, gen.MaxFrames)
	v := check(fmt.Sprintf("endless 0 %d -", r.Frame))
	if !v.OK || v.Score != r.Score {
		t.Fatalf("verdict %+v, idle result %+v", v, r)
	}
}
