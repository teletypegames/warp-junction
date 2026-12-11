// Command wj makes the levels of Warp Junction and checks replays.
//
//	wj [-root dir] generate   writes levels/levels.asm and levels/selftest.asm
//	wj [-root dir] check      fails when the generated files are not what generate writes
//	wj report                 plays every level with the bots and prints the numbers
//	wj level daily|endless N  prints a level's bytes in hex (daily: days since 2026-01-01)
//	wj verify                 reads "daily|endless N ENDFRAME HEXFLIPS" lines on stdin, prints JSON results
package main

import (
	"bufio"
	"encoding/hex"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	"warpjunction/wj/gen"
	"warpjunction/wj/sim"
)

func main() {
	root := flag.String("root", ".", "the game's folder")
	flag.Usage = func() {
		fmt.Fprintln(os.Stderr, "usage: wj [-root dir] generate|check|report|level|verify")
		flag.PrintDefaults()
	}
	flag.Parse()
	if flag.NArg() < 1 {
		flag.Usage()
		os.Exit(2)
	}
	var err error
	switch flag.Arg(0) {
	case "generate", "check":
		err = files(*root, flag.Arg(0) == "check")
	case "report":
		err = report()
	case "level":
		err = level(flag.Args()[1:])
	case "verify":
		err = verify()
	default:
		flag.Usage()
		os.Exit(2)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func files(root string, check bool) error {
	set, err := gen.Build()
	if err != nil {
		return err
	}
	out := map[string]string{
		filepath.Join(root, "levels", "levels.asm"):   levelsAsm(set),
		filepath.Join(root, "levels", "selftest.asm"): selftestAsm(set),
	}
	bad := false
	for p, c := range out {
		if check {
			old, err := os.ReadFile(p)
			if err != nil || string(old) != c {
				fmt.Fprintf(os.Stderr, "%s is not what the generator writes: run make levels\n", p)
				bad = true
			}
			continue
		}
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(p, []byte(c), 0o644); err != nil {
			return err
		}
	}
	if bad {
		return fmt.Errorf("generated files out of date")
	}
	fmt.Printf("%d campaign levels, %d endless maps, %d self-tests\n", len(set.Campaign), len(set.Endless), len(set.Tests))
	return nil
}

func report() error {
	set, err := gen.Build()
	if err != nil {
		return err
	}
	for i, l := range set.Campaign {
		r, f := gen.Bot{Every: gen.Reaction(i)}.Play(l, gen.MaxFrames)
		fmt.Printf("level %2d  %dx%d  interval %3d..%3d  quota %3d  bot: %5d frames %4d points %3d flips  stars %d/%d\n",
			i+1, len(l.HRows), len(l.VCols), l.IvStart, l.IvMin, l.Quota, r.Frame, r.Score, len(f), l.Star2, l.Star3)
	}
	for i, l := range set.Endless {
		r, _ := gen.Bot{Every: 20}.Play(l, gen.MaxFrames)
		fmt.Printf("endless %2d  %dx%d  bot: %5d frames %4d points %3d ships\n", i, len(l.HRows), len(l.VCols), r.Frame, r.Score, r.Delivered)
	}
	return nil
}

func pick(kind, n string) (*sim.Level, error) {
	i, err := strconv.Atoi(n)
	if err != nil || i < 0 {
		return nil, fmt.Errorf("bad level number %q", n)
	}
	switch kind {
	case "daily":
		return gen.Daily(i)
	case "endless":
		if i >= gen.EndlessMaps {
			return nil, fmt.Errorf("no endless map %d", i)
		}
		return gen.Endless(i)
	}
	return nil, fmt.Errorf("unknown level kind %q", kind)
}

func level(args []string) error {
	if len(args) != 2 {
		return fmt.Errorf("usage: wj level daily|endless N")
	}
	l, err := pick(args[0], args[1])
	if err != nil {
		return err
	}
	fmt.Println(hex.EncodeToString(l.Bytes()))
	return nil
}

type verdict struct {
	OK        bool   `json:"ok"`
	Error     string `json:"error,omitempty"`
	Score     uint16 `json:"score"`
	Delivered uint16 `json:"delivered"`
	Frame     uint16 `json:"frame"`
}

// verify replays submitted games. A replay is valid when the game ends exactly on the frame the player's
// machine reported.
func verify() error {
	in := bufio.NewScanner(os.Stdin)
	in.Buffer(make([]byte, 64*1024), 64*1024)
	enc := json.NewEncoder(os.Stdout)
	for in.Scan() {
		if err := enc.Encode(check(in.Text())); err != nil {
			return err
		}
	}
	return in.Err()
}

func check(line string) verdict {
	f := strings.Fields(line)
	if len(f) != 4 {
		return verdict{Error: "fields"}
	}
	l, err := pick(f[0], f[1])
	if err != nil {
		return verdict{Error: "level"}
	}
	end, err := strconv.Atoi(f[2])
	if err != nil || end <= 0 || end > 0xffff {
		return verdict{Error: "frame"}
	}
	if f[3] == "-" {
		f[3] = ""
	}
	raw, err := hex.DecodeString(f[3])
	if err != nil || len(raw)%3 != 0 {
		return verdict{Error: "flips"}
	}
	flips := make([]sim.FlipAt, 0, len(raw)/3)
	prev := -1
	for i := 0; i < len(raw); i += 3 {
		fr := int(raw[i]) | int(raw[i+1])<<8
		if fr < prev {
			return verdict{Error: "order"}
		}
		prev = fr
		flips = append(flips, sim.FlipAt{Frame: uint16(fr), Gate: raw[i+2]})
	}
	r := sim.Play(l, flips, end)
	if r.Outcome == sim.Running || int(r.Frame) != end {
		return verdict{Error: "mismatch", Frame: r.Frame}
	}
	return verdict{OK: true, Score: r.Score, Delivered: r.Delivered, Frame: r.Frame}
}
