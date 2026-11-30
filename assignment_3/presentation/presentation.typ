// Assignment 3 — 4-slide deck (simple & visual). Build: typst compile presentation.typ Assignment03_Presentation.pdf
#let ink = rgb("#1F2A44")
#let grey = rgb("#8A93A6")
#let light = rgb("#F3F5F9")
#let blue = rgb("#3D6FE0")
#let coral = rgb("#F25F5C")
#let teal = rgb("#2A9D8F")

#set page(width: 33.867cm, height: 19.05cm, margin: (x: 1.8cm, y: 1.4cm), fill: white)
#set text(font: "Avenir Next", size: 19pt, fill: ink)
#set par(leading: 0.6em)

#let slide(num, kicker, title, body) = {
  block(width: 100%, height: 100%)[
    #text(size: 13pt, weight: "semibold", fill: blue, tracking: 1.5pt)[#upper(kicker)]
    #v(-0.3em)
    #text(size: 34pt, weight: "bold")[#title]
    #v(0.5em)
    #body
    #place(bottom + right, text(size: 11pt, fill: grey)[Assignment 3 · Big Data · #num / 4])
  ]
}

#let stat(value, label, color: ink) = box(
  width: 100%, inset: (x: 16pt, y: 13pt), radius: 12pt, fill: light,
)[
  #text(size: 34pt, weight: "bold", fill: color)[#value] \
  #v(-0.4em)
  #text(size: 14.5pt, fill: grey)[#label]
]

#let pill(body, color) = box(inset: (x: 10pt, y: 5pt), radius: 20pt, fill: color.lighten(85%))[
  #text(size: 14pt, weight: "semibold", fill: color)[#body]
]

// ───────────────────────── 1. The question ─────────────────────────
#slide(1, "Parallel matrix multiplication", [Can more threads make $C = A times B$ faster?])[
  #grid(columns: (1.05fr, 1fr), gutter: 1.4cm,
    [
      #text(size: 20pt)[Same $i$-$k$-$j$ algorithm, split across *1 → 16 threads* with OpenMP, plus an optional *ARM NEON SIMD* version.]
      #v(0.8em)
      #grid(columns: (1fr, 1fr), gutter: 12pt,
        stat("8 cores", "Apple M2: 4 fast + 4 slow"),
        stat("64–2048", "matrix size n"),
        stat("1 → 16", "threads p"),
        stat("119 / 119", "correctness tests passed", color: teal),
      )
    ],
    [
      // Row-ownership diagram: each thread writes its own rows of C
      #v(0.3em)
      #text(size: 15pt, fill: grey)[Each thread owns *whole rows* of $C$ → no race conditions, no locks]
      #v(0.4em)
      #let colors = (blue, blue, teal, teal, coral, coral, rgb("#E9B44C"), rgb("#E9B44C"))
      #block(radius: 10pt, clip: true, stroke: 1pt + grey.lighten(50%))[
        #grid(columns: 1, rows: 26pt,
          ..range(8).map(i => block(width: 100%, height: 26pt, fill: colors.at(i).lighten(70%), inset: (x: 12pt))[
            #align(horizon)[#text(size: 13pt, fill: colors.at(i).darken(20%), weight: "semibold")[thread #(calc.quo(i, 2) + 1)] #h(1fr) #text(size: 12pt, fill: grey)[row #(i + 1)]]
          ])
        )
      ]
      #v(0.4em)
      #text(size: 14pt, fill: grey)[Baseline: plain sequential C · median of 5 runs.]
    ],
  )
]

#pagebreak()

// ───────────────────────── 2. Scaling ─────────────────────────
#slide(2, "Results · strong scaling (n = 1024)", [More threads help — up to a point])[
  #grid(columns: (1.55fr, 1fr), gutter: 1cm,
    image("figures/simple_speedup.png", width: 100%),
    [
      #v(0.3em)
      #stat("0.47×", "1 OpenMP thread is ≈2× slower than plain C (runtime overhead)", color: coral)
      #v(8pt)
      #stat("2.24×", "best static speed-up, 8 threads = all physical cores", color: blue)
      #v(8pt)
      #stat("16 > 8", "more threads than cores → slower (2048: 0.66 s → 0.80 s)", color: ink)
    ],
  )
]

#pagebreak()

// ───────────────────────── 3. Scheduling ─────────────────────────
#slide(3, "Results · fast + slow cores", [Equal work is not fair work])[
  #grid(columns: (1fr, 1.1fr), gutter: 1.2cm,
    [
      #pill("static", grey) #h(6pt) every thread gets the same rows → fast cores *finish and wait* for the slow ones.
      #v(0.9em)
      #pill("dynamic, 8", teal) #h(6pt) threads grab 8 rows at a time *when they are free* → fast cores simply do more.
      #v(1.2em)
      #stat("+11.7 %", "29.6 → 33.1 GFLOPS · best speed-up 2.51× (n = 1024, p = 8)", color: teal)
      #v(0.6em)
      #text(size: 14pt, fill: grey)[Not always: at n = 2048 the shared queue costs more than it saves.]
    ],
    image("figures/simple_scheduling.png", width: 92%),
  )
]

#pagebreak()

// ───────────────────────── 4. SIMD + takeaways ─────────────────────────
#slide(4, "Extension · SIMD & conclusions", [The real limit is memory])[
  #grid(columns: (1.15fr, 1fr), gutter: 1cm,
    [
      #image("figures/simple_simd.png", width: 100%)
      #v(-0.4em)
      #text(size: 14pt, fill: grey)[NEON `fmla.2d` does 2 multiply-adds per instruction, yet speed ≈ the same (×0.8–1.07): the loop waits for *data*, not for math.]
    ],
    [
      #v(0.2em)
      #text(size: 22pt, weight: "bold")[Takeaways]
      #v(0.3em)
      #let item(n, color, body) = grid(columns: (34pt, 1fr), gutter: 10pt,
        circle(radius: 14pt, fill: color)[#align(center + horizon, text(fill: white, weight: "bold", size: 15pt)[#n])],
        align(horizon, text(size: 17pt, body)),
      )
      #item(1, coral)[Always measure $p = 1$: the framework itself costs ≈2×.]
      #v(10pt)
      #item(2, blue)[Use *threads = physical cores*; more only adds switching.]
      #v(10pt)
      #item(3, teal)[On fast + slow cores, *dynamic* scheduling balances the load.]
      #v(10pt)
      #item(4, ink)[One machine hits a *memory wall* → next step: distributed computing (Assignment 4).]
    ],
  )
]
