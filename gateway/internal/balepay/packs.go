package balepay

import (
	"sort"
	"strconv"
)

// Pack is one amount of credits on sale.
type Pack struct {
	ID         string // "c1000"
	Credits    int64
	Units      int64 // the same, in Decillion ledger units
	PriceToman int64
	PriceRial  int64 // what Bale is asked for (1 Toman = 10 Rial)
}

// BuildPacks makes the packs on sale. The server owns prices: a client only
// names a pack id, so a tampered request can never change what is charged or credited.
func BuildPacks(tomanPerCredit int64, credits []int64) []Pack {
	seen := map[int64]bool{}
	var out []Pack
	for _, c := range credits {
		if seen[c] || c < 1 {
			continue
		}
		seen[c] = true
		toman := c * tomanPerCredit
		out = append(out, Pack{ID: packID(c), Credits: c, Units: c * UnitsPerCredit, PriceToman: toman, PriceRial: toman * 10})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Credits < out[j].Credits })
	return out
}

func packID(credits int64) string { return "c" + strconv.FormatInt(credits, 10) }

func findPack(packs []Pack, id string) (Pack, bool) {
	for _, p := range packs {
		if p.ID == id {
			return p, true
		}
	}
	return Pack{}, false
}
