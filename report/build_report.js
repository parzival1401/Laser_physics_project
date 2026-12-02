// Builds report/Laser_Cavity_Simulation_Report.docx. Needs the npm "docx" package.
// Usage: node report/build_report.js . report/Laser_Cavity_Simulation_Report.docx
const fs = require("fs");
const path = require("path");
const {
  Document, Packer, Paragraph, TextRun, ImageRun, Table, TableRow, TableCell,
  AlignmentType, HeadingLevel, WidthType, ShadingType, BorderStyle, LevelFormat,
  Footer, PageNumber, TabStopType,
} = require("docx");

const ROOT = process.argv[2];
const OUT = process.argv[3];
const FONT = "Calibri";
const MATH = "Cambria Math";
const TEXT_W = 9360; // 6.5 in in DXA
const ACCENT = "1F4E79";

// ── text helpers ──────────────────────────────────────────────
// Inline markup: *italic*, **bold**, _{sub}, ^{sup}
function runs(s, base = {}) {
  const out = [];
  const re = /(\*\*[^*]+\*\*|\*[^*]+\*|_\{[^}]+\}|\^\{[^}]+\})/g;
  let last = 0, m;
  while ((m = re.exec(s)) !== null) {
    if (m.index > last) out.push(new TextRun({ text: s.slice(last, m.index), ...base }));
    const t = m[0];
    if (t.startsWith("**")) out.push(new TextRun({ text: t.slice(2, -2), bold: true, ...base }));
    else if (t.startsWith("*")) out.push(new TextRun({ text: t.slice(1, -1), italics: true, ...base }));
    else if (t.startsWith("_{")) out.push(new TextRun({ text: t.slice(2, -1), subScript: true, ...base }));
    else out.push(new TextRun({ text: t.slice(2, -1), superScript: true, ...base }));
    last = m.index + t.length;
  }
  if (last < s.length) out.push(new TextRun({ text: s.slice(last), ...base }));
  return out;
}
const P = (s, opts = {}) => new Paragraph({ children: runs(s), spacing: { after: 120, line: 276 }, ...opts });
const H1 = (s) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(s)] });
const H2 = (s) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(s)] });
const Bullet = (s) => new Paragraph({ numbering: { reference: "bullets", level: 0 }, children: runs(s),
  spacing: { after: 80, line: 276 } });
const Eq = (s) => new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 60, after: 120 },
  children: runs(s, { font: MATH }) });

// ── figures ───────────────────────────────────────────────────
let figN = 0;
function Figure(file, pxW, pxH, caption, inches = 6.5) {
  figN += 1;
  const w = Math.round(96 * inches), h = Math.round(w * pxH / pxW); // 96 px/in
  return [
    new Paragraph({ alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 120, after: 60 },
      children: [new ImageRun({ type: "png", data: fs.readFileSync(path.join(ROOT, "figures", file)),
        transformation: { width: w, height: h },
        altText: { title: `Figure ${figN}`, description: caption, name: file } })] }),
    new Paragraph({ spacing: { after: 200 }, children: [
      new TextRun({ text: `Figure ${figN}. `, bold: true, size: 20 }), ...runs(caption, { size: 20 })] }),
  ];
}

