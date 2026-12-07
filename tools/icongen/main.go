// Generates the mini3 icon set (PNG + ICO + SVG) into the directory given as argv[1].
//
//   cd tools/icongen && go run . ../../console/portal-ui/public
//
// Colours and shapes are defined below; change them and re-run after a rebrand.
// Icon: petrol rounded square with the teal "storage stack" mark.
package main

import (
	"bytes"
	"encoding/binary"
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
)

var (
	bg     = color.NRGBA{0x0B, 0x2E, 0x36, 0xFF} // petrol
	accent = color.NRGBA{0x0F, 0xA3, 0xA3, 0xFF} // teal
)

const ss = 4 // supersampling factor for anti-aliasing

type rrect struct {
	x, y, w, h, r float64
	c             color.NRGBA
	alpha         float64
}

func inside(px, py float64, q rrect) bool {
	if px < q.x || py < q.y || px > q.x+q.w || py > q.y+q.h {
		return false
	}
	cx := clamp(px, q.x+q.r, q.x+q.w-q.r)
	cy := clamp(py, q.y+q.r, q.y+q.h-q.r)
	dx, dy := px-cx, py-cy
	return dx*dx+dy*dy <= q.r*q.r
}

func clamp(v, lo, hi float64) float64 {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}
	return v
}

// render draws the icon in unit coordinates (0..1) at size n.
func render(n int) *image.NRGBA {
	shapes := []rrect{
		{0, 0, 1, 1, 0.22, bg, 1},
		{0.20, 0.22, 0.60, 0.15, 0.05, accent, 1},
		{0.20, 0.425, 0.60, 0.15, 0.05, accent, 0.75},
		{0.20, 0.63, 0.60, 0.15, 0.05, accent, 0.5},
		// drive indicator lights (petrol dots near the right end of each bar)
		{0.66, 0.265, 0.06, 0.06, 0.03, bg, 1},
		{0.66, 0.47, 0.06, 0.06, 0.03, bg, 1},
		{0.66, 0.675, 0.06, 0.06, 0.03, bg, 1},
	}
	img := image.NewNRGBA(image.Rect(0, 0, n, n))
	for y := 0; y < n; y++ {
		for x := 0; x < n; x++ {
			var r, g, b, a float64
			for sy := 0; sy < ss; sy++ {
				for sx := 0; sx < ss; sx++ {
					px := (float64(x) + (float64(sx)+0.5)/ss) / float64(n)
					py := (float64(y) + (float64(sy)+0.5)/ss) / float64(n)
					// composite shapes back to front ("over")
					var cr, cg, cb, ca float64
					for _, q := range shapes {
						if !inside(px, py, q) {
							continue
						}
						sa := q.alpha
						cr = float64(q.c.R)*sa + cr*(1-sa)
						cg = float64(q.c.G)*sa + cg*(1-sa)
						cb = float64(q.c.B)*sa + cb*(1-sa)
						ca = sa + ca*(1-sa)
					}
					r, g, b, a = r+cr, g+cg, b+cb, a+ca
				}
			}
			k := float64(ss * ss)
			r, g, b, a = r/k, g/k, b/k, a/k
			if a > 0 { // un-premultiply
				r, g, b = r/a, g/a, b/a
			}
			img.SetNRGBA(x, y, color.NRGBA{uint8(r + 0.5), uint8(g + 0.5), uint8(b + 0.5), uint8(a*255 + 0.5)})
		}
	}
	return img
}

func pngBytes(n int) []byte {
	var buf bytes.Buffer
	if err := png.Encode(&buf, render(n)); err != nil {
		panic(err)
	}
	return buf.Bytes()
}

// ico packs PNG images into a .ico container (supported by all current browsers).
func ico(sizes []int) []byte {
	var hdr, data bytes.Buffer
	binary.Write(&hdr, binary.LittleEndian, []uint16{0, 1, uint16(len(sizes))})
	offset := 6 + 16*len(sizes)
	for _, s := range sizes {
		p := pngBytes(s)
		b := byte(s)
		if s >= 256 {
			b = 0
		}
		hdr.Write([]byte{b, b, 0, 0})
		binary.Write(&hdr, binary.LittleEndian, []uint16{1, 32})
		binary.Write(&hdr, binary.LittleEndian, []uint32{uint32(len(p)), uint32(offset)})
		data.Write(p)
		offset += len(p)
	}
	return append(hdr.Bytes(), data.Bytes()...)
}

func main() {
	dir := os.Args[1]
	files := map[string]int{
		"favicon-16x16.png":        16,
		"favicon-32x32.png":        32,
		"favicon-96x96.png":        96,
		"android-icon-36x36.png":   36,
		"android-icon-48x48.png":   48,
		"android-icon-72x72.png":   72,
		"android-icon-96x96.png":   96,
		"android-icon-144x144.png": 144,
		"android-icon-192x192.png": 192,
		"apple-icon-180x180.png":   180,
		"logo192.png":              192,
		"logo512.png":              512,
	}
	for name, n := range files {
		if err := os.WriteFile(filepath.Join(dir, name), pngBytes(n), 0o644); err != nil {
			panic(err)
		}
	}
	if err := os.WriteFile(filepath.Join(dir, "favicon.ico"), ico([]int{16, 24, 32, 64}), 0o644); err != nil {
		panic(err)
	}
	// Vector version for later use (and to hand to a designer as the starting point).
	svg := `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <rect width="100" height="100" rx="22" fill="#0B2E36"/>
  <rect x="20" y="22" width="60" height="15" rx="5" fill="#0FA3A3"/>
  <rect x="20" y="42.5" width="60" height="15" rx="5" fill="#0FA3A3" opacity="0.75"/>
  <rect x="20" y="63" width="60" height="15" rx="5" fill="#0FA3A3" opacity="0.5"/>
  <circle cx="69" cy="29.5" r="3" fill="#0B2E36"/>
  <circle cx="69" cy="50" r="3" fill="#0B2E36"/>
  <circle cx="69" cy="70.5" r="3" fill="#0B2E36"/>
</svg>
`
	if err := os.WriteFile(filepath.Join(dir, "mini3-icon.svg"), []byte(svg), 0o644); err != nil {
		panic(err)
	}
}