// ── tables ────────────────────────────────────────────────────
let tabN = 0;
const border = { style: BorderStyle.SINGLE, size: 4, color: "BFBFBF" };
const borders = { top: border, bottom: border, left: border, right: border };
function Tbl(caption, header, rows, widths) {
  tabN += 1;
  const total = widths.reduce((a, b) => a + b, 0);
  const cell = (s, w, head, first) => new TableCell({
    borders, width: { size: w, type: WidthType.DXA },
    shading: head ? { fill: "DCE6F1", type: ShadingType.CLEAR, color: "auto" } : undefined,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: [new Paragraph({ alignment: first ? AlignmentType.LEFT : AlignmentType.LEFT,
      children: runs(s, { size: 20, bold: head || undefined }) })],
  });
  return [
    new Paragraph({ keepNext: true, spacing: { before: 120, after: 60 }, children: [
      new TextRun({ text: `Table ${tabN}. `, bold: true, size: 20 }), ...runs(caption, { size: 20 })] }),
    new Table({
      width: { size: total, type: WidthType.DXA }, columnWidths: widths,
      rows: [
        new TableRow({ tableHeader: true, children: header.map((h, i) => cell(h, widths[i], true, i === 0)) }),
        ...rows.map(r => new TableRow({ cantSplit: true, children: r.map((c, i) => cell(c, widths[i], false, i === 0)) })),
      ],
    }),
    new Paragraph({ spacing: { after: 120 }, children: [] }),
  ];
}

// ── content ───────────────────────────────────────────────────
const body = [
  new Paragraph({ heading: HeadingLevel.TITLE, children: [new TextRun("Simulation of a Kerr-Lens Mode-Locked Laser in Space and Time")] }),
  new Paragraph({ spacing: { after: 60 }, children: [new TextRun({ text: "[Name]  ·  [Course]  ·  [Instructor]  ·  [Date]", color: "595959" })] }),
  new Paragraph({ spacing: { after: 240 }, border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: ACCENT, space: 4 } }, children: [] }),

  H1("Summary"),
  P("This report describes a numerical simulation of a Kerr-lens mode-locked laser cavity built with ray-transfer (ABCD) matrices. The cavity is simulated in space, tracking the Gaussian beam radius; in time, tracking the Gaussian pulse duration through the space–time analogy; and with both coupled through the Kerr effect in the crystal. The code reproduces the reference cavity matrix and stability ranges given in the project slides. In the main configuration the beam and the pulse oscillate around a self-consistent steady state (beam radius 713 µm at the flat mirror, pulse duration 359 fs in the crystal) instead of converging to it. In the extra-credit configuration, which sits close to the edge of its stability range, the beam diverges after about 1,350 round trips when the pulse duration is held fixed, and the pulse broadens without limit when space and time are coupled."),

  H1("1. What was done"),
  P("The project slides define a complete simulation of a mode-locked laser in three parts, plus an extra-credit variation:"),
  Bullet("**Part I, cavity in space.** Build the round-trip ABCD matrix of the cavity with the Kerr crystal as a thin, intensity-dependent lens; find the cold-cavity mode (no Kerr lens); then cycle the beam round trip by round trip, recomputing the Kerr lens each time, and plot the beam radius at the flat end mirror."),
  Bullet("**Part II, cavity in time.** Build the equivalent cavity in time, where group-delay dispersion plays the role of free-space propagation and self-phase modulation in the crystal acts as a time lens; find the steady-state pulse duration; then cycle the pulse round trip by round trip."),
  Bullet("**Part III, both in time and space.** Couple the two models: at each round trip the beam radius in the crystal sets the time lens, and the pulse duration sets the Kerr lens."),
  Bullet("**Extra credit.** Repeat the simulation with the crystal 5.25 cm from the curved mirror and 5.0 cm from the lens (d_{1} = 5.25 cm, d_{2} = 5.0 cm), which puts the lens–mirror distance at 10.25 cm."),
  P("All code is written in Julia, with Optim for the steady-state solutions and CairoMakie for the figures. It is in the GitHub repository github.com/parzival1401/Laser_physics_project: the model is in src/LaserCavity.jl, one script per part is in scripts/, and the printed results are in results/. Eleven unit tests check the model against the slides and against known Gaussian-beam results."),

  H1("2. Method"),
  H2("2.1 Cavity in space"),
  P("The cavity is a flat end mirror B, a focusing lens A (*f*_{A} = 5 cm) at *L* = 1 m from B, the Kerr crystal K at *d*_{2} from A, and a curved end mirror C (*f*_{C} = 2.5 cm) at *d*_{1} from K. Starting at B, the round-trip matrix is"),
  Eq("M = T(L) · L(f_{A}) · T(d_{2}) · K(f) · T(d_{1}) · L(f_{C}) · T(d_{1}) · K(f) · T(d_{2}) · L(f_{A}) · T(L)"),
  P("with free propagation T(*d*) = [1 *d*; 0 1] and a thin lens L(*f*) = [1 0; −1/*f* 1]. The crystal is crossed twice per round trip. The beam is described by its complex parameter *q*, with 1/*q* = 1/*R* − i*λ*/(π*w*^{2}); the cold-cavity mode is the self-consistent *q* of M with 1/*f* = 0. The Kerr lens of a crystal of thickness *ℓ* is"),
  Eq("f = w_{K}^{2} / (4 n_{2} ℓ I_{0}),     W = (π w^{2}/2) · τ · √(π/2) · I_{0}"),
  P("where *I*_{0} is the peak intensity of a pulse of energy *W* and duration *τ*. To cycle the cavity, *q* at B is propagated to K, the beam radius there gives the Kerr lens, the round-trip matrix is rebuilt with that lens, and *q* is advanced one round trip:"),
  Eq("1/q_{i} = (C + D/q_{i−1}) / (A + B/q_{i−1})"),
  P("As in the slides, one Kerr focal length is used for both passes. In the main cavity this is exact, because K sits at the centre of curvature of C and is imaged back onto itself."),

  H2("2.2 Cavity in time"),
  P("In the space–time analogy, dispersion *ψ*″ replaces the propagation distance, and the quadratic phase that self-phase modulation writes on the pulse acts as a lens of strength"),
  Eq("Φ̈ = 8π n_{2} ℓ I_{0} / (λ τ^{2})"),
  P("The cavity has the crystal next to end mirror M1 and a prism pair with *ψ*″ = −2200 fs^{2} per pass before end mirror M4. Starting at the crystal, the round trip is M = [1 2*ψ*″; 0 1] · [1 0; 2Φ̈ 1]. It is stable when −1 ≤ 2*ψ*″Φ̈ ≤ 0, and its steady-state pulse duration follows 2/*τ*^{2} = √(4 − (A + D)^{2}) / (2|B|). The pulse is cycled with the same recursion as in space, with Φ̈ recomputed every round trip from the current pulse duration."),

  H2("2.3 Coupling and steady states"),
  P("In Part III, both lenses are computed from the current beam radius in the crystal and the current pulse duration at every round trip. Steady states are solved directly with Optim: Brent's method finds the pulse duration that reproduces itself in the time cavity, and Nelder–Mead finds the beam radius and pulse duration that reproduce themselves in the coupled cavity."),

  H1("3. Simulation parameters"),
  ...Tbl("Parameters used in all simulations.", ["Parameter", "Value", "Source"], [
    ["B–A distance *L*", "100 cm", "Slides 2–3"],
    ["Focal length of lens A, *f*_{A}", "5 cm", "Slide 2"],
    ["Focal length of mirror C, *f*_{C}", "2.5 cm (*R* = 5 cm)", "Slide 2"],
    ["Main cavity: A–K, K–C", "*d*_{2} = 5.05 cm, *d*_{1} = 5.00 cm", "Slide 3"],
    ["Extra credit: A–K, K–C", "*d*_{2} = 5.00 cm, *d*_{1} = 5.25 cm", "Slide 4"],
    ["Wavelength *λ*", "800 nm", "Assumed (Ti:sapphire); not given"],
    ["Nonlinear index *n*_{2}", "10^{−15} cm^{2}/W", "Slide 4"],
    ["Crystal thickness *ℓ*", "2 mm", "Slide 4"],
    ["Intracavity pulse energy *W*", "2 nJ", "Slide 4"],
    ["Initial pulse duration *τ*_{0}", "230 fs, taken as the 1/e^{2} half-width", "Slide 4"],
    ["Dispersion *ψ*″", "−2200 fs^{2} per pass", "Slide 9"],
    ["Beam radius in crystal, Part II", "15 µm and 16.35 µm", "Slide 9; Part I result"],
    ["Round trips simulated", "300 (main), 3000 (extra credit), 400 (time)", "Chosen"],
  ], [3200, 3560, 2600]),

  H1("4. Results and graph analysis"),
  H2("4.1 Check against the slides"),
  P("Fitting the cold-cavity round-trip matrix as a function of the A–C distance *d* gives B(*d*) = −144.4*d*^{2} + 2242*d* − 7800, identical to slide 2, and A(*d*) = D(*d*) = −1.52*d*^{2} + 23.2*d* − 79. The slide prints 23.3 for the linear coefficient; since every other coefficient matches, this is most likely a typo. The computed stability ranges are 5.000–5.263 cm and 10.000–10.263 cm, matching the slide's 5–5.26 cm and 10–10.26 cm."),
  ...Figure("part1_stability.png", 1800, 720, "Stability parameter (A + D)/2 of the cold cavity against the A–C distance. The shaded band is the stable region, |A + D|/2 < 1.", 5.6),
  P("**Analysis.** Within each range the stability parameter varies almost linearly with *d* and crosses ±1 at the edges. The main cavity (*d* = 10.05 cm) sits well inside range II at (A + D)/2 = 0.636. The extra-credit cavity (*d* = 10.25 cm) is at −0.895, only 0.013 cm from the edge. This proximity to the edge explains its very different behaviour below."),

  H2("4.2 Part I: cavity in space"),
  ...Tbl("Cold-cavity mode and Kerr lens (τ = 230 fs, W = 2 nJ).", ["Quantity", "Main", "Extra credit"], [
    ["(A + D)/2, cold cavity", "0.636", "−0.895"],
    ["Beam radius at B, *w*_{B}", "697.4 µm", "232.6 µm"],
    ["Beam radius at crystal, *w*_{K}", "16.35 µm", "54.75 µm"],
    ["Peak intensity *I*_{0}", "1.65 GW/cm^{2}", "0.147 GW/cm^{2}"],
    ["Kerr focal length *f*", "2.02 cm", "254 cm"],
    ["(A + D)/2 with that Kerr lens", "0.596", "−0.897"],
  ], [3800, 2780, 2780]),
  P("For the main cavity the round-trip matrix as a function of the Kerr lens is M = [0.636 147.3; −0.00404 0.636] + (1/*f*)·[−0.081 32.8; 0.0002 −0.081], with no quadratic term because K is at the centre of curvature of C. The matrix from B to K is [−0.01 4.05; −0.2 −19]."),
  ...Figure("part1_space_cycle.png", 1800, 1280, "Beam radius at the flat mirror B, cycling the space cavity with the Kerr lens recomputed every round trip. Top: main cavity, first 60 of 300 round trips. Bottom: extra credit, all 3000 round trips on a log scale.", 4.6),
  P("**Analysis.** In the main cavity, the beam starts on the cold-cavity mode, and the strong Kerr lens (*f* ≈ 2 cm) immediately pulls it off. The beam radius at B then oscillates between 697 and 748 µm with a period of about 7 round trips and does not decay. This is expected for a pure ABCD model: the round-trip map has no loss, so a beam that does not match the eigenmode keeps circling it forever. Settling onto the mode would need a loss or gain mechanism, such as the hard or soft Kerr aperture of a real KLM laser, which is not part of this model."),
  P("In the extra-credit cavity the Kerr lens is about 100 times weaker (*f* ≈ 254 cm), because the beam in the crystal is 3.3 times larger, so the intensity is 11 times lower and *f* grows as *w*^{4}. Even so, the small oscillation grows steadily: the beam radius exceeds twice its starting value at round trip 1,355 and saturates at about 10 cm, meaning the beam is lost. With the cavity this close to (A + D)/2 = −1, even a weak periodic perturbation is enough to push the beam out of the stable region. This configuration is too close to the stability edge to support a steady beam."),

  H2("4.3 Part II: cavity in time"),
  ...Tbl("Time-cavity results for the two beam radii in the crystal.", ["Quantity", "w = 15 µm", "w = 16.35 µm"], [
    ["Time lens Φ̈ at 230 fs", "2.33 × 10^{−6} fs^{−2}", "1.96 × 10^{−6} fs^{−2}"],
    ["(A + D)/2 = 1 + 2*ψ*″Φ̈", "0.9897 (stable)", "0.9914 (stable)"],
    ["Steady state with Φ̈(230 fs): at M4 / in crystal", "247.5 / 248.2 fs", "258.5 / 259.1 fs"],
    ["Self-consistent duration in crystal", "310.8 fs", "369.0 fs"],
    ["Range while cycling (400 round trips)", "228–488 fs", "229–951 fs"],
  ], [3800, 2780, 2780]),
  ...Figure("part2_time_cycle.png", 1800, 840, "Pulse duration in the crystal, cycling the time cavity from an unchirped 230 fs pulse, for the two beam radii in the crystal. Dashed lines show each self-consistent duration.", 5.6),
  P("**Analysis.** Both runs start from an unchirped 230 fs pulse, shorter than the steady state, and oscillate around their self-consistent duration (dashed lines). With the 15 µm waist, the time lens is stronger: the pulse is more tightly confined, oscillating between 228 and 488 fs with a period of about 85 round trips. With the 16.35 µm waist from Part I, the intensity and the time lens are weaker, so the steady state is longer (369 fs), the swing is larger (up to 951 fs), and the period is longer (about 196 round trips). Both cases stay well inside the stability condition. As in space, the lossless model oscillates instead of converging."),

  H2("4.4 Part III: space and time coupled"),
  ...Tbl("Joint steady state and coupled cycling.", ["Quantity", "Main", "Extra credit"], [
    ["Beam radius in crystal, *w*_{K}", "16.13 µm", "54.76 µm"],
    ["Beam radius at B, *w*_{B}", "713.0 µm", "232.5 µm"],
    ["Pulse duration in crystal, *τ*", "359.0 fs", "4134 fs"],
    ["Kerr focal length *f*", "2.99 cm", "4574 cm"],
    ["Time lens Φ̈", "5.31 × 10^{−7} fs^{−2}", "3.01 × 10^{−11} fs^{−2}"],
    ["Range while cycling", "*w*_{B} 681–747 µm, *τ* 229–833 fs", "*w*_{B} 231–234 µm, *τ* 230 fs → 108 ps"],
  ], [3200, 3080, 3080]),
  ...Figure("part3_coupled_cycle.png", 2000, 1280, "Coupled space–time cycling. Top: beam radius at B. Bottom: pulse duration in the crystal (log scale for the extra credit). Dashed lines show the joint steady state found with Optim.", 5.4),
  P("**Analysis.** In the main cavity, the pulse duration oscillates slowly between 229 and 833 fs, with a period of about 168 round trips. The beam radius oscillates quickly, as in Part I, but its envelope now follows the pulse: the largest beam swings come at round trips 0, 168 and 336, exactly when the pulse is shortest, the intensity highest and the Kerr lens strongest. This is the coupling between time and space made visible. The joint steady state (359 fs) is slightly shorter than Part II's 369 fs for a fixed beam, because the Kerr lens narrows the beam in the crystal to 16.13 µm and so raises the intensity."),
  P("In the extra-credit cavity, the time lens is so weak that the time cavity is barely confined. The pulse broadens monotonically: it exceeds ten times its initial duration by round trip 63, passes the 4.1 ps steady state at round trip 114, and reaches 108 ps after 3000 round trips. Because Φ̈ falls as 1/*τ*^{3}, every increase in duration weakens the confinement further. The longer pulse also switches off the spatial Kerr lens, so the beam stays near its cold-cavity size (231–234 µm) instead of diverging as in Part I. The cavity therefore keeps a stable beam but does not mode-lock."),

  H2("4.5 Effect of the peak-intensity convention"),
  P("Slide 4 relates the pulse energy to the peak intensity with a √(π/2) factor from the time integral of the Gaussian pulse; the shortcut formulas on slide 3 omit it. The results above use slide 4; Table 5 compares the two."),
  ...Tbl("Key results under the two conventions.", ["Quantity", "Slide 4, with √(π/2)", "Slide 3 shortcut"], [
    ["Peak intensity at *w*_{K}, 230 fs", "1.65 GW/cm^{2}", "2.07 GW/cm^{2}"],
    ["Kerr focal length, main / extra credit", "2.02 / 254 cm", "1.61 / 203 cm"],
    ["Main cycling, *w*_{B} range", "697–748 µm", "697–763 µm"],
    ["Self-consistent *τ*, w = 15 µm", "311 fs", "249 fs"],
    ["Self-consistent *τ*, w = 16.35 µm", "369 fs", "295 fs"],
    ["Joint steady state, main: *w*_{B} / *τ*", "713 µm / 359 fs", "723 µm / 282 fs"],
  ], [3800, 2780, 2780]),
  P("**Analysis.** Dropping √(π/2) ≈ 1.25 makes the Kerr effect 25% stronger in both space and time, which shortens the self-consistent pulses by about 20% and enlarges the spatial oscillation slightly. With the shortcut, the 15 µm time cavity settles at 249 fs, close to the 230 fs given on the slides. Every qualitative conclusion is the same under both conventions."),

  H1("5. Conclusions"),
  Bullet("The ABCD model reproduces the reference cavity matrix and both stability ranges from the slides."),
  Bullet("In the main cavity the Kerr lens is strong (*f* ≈ 2–3 cm) and changes the mode noticeably. The joint space–time steady state is a beam radius of 713 µm at the flat mirror and a pulse duration of 359 fs in the crystal (282 fs with the slide-3 shortcut)."),
  Bullet("Because the model has no loss, gain or aperture, the round-trip iteration oscillates around the steady state instead of converging to it. Adding a Kerr aperture or gain saturation is the natural next step to model the actual mode-locking mechanism."),
  Bullet("The extra-credit cavity sits only 0.013 cm from the edge of its stability range. In space alone the beam diverges after about 1,350 round trips; with space and time coupled, the beam survives but the pulse is not confined and broadens past 100 ps."),
  P("**Limitations.** The crystal is treated as a thin lens with one focal length per round trip; the wavelength (800 nm) is assumed because the slides do not state it; the 230 fs initial duration is taken as the 1/e^{2} half-width; and astigmatism from the folding mirrors is ignored."),
];

const doc = new Document({
  creator: "[Name]",
  title: "Simulation of a Kerr-Lens Mode-Locked Laser in Space and Time",
  styles: {
    default: { document: { run: { font: FONT, size: 22 } } },
    paragraphStyles: [
      { id: "Title", name: "Title", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 40, bold: true, color: ACCENT },
        paragraph: { spacing: { before: 0, after: 120 }, keepNext: true } },
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 30, bold: true, color: ACCENT },
        paragraph: { spacing: { before: 300, after: 120 }, keepNext: true, outlineLevel: 0 } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 25, bold: true, color: "262626" },
        paragraph: { spacing: { before: 220, after: 100 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: { config: [{ reference: "bullets", levels: [{ level: 0, format: LevelFormat.BULLET, text: "•",
    alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 270 } } } }] }] },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 },
      margin: { top: 1440, right: 1440, bottom: 1440, left: 1440 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER,
      children: [new TextRun({ children: [PageNumber.CURRENT], size: 18, color: "7F7F7F" })] })] }) },
    children: body,
  }],
});

Packer.toBuffer(doc).then(buf => { fs.writeFileSync(OUT, buf); console.log("wrote", OUT); });
