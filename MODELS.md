# Model registry

This file is the single source of truth for every model and formula in
`trainingmodels`. Function documentation, pkgdown articles, the Shiny app texts
and the software paper are derived from it and must not contradict it.

**Rules**

1. A formula is implemented only after its entry here reaches status
   `verified` and the author has approved it (decision D-003).
2. Every entry states which source the formula was checked against and how.
   A secondary source alone is never enough for `verified`.
3. Disagreements found between sources are recorded in the
   [discrepancy log](#discrepancy-log), not silently resolved.
4. Reference values listed here are the numerical targets for unit tests.

**Status vocabulary**

| Status | Meaning |
|---|---|
| `verified` | Formula checked against the source named in the entry; reference values reproduced independently |
| `partly verified` | Checked against an author's code or a peer-reviewed secondary source; the original article has not been read |
| `unverified` | Known only from secondary sources that have not been cross-checked |
| `planned` / `implemented` | Development state, independent of verification |

**How verification was done so far.** Sources were read as Markdown conversions
of the PDFs supplied by the package author, not from the PDFs themselves. A
conversion can introduce transcription errors (the Morton 1990 conversion notes
one restored `+` sign in Eq. 7), so equations that matter were additionally
checked by recomputing published numbers. Reviews were drafted with Claude
(Anthropic) in chat; see `AI_USAGE.md`. Author approval of each entry is
recorded in the entry.

---

## Notation

| Symbol | Meaning |
|---|---|
| $t = 1, \dots, n$ | Day index on a complete daily calendar (rest days have load 0) |
| $w(t)$ | Training load of day $t$ (all sessions of the day summed), arbitrary units |
| $p(t)$ | Modelled performance on day $t$ |
| $p_0$ | Baseline performance |
| $k_1, k_2$ | Gains of the positive (fitness) and negative (fatigue) components |
| $\tau_1, \tau_2$ | Time constants of fitness and fatigue, days |
| $g(t), h(t)$ | Fitness and fatigue components |
| half-life | $\tau \ln 2$ |

---

## M-01 Exponential filter and the two timing conventions

**Status:** `verified` (both conventions) · implemented in 0.0.3
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged) · amendment of 2026-11-27 (initial state): approved 2026-11-27

The literature uses two different discrete forms. They are not equivalent and
the package offers both through the argument
`same_day_load = c("exclude", "include")`. The default is `"exclude"`
(decisions D-011 and D-012).

**Convention "include" (Morton, Fitz-Clarke & Banister 1990, Eqs. 4-5).** The
load of day $t$ counts on day $t$ at full weight; values refer to the end of
day $t$.

$$
g_{\mathrm{inc}}(t) = g_{\mathrm{inc}}(t-1)\,e^{-1/\tau} + w(t)
= \sum_{s=1}^{t} w(s)\,e^{-(t-s)/\tau}
$$

**Convention "exclude" (Busso lineage; sum to $t-1$).** The load of day $t$
does not affect day $t$; yesterday's load is already attenuated by
$e^{-1/\tau}$.

$$
g_{\mathrm{exc}}(t) = \sum_{s=1}^{t-1} w(s)\,e^{-(t-s)/\tau},
\qquad
g_{\mathrm{exc}}(t) = \left[g_{\mathrm{exc}}(t-1) + w(t-1)\right] e^{-1/\tau}
$$

**Exact relationship** (derived here and checked numerically):

$$
g_{\mathrm{inc}}(t) = g_{\mathrm{exc}}(t) + w(t),
\qquad
g_{\mathrm{exc}}(t+1) = e^{-1/\tau}\,g_{\mathrm{inc}}(t)
$$

**Consequences**

- Gains $k$ fitted under one convention are not comparable with gains fitted
  under the other. Every fitted object must store and print its convention.
- The difference matters most when a performance test and a training session
  fall on the same day. "exclude" corresponds to a test done before that day's
  training; "include" to a value at the end of the day.
- Morton et al. (1990) state that the criterion performance was usually done at
  the beginning of a training bout, yet their Eqs. 4-5 include that day's load.

**Verification**

| Convention | Checked against | How |
|---|---|---|
| include | Morton et al. 1990, Eqs. 4-9, Figs. 3-4 | Worked example recomputed (see M-02 reference values) |
| include | Clarke & Skiba 2013, supplemental spreadsheet, sheets 6, 8, 9 | Spreadsheet formulas read; modelled performance on the 9 test days of sheet 8 reproduced exactly |
| exclude | Busso & Chalencon 2023, Supplemental Digital Content 2 (R script) | Matrix algebra of the script emulated with random loads; equals the sum to $t-1$ |
| exclude | Vermeire et al. 2022; Imbach et al. 2022 (Eq. 1); Marchal et al. 2025 | Equation as printed |

**Notes**

- Morton's Eqs. 4-5 allow any spacing $i$ between sessions, including several
  sessions per day. The package aggregates to one value per day; this is a
  simplification of Morton's formulation.
- Initial state is $g(0) = h(0) = 0$ unless set by the user (D-025). Morton
  et al. assigned an initial fitness of 1,000 units to one subject.

**Initial state** (amendment 2026-11-27; derived here, not taken from a
source). With initial value $g(0) = g_0$, both conventions add
$g_0\,e^{-t/\tau}$ to day $t$:

$$
g_{\mathrm{inc}}(t) = g_0\,e^{-t/\tau} + \sum_{s=1}^{t} w(s)\,e^{-(t-s)/\tau},
\qquad
g_{\mathrm{exc}}(t) = g_0\,e^{-t/\tau} + \sum_{s=1}^{t-1} w(s)\,e^{-(t-s)/\tau}
$$

so that $g_{\mathrm{inc}}(1) = g_0\,e^{-1/\tau} + w(1)$ and
$g_{\mathrm{exc}}(1) = g_0\,e^{-1/\tau}$. The recursions of M-01 start from
$g(0) = g_0$ (with $w(0) = 0$ under "exclude"), and the identities
$g_{\mathrm{inc}}(t) = g_{\mathrm{exc}}(t) + w(t)$ and
$g_{\mathrm{exc}}(t+1) = e^{-1/\tau}\,g_{\mathrm{inc}}(t)$ still hold.

---

## M-02 Two-component impulse-response model (Banister)

**Status:** `verified` · simulation implemented in 0.0.3; fit implemented in 0.0.6 (M-13)
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged)

$$
p(t) = p_0 + k_1\,g(t) - k_2\,h(t)
$$

with $g$ and $h$ the filters of M-01 with time constants $\tau_1$ and $\tau_2$.

- Morton et al. (1990, Eq. 8) write $p(t) = k_1 g(t) - k_2 h(t)$ with no
  baseline. Their $p(t)$ is on an arbitrary scale and is related to criterion
  points by least-squares regression, and $k_1$ is 1 for both subjects in
  their Table 2.
- The form with an explicit baseline and five free parameters is the one used
  by Busso & Chalencon (2023), Vermeire et al. (2022), Imbach et al. (2022)
  and Marchal et al. (2025).
- Attribution: the two-component model is commonly cited as Banister et al.
  (1975). That article has not been read. Until it is, cite Calvert et al.
  (1976) and Morton et al. (1990) for the model and treat 1975 as historical
  origin only.

**Reference values, convention "include"** (Morton et al. 1990, Figs. 3-4;
$w = 100$ per day from day 1, $\tau_1 = 45$, $\tau_2 = 15$, $k_1 = 1$,
$k_2 = 2$, no baseline):

| Quantity | Published | Recomputed |
|---|---|---|
| $k_1 g(60)$ | 3,351 | 3,350.8 |
| $k_2 h(60)$ | 3,044 | 3,044.3 |
| Asymptote of $k_1 g$ | 4,550 | 4,550.2 |
| Asymptote of $k_2 h$ | 3,101 | 3,101.1 |
| Asymptote of $p$ | 1,449 | 1,449.1 |
| Day of minimum $p$ | 16 | 16 (Eq. 10 gives 16.09) |
| Return to baseline | about day 47 | $p$ changes sign between days 47 and 48 |
| Peak after stopping on day 60 | about 1,353 on day 83 | 1,352.9 on day 83 |
| Peak after stopping from steady state | 2,121, 16 days later | 2,121.4, 16 days later |

**Reference fit, convention "include"** (Clarke & Skiba 2013, Fig. 8 and
supplemental sheet 8; one cyclist, 166 days, 9 tests): $p_0 = 261.93$,
$k_1 = 0.18258$, $k_2 = 0.23016$, $\tau_1 = 35.821$, $\tau_2 = 21.340$;
recomputed $R^2 = 0.979$ (published 0.98). The supplemental data are not
redistributed with the package; they are used only as an external check.

**Limitations to document** (sources in brackets): parameters are strongly
correlated and several parameter sets fit equally well [Hellard 2006, not yet
read; Busso & Chalencon 2023, SDC 3; Vermeire 2022, Table 1]; results depend on
starting values with local optimisers [Vermeire 2022]; adding fatigue improved
fit but not prediction in two datasets [Marchal 2025]; with 56-104 tests per
swimmer the mean $R^2$ of the model was 0.29, and the mean absolute percentage
error of its predictions was 2.0% and 2.7% in two validation sets [Busso &
Chalencon 2023]; the positive effect is linear in training load, so the model
cannot represent maladaptation to overtraining, and an optimal training load
before a taper cannot be searched with it [Busso & Chalencon 2023]; optimising
the model without constraints gives maximal training followed by rest [Ceddia
2025, preprint].

---

## M-03 One-component model (fitness only)

**Status:** `partly verified` · implemented in 0.0.3 (D-023)
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged) · amendment of 2026-11-27 (status): approved 2026-11-27

$$
p(t) = p_0 + k_1\,g(t)
$$

Equation as printed in Marchal et al. (2025, "FOM"). Busso, Carasso & Lacour
(1991), the usual original citation, has not been read.

---

## M-04 Response to constant daily training

**Status:** `verified` for convention "include" · implemented in 0.0.3
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged) · amendment of 2026-11-27 (convention "exclude", existence, reference values): approved 2026-11-27, after correcting the asymptote under "exclude"

For $w(t) = T$ every day from day 1 (Morton et al. 1990, Eqs. 6, 9-11):

$$
g_{\mathrm{inc}}(t) = T\,\frac{1 - e^{-t/\tau}}{1 - e^{-1/\tau}},
\qquad
p(\infty) = \frac{k_1 T}{1 - e^{-1/\tau_1}} - \frac{k_2 T}{1 - e^{-1/\tau_2}}
$$

Day of poorest performance (Morton's $t_n$, Eq. 10; rederived here):

$$
t_{\min} = \frac{\tau_1 \tau_2}{\tau_1 - \tau_2}\,
\ln\!\left[\frac{\tau_1 k_2 \left(1 - e^{-1/\tau_1}\right)}
{\tau_2 k_1 \left(1 - e^{-1/\tau_2}\right)}\right]
$$

Under convention "exclude" (derived here, not taken from a source):

$$
g_{\mathrm{exc}}(t) = T\,e^{-1/\tau}\,\frac{1 - e^{-(t-1)/\tau}}{1 - e^{-1/\tau}}
$$

**Amendment 2026-11-27** (derived here, not taken from a source):

- The day of poorest performance $t_{\min}$ is the same under "exclude":
  $g_{\mathrm{exc}}(t) = g_{\mathrm{inc}}(t) - T$ for constant training, so
  both forms have the same derivative in $t$.
- The asymptote is **not** the same. Since
  $g_{\mathrm{exc}}(t) = g_{\mathrm{inc}}(t) - T$,
  $p_{\mathrm{exc}}(\infty) = p_{\mathrm{inc}}(\infty) - (k_1 - k_2)\,T$:

$$
p_{\mathrm{inc}}(\infty) = p_0 + \frac{k_1 T}{1 - e^{-1/\tau_1}}
- \frac{k_2 T}{1 - e^{-1/\tau_2}},
\qquad
p_{\mathrm{exc}}(\infty) = p_0 + \frac{k_1 T\,e^{-1/\tau_1}}{1 - e^{-1/\tau_1}}
- \frac{k_2 T\,e^{-1/\tau_2}}{1 - e^{-1/\tau_2}}
$$

- $t_{\min}$ exists only if $\tau_1 > \tau_2$ and the argument of the
  logarithm is $> 1$; otherwise it is NA (D-026). It also needs $k_1 > 0$:
  with $k_1 = 0$ the argument is infinite and performance only falls (as in
  M-05).

**Reference values, convention "exclude"** (Morton's example, M-02; $w = 100$
per day from day 1, $\tau_1 = 45$, $\tau_2 = 15$, $k_1 = 1$, $k_2 = 2$, no
baseline; recomputed here): $k_1 g(60) = 3250.7694$, $k_2 h(60) = 2844.3122$,
minimum of $p$ on day 16.

**Asymptotes** (recomputed here; $T = 100$):

| Model and parameters | "include" | "exclude" |
|---|---|---|
| Two-component, Morton's parameters, $p_0 = 0$ | 1449.0742 | 1549.0742 |
| Two-component, Morton's parameters, $p_0 = 500$ | 1949.0742 | 2049.0742 |
| Fitness-only, $k_1 = 1$, $\tau_1 = 45$, $p_0 = 0$ | 4550.1852 | 4450.1852 |

---

## M-05 Response to a single session (influence curve)

**Status:** `partly verified` · implemented in 0.0.3
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged) · amendment of 2026-11-27 (convention, existence, reference values): approved 2026-11-27, including the condition $k_1 > 0$

Effect on performance $u$ days after one unit of load:

$$
L(u) = k_1\,e^{-u/\tau_1} - k_2\,e^{-u/\tau_2}
$$

$$
t_n = \frac{\tau_1 \tau_2}{\tau_1 - \tau_2}\,\ln\!\left(\frac{k_2}{k_1}\right),
\qquad
t_g = \frac{\tau_1 \tau_2}{\tau_1 - \tau_2}\,
\ln\!\left(\frac{k_2\,\tau_1}{k_1\,\tau_2}\right)
$$

$t_n$: days until the net effect of the session becomes positive. $t_g$: days
until it is largest. Both were rederived here. Printed in Clarke & Skiba (2013,
Fig. 8B), Busso & Chalencon (2023, Eqs. 12-13) and Ceddia et al. (2025,
Eqs. 3-4, as $t_r$ and $t_p$). The original, Fitz-Clarke, Morton & Banister
(1991), has not been read.

**Reference values**

| Parameters | Source | Published | Recomputed |
|---|---|---|---|
| $k_1 = 0.048$, $k_2 = 0.117$, $\tau_1 = 38$, $\tau_2 = 1.9$ | Ceddia 2025, Fig. 2 (parameters attributed to Busso 1991) | 1.78, 7.77 | 1.78, 7.77 |
| Clarke & Skiba 2013 fit (M-02) | Fig. 8B | 12, 40 | 12.2, 39.6 |

**Amendment 2026-11-27** (derived here, not taken from a source):

- $t_n$ and $t_g$ do not depend on the timing convention. Only the effect on
  the day of the session does: $k_1 - k_2$ under "include", 0 under
  "exclude". For $u \ge 1$ both conventions give $L(u)$.
- Existence, for $\tau_1 > \tau_2$: $t_n$ (`time_to_recover`) exists if
  $k_2 > k_1$; $t_g$ (`time_to_peak`) exists if
  $k_2\,\tau_1 > k_1\,\tau_2$. Both also need $k_1 > 0$: with $k_1 = 0$ the
  effect is never positive and the logarithms are infinite. If
  $\tau_1 \le \tau_2$, or for the fitness-only model (M-03), both are NA
  (D-026).

**Reference values for Morton's parameters** ($k_1 = 1$, $k_2 = 2$,
$\tau_1 = 45$, $\tau_2 = 15$; recomputed here): $t_n = 15.5958$ days,
$t_g = 40.3146$ days, effect at the peak $L(t_g) = 0.272166$ per unit of
load.

**Name clash.** Morton et al. (1990) use $t_n$ for a different quantity: the
day of poorest performance under constant daily training (M-04). Function and
argument names must not use a bare `t_n`. Names (D-026): `time_to_recover`
($t_n$ here), `time_to_peak` ($t_g$), `time_of_minimum` (M-04).

**Recommendation to document:** In Busso & Chalencon (2023), alternative
parameter sets with a similar fit gave small, although statistically
significant, differences in the response to a session; the authors recommend
characterising an athlete by that response rather than by each parameter taken
individually [Busso & Chalencon 2023, Discussion and SDC 3].

---

## M-06 Variable dose-response model (Busso)

**Status:** `partly verified` · planned, phase 2
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged)

$$
p(n) = p_0 + k_1 \sum_{i=1}^{n-1} w(i)\,e^{-(n-i)/\tau_1}
- \sum_{i=1}^{n-1} k_2(i)\,w(i)\,e^{-(n-i)/\tau_2},
\qquad
k_2(i) = k_3 \sum_{j=1}^{i} w(j)\,e^{-(i-j)/\tau_3}
$$

Checked against the R script of Busso & Chalencon (2023, SDC 2) by numerical
emulation, and against the equations printed in Clarke & Skiba (2013). The
fatigue term multiplies by $w(i)$ and the inner sum runs to $i$ inclusive. The
original article, Busso (2003), has not been read. Two secondary sources print
other versions (see discrepancy log).

---

## M-07 Saturating load transform (Hill function)

**Status:** `unverified` · planned, phase 2
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged)

$$
\omega(s) = \kappa\,\frac{w(s)^{\gamma}}{\delta^{\gamma} + w(s)^{\gamma}}
$$

As printed in Clarke & Skiba (2013, Fig. 10A), applied separately to the
positive and negative components. The original, Hellard et al. (2005), has not
been read.

---

## M-08 Exponentially weighted moving average and its link to M-01

**Status:** `partly verified` · not implemented in this package (D-019)
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged)

$$
\mathrm{EWMA}(t) = \mathrm{EWMA}(t-1)\,(1 - \lambda) + \lambda\,w(t)
$$

| Parameterisation | $\lambda$ | Source |
|---|---|---|
| Time constant ("CTL"/"ATL" of training platforms) | $1 - e^{-1/\tau}$ | Kontro et al. 2025, Eqs. 17-18 (author manuscript read; check the published version) |
| Span $N$ days | $2 / (N + 1)$ | Williams et al. 2017, read: EWMA_today = Load_today * lambda + (1 - lambda) * EWMA_yesterday, lambda = 2/(N + 1), N = 7 and 28, initialised with the load of day 1 |

With $\lambda = 1 - e^{-1/\tau}$ the EWMA equals $(1 - e^{-1/\tau})\,g_{\mathrm{inc}}(t)$:
the platform "fitness" is the fitness component of M-02 without gains.

EWMA-based loads are provided by the ACWR package (D-019), not by
trainingmodels.

---

## M-09 Training impulse (TRIMP)

**Status:** `partly verified`, with an open discrepancy · not in the first version
**Author approval:** approved 2026-11-24 (entry as written; verification status unchanged)

Morton et al. (1990, Eqs. 1-3):

$$
w = D \cdot x \cdot e^{b x},
\qquad
x = \frac{\mathrm{HR_{ex}} - \mathrm{HR_{rest}}}{\mathrm{HR_{max}} - \mathrm{HR_{rest}}}
$$

with $D$ the duration in minutes, $b = 1.92$ for men and $1.67$ for women.
Clarke & Skiba (2013), citing Banister (1991), print the weighting as
$0.64\,e^{1.92x}$ and $0.86\,e^{1.67x}$. The factors 0.64 and 0.86 do not
appear in Morton et al. (1990). To be resolved before implementation.

---

## M-10 Session RPE load

**Status:** `verified` · implemented in 0.0.2
**Author approval:** approved 2026-11-26

$$
w = \mathrm{RPE} \times D
$$

- RPE on the 0-10 category-ratio scale: one global rating for the whole
  session, asked about 30 minutes after it ends.
- $D$: duration in minutes of the entire session, including warm-up,
  cool-down and recovery intervals.
- Sessions of the same day are summed (as for every load; see `as_daily_load()`).

**Verification**

| Checked against | How |
|---|---|
| Foster 1998; Foster et al. 2001 | Definition read; Table 1 of Foster 1998 recomputed |

**Reference values** (Foster 1998, Table 1):

| Duration (min) | 180 | 120 | 20 | 90 | 75 | 20 | 120 |
|---|---|---|---|---|---|---|---|
| RPE | 5 | 7 | 2 | 6 | 7 | 2 | 7 |
| Load | 900 | 840 | 40 | 540 | 525 | 40 | 840 |

Foster et al. 2001, Table 5, prints loads that do not all equal RPE x
duration (discrepancy log, #16); it is not used as a test.

---

## M-11 Rolling load

**Status:** `verified` · implemented in 0.0.2
**Author approval:** approved 2026-11-26

For daily loads $w(1), \dots, w(T)$ of one athlete and a window of $k$ days:

$$
S_{\mathrm{inc}}(t) = \sum_{j=t-k+1}^{t} w(j), \quad t \ge k;
\qquad
S_{\mathrm{exc}}(t) = \sum_{j=t-k}^{t-1} w(j), \quad t \ge k + 1
$$

- Rolling mean $= S(t) / k$.
- $S(t)$ is NA where it is not defined or where any day in the window is
  missing (D-016).
- Identity: $S_{\mathrm{exc}}(t) = S_{\mathrm{inc}}(t-1)$.
- Timing option `same_day_load` as in D-020; default `"include"` (D-021).

**Verification**

| Checked against | How |
|---|---|
| Carey et al. 2017, Eq. 1 | Equation as printed; uses the "exclude" form for both windows of a daily workload ratio |

---

## M-12 Monotony and strain

**Status:** `verified` · implemented in 0.0.2
**Author approval:** approved 2026-11-26

Foster (1998):

$$
\text{monotony} = \frac{\text{mean daily load of the week}}
{\text{SD of the daily loads of the week}},
\qquad
\text{strain} = \text{weekly load} \times \text{monotony}
$$

- SD is the sample standard deviation ($n - 1$).
- Assumption, not stated by Foster: rest days count as load 0.
- Package generalisation: the week is a rolling window of $k$ days (default 7)
  under either timing option of M-11 (D-022). When all loads in the window
  are equal the SD is 0 and monotony and strain are NA.

**Verification**

| Checked against | How |
|---|---|
| Foster 1998, Table 1 | Recomputed from the daily loads of M-10 with the sample SD |

**Reference values** (Foster 1998, Table 1; loads 900, 840, 40, 540, 525, 40,
840):

| Quantity | Published | Recomputed |
|---|---|---|
| Weekly load | 3725 | 3725 |
| Mean daily load | 532 | 532.142857 |
| SD | 367 | 367.285733 |
| Monotony | 1.44 | 1.448853 |
| Strain | 5397 | 5396.9756 |

The published monotony is truncated, not rounded (discrepancy log, #17).

---

## M-13 Parameter estimation by two-level least squares

**Status:** `verified` · implemented in 0.0.6
**Author approval:** approved 2026-12-01

**Source:** Busso & Chalencon (2023), Methods and Supplemental Digital
Content 2 (R script). For fixed rate constants, baseline and gains are
obtained by ordinary linear regression of the observed performance on the
two filtered load series; only the rate constants are searched numerically
(the Methods text states L-BFGS-B within bounds; see discrepancy log, #6),
minimising the residual sum of squares over the test days.

**Package form**, for the two-component model (M-02) and direction
$s = +1$ if higher performance is better, $s = -1$ if lower is better:

$$
p(t) = p_0 + s\,\bigl(k_1\,g(t) - k_2\,h(t)\bigr)
$$

- For given $\tau_1, \tau_2$: regress $y$ on $[1, g, h]$ at the test days,
  giving the intercept $p_0$, $k_1 = s \times$ (coefficient of $g$) and
  $k_2 = -s \times$ (coefficient of $h$).
- Choose $\tau_1, \tau_2$ minimising the residual sum of squares (RSS).

Fitness-only model (M-03): regress $y$ on $[1, g]$;
$k_1 = s \times$ (coefficient of $g$); search $\tau_1$ only.

Fit quality on the $n$ test days: RSS; $R^2 = 1 - \mathrm{RSS}/\mathrm{TSS}$;
$\mathrm{RMSE} = \sqrt{\mathrm{RSS}/n}$.

**Package choices that differ from the source**

- Grid plus refinement instead of one starting point (A-014): a full grid of
  whole days within the ranges, with $\tau_2 + 1 \le \tau_1$, then a local
  refinement from the best grid point: Nelder-Mead over the whole search
  region for the two-component model (restarted once), a one-dimensional
  search within one day of the best grid value for the fitness-only model.
  The better of the grid and refined solutions is kept.
- Default ranges (D-036): $\tau_1 \in [10, 100]$ and $\tau_2 \in [1, 30]$
  days. The source used rate constants in $[0.01, 0.07]$ and $[0.06, 1]$,
  that is $\tau_1$ from 14.3 to 100 days and $\tau_2$ from 1 to 16.7 days.
- Direction handling ($s$ above; D-029, D-039).
- Zero initial state (D-025).

**Limitation recorded in the source** (SDC 3): a narrower bound on the rate
constant of the positive effect gave different parameters with a similar
fit.

---

## M-14 Error map and confidence region

**Status:** `verified` · implemented in 0.0.7
**Author approval:** approved 2026-12-01, with the addition on the ranges of the response times

**Sources:** Vermeire et al. (2022, Fig. 1) for the map; Baty et al. (2015,
Section 3.5, Eq. 3) for the region. Beale (1960) and Bates & Watts (1988)
are cited by Baty et al. and have not been read.

**Map.** For every pair $(\tau_1, \tau_2)$ of the grid of the fit (M-13,
A-014), the RSS after the level-1 regression, that is, the smallest RSS
attainable with those time constants:

$$
\mathrm{RSS}(\tau_1, \tau_2) = \min_{p_0, k_1, k_2}
\sum_{\text{tests}} \bigl(y - p_0 - s\,(k_1 g - k_2 h)\bigr)^2
$$

**Region** (Beale's criterion; Baty et al. 2015, Eq. 3), with $n$ tests and
$p$ model parameters:

$$
\mathrm{RSS}(\theta) < \mathrm{RSS}_{\min}\left(1 + \frac{p}{n - p}\,
F_{1-\alpha}(p, n - p)\right)
$$

- Default level $1 - \alpha = 0.95$ (D-041).
- **Package reasoning, not taken from the source.** Because the map already
  minimises over baseline and gains, the pairs that satisfy the criterion
  with $p$ = all model parameters (5 for the two-component model, 3 for the
  fitness-only model) form the projection of the joint region on the plane
  of the time constants. Baty et al. note that contours that fix the other
  parameters understate the region.
- For every pair inside the region the level-1 baseline and gains give
  `time_to_recover` and `time_to_peak` (M-05); their ranges over the region
  are reported next to those of $\tau_1$ and $\tau_2$. A range that reaches
  a search bound is reported as open on that side (D-041).
- **Package reasoning, not taken from the source.** The ranges of
  `time_to_recover` and `time_to_peak` are computed with the best-fitting
  baseline and gains of each pair of time constants inside the region. Other
  gains that also lie inside the joint region for the same pair are not
  explored, so these ranges show the variation due to the time constants
  only. They are indicative and are not confidence intervals for the
  response times.
- The estimates of the fit always count as inside: the refinement of A-014
  can give an RSS slightly below the best grid value.
- Fitness-only model: the same along $\tau_1$ only.

**Assumptions:** independent, normally distributed errors with constant
variance [Baty et al. 2015]. Evaluated on a grid of whole days within the
search ranges.

**Reference values** (computed in chat with a separate program; default fits
of the example datasets, convention "exclude", level 0.95):

| Quantity | `swimmer_two_seasons` | `cyclist_few_tests` |
|---|---|---|
| $F_{0.95}(5, n - 5)$ | 2.30440 | 6.25606 |
| Threshold | 175.57989 | 37.25331 |
| Grid pairs inside (of 2499) | 293 | 1877 |
| $\tau_1$ | 10 to 60, lower side open | 21 to 100, upper side open |
| $\tau_2$ | 1 to 13, lower side open | 1 to 30, both sides open |
| `time_to_recover` | 2.87 to 10.61 | up to 15.99; not defined for 317 pairs |
| `time_to_peak` | 6.44 to 24.89 | 5.88 to 43.80 |

---

## M-15 Model comparison by AICc

**Status:** `verified` · implemented in 0.0.7
**Author approval:** approved 2026-12-01

**Source:** Busso & Chalencon (2023, Eqs. 20-22).

$$
\ln L = -\tfrac{1}{2}\,n\left[\ln(2\pi) + 1 - \ln n + \ln \mathrm{RSS}\right]
$$

$$
\mathrm{AICc} = 2p - 2\ln L + \frac{2p(p + 1)}{n - p - 1}
$$

$$
w_i = \frac{e^{-\Delta_i/2}}{\sum_k e^{-\Delta_k/2}},
\qquad \Delta_i = \mathrm{AICc}_i - \min_k \mathrm{AICc}_k
$$

- $p$ counts the parameters of the model only (D-042): two-component 5,
  fitness-only 3, line 2, mean 1. The more common convention also counts the
  error variance (discrepancy log, #18).
- AICc is undefined when $n - p - 1 \le 0$; such a model, or one that was
  not fitted, has no weight, and the weights are computed over the others.
- Weights are relative to the set of models compared.

**Reference values** (computed in chat with a separate program; default fits,
convention "exclude"):

| Model | `swimmer_two_seasons` AICc | `cyclist_few_tests` AICc | `cyclist_few_tests` weight |
|---|---|---|---|
| two_component | 353.4574 | 48.7323 | 0.0962 |
| fitness_only | 390.0698 | 44.7785 | 0.6945 |
| line | 401.5846 | 47.1777 | 0.2093 |
| mean | 401.0218 | 72.9301 | 0.0000 |

For `swimmer_two_seasons` the weight of the two-component model is above
0.9999.

---

## Discrepancy log

| # | Source | Location | Issue | Found by |
|---|---|---|---|---|
| 1 | Clarke & Skiba 2013 | Fig. 6A vs 6B | Summation runs to $t-1$ ("exclude") but the recursion and the spreadsheet use "include"; presented as equivalent | Algebra; spreadsheet formulas |
| 2 | Ceddia et al. 2025 (preprint) | Eq. 5 | Inner sum of the Busso model runs to $i-1$; Busso's own code runs to $i$ | Emulation of Busso & Chalencon 2023 SDC 2 |
| 3 | Swinton et al. 2021, Part II (preprint) | Eq. 9 vs Eq. 18 | Eq. 9 omits the factor $w(i)$ in the fatigue term; Eq. 18 includes it | Reading; emulation of Busso's code |
| 4 | Clarke & Skiba 2013 | Fig. 10B | Busso formula printed with $k_2(s)$ outside the sum and $w(s)$ in place of $w(j)$; the text equation is correct | Reading |
| 5 | Busso & Chalencon 2023 | Eqs. 3-6 | Written as sums of recursive terms; the script is unambiguous | Reading the script |
| 6 | Busso & Chalencon 2023 | Methods vs SDC 2 | Text states L-BFGS-B; `constrOptim` without a gradient uses Nelder-Mead | Reading the script |
| 7 | Busso & Chalencon 2023 | SDC 2, models TF2 and TIF | Objective function splits the fatigue term onto a line starting with `+`, which R would ignore; may be a PDF artefact | Reading the script |
| 8 | Morton et al. 1990 | Results, subject EWB | $t_n$ reported as 16 days; Eq. 10 with Table 2 values gives 8.8. Subject RHM agrees (11) | Recomputation |
| 9 | Morton et al. 1990 | Experimental validation | Twice-daily training described as starting after 7 days and, later, on the 11th day | Reading |
| 10 | Morton et al. 1990 vs Fitz-Clarke et al. 1991 lineage | Symbol $t_n$ | Same symbol, two different quantities (M-04 and M-05) | Reading |
| 11 | Morton et al. 1990 vs Clarke & Skiba 2013 | TRIMP weighting | Factors 0.64 and 0.86 absent in Morton 1990 | Reading |
| 12 | Ceddia et al. 2025 (preprint) | Eq. 27; Eq. 20; Appendix A | Exponent $-(n-1)$ for $-(n-i)$; $t$ for $j$; impossible inequality $n-1 < t_r < n-2$ | Reading |
| 13 | Swinton et al. 2021, Part II (preprint) | Eq. 22; Eq. 16 | Turner optimum does not match a direct derivation; Kalman update omits the baseline | Rederivation |
| 14 | Kontro et al. 2025 (author manuscript) | Section III text vs Table 1 | Strain coefficient at critical power stated as 0.27; formula and table give 0.25 | Recomputation |
| 15 | Wang et al. 2025 | Eqs. 3-4, 10, 14 | Not an impulse-response model (no accumulation of past loads); gains and constants enter only as differences; stated general solution of Eqs. 1-2 is incorrect; "original model" is a line through the origin | Reading |
| 16 | Foster et al. 2001 | Table 5 | Three printed loads differ from RPE x duration (940 vs 5 x 180 = 900; 390 vs 8 x 75 = 600, twice). The printed monotony 1.26 is not reproduced from the printed daily loads (1.12 with the sample SD, 1.21 with the population SD). Not used as a test | Recalculation |
| 17 | Foster 1998 | Table 1 | Monotony printed as 1.44; the value is 1.449 (truncated). The printed strain 5397 agrees with the unrounded monotony | Recalculation |
| 18 | Busso & Chalencon 2023 vs common use | Eqs. 20-22 | The number of parameters $p$ in AICc counts the model parameters only (5 for the two-component model). The more common convention also counts the error variance ($p + 1$). The package follows the source (D-042). Derived here: for models fitted to the same tests, the two conventions give different weights only through the small-sample correction term | Reading |

---

## Data requirements and published designs

All impulse-response models in this registry need the same data: one load value
per day and performance on some days. Example datasets shipped with the package
are simulated and labelled as such.

| Design | Source | Features |
|---|---|---|
| Overload then detraining | Morton et al. 1990 | 28 days of daily or twice-daily training, then 50 days without formal training; best-effort test at least twice a week; 2 subjects |
| In-season monitoring | Busso & Chalencon 2023 | Two tests per week over one or two seasons; 56-104 tests per swimmer |
| Teaching laboratory | Clarke & Skiba 2013 | Tests at least weekly, 3-15 min maximal efforts, in all phases of training |

### Simulated example datasets (0.0.5)

**Status:** simulated, not data from the sources · shipped in 0.0.5 (D-030, D-032 to D-035)
**Author approval:** approved 2026-11-30

Both datasets are generated by scripts in `data-raw/` with a fixed seed from
the two-component model (M-02) under `same_day_load = "exclude"` (D-034),
with zero initial state, and stored with the true parameters, the noise SD
and the seed in the attribute `"truth"`. One athlete each (D-035). Columns:
`date`, `rpe`, `duration`, `load`, `performance`; every calendar day has a
row; rest and break days have `rpe`, `duration` and `load` 0; `load` is
`rpe * duration` exactly (M-10); `performance` is `NA` on days without a
test. Observed performance is the prediction of `simulate_banister()` on the
test day plus normal noise.

**`swimmer_two_seasons`**, modelled on the design of Busso & Chalencon (2023)

| | Source | Simulated |
|---|---|---|
| Athletes | 11 swimmers | 1 (D-035) |
| Follow-up | 61 weeks, two seasons | 61 weeks, 427 days from Monday 2025-01-06; training cycles in weeks 1-9, 10-19, 20-28, 34-48, 52-61; breaks in weeks 29-33 and 49-51 |
| Training days | Monday to Friday | Monday to Friday of training weeks; durations reduced to 80%, 60% and 40% in the last three weeks of each cycle |
| Load | Kilometres swum weighted by intensity zone | Session RPE x minutes (D-032) |
| Test | 50-m time trial every Monday and Friday; mean speed in % of the first value | Same days (106 tests); speed in % of a pre-season reference, higher is better |
| Tests per swimmer | 56 (3 swimmers) or 104 (8 swimmers) | 106 |
| Test reliability | CV 0.40% | Noise SD 1.2 (% of reference), deliberately larger (D-033) |
| Fit | Mean $R^2$ of the model 0.29 | True model $R^2$ between 0.3 and 0.5 (D-033) |
| Parameters | Group means of SDC 3, solution 1: $\tau_1 = 1/0.0605$, $\tau_2 = 1/0.157$, $k_2/k_1 = 0.0666/0.0283$ | $p_0 = 100$, $\tau_1 = 16.53$, $\tau_2 = 6.37$ days; $k_1 = 0.0010$, $k_2 = 0.002353$ (same ratio, rescaled to the load unit) |

**`cyclist_few_tests`**, modelled on the example of Clarke & Skiba (2013, Fig. 8)

| | Source | Simulated |
|---|---|---|
| Athletes | 1 cyclist | 1 |
| Follow-up | 166 days | 166 days from Monday 2025-03-03; sessions on Tuesday, Wednesday, Thursday, Saturday and Sunday; every fourth week easy (durations x 0.6); from week 23 durations x 0.5 |
| Load | BikeScore | Session RPE x minutes (D-032) |
| Test | 9 time trials | Time-trial power (W) on days 8, 29, 43, 64, 85, 106, 127, 148 and 162 |
| Fit | Published fit $R^2$ 0.98 (M-02) | Noise SD 1.5 W; true model $R^2$ above 0.95 (D-033) |
| Parameters | Published fit (M-02): $p_0 = 261.93$, $\tau_1 = 35.821$, $\tau_2 = 21.340$, $k_2/k_1 = 0.23016/0.18258$ | $p_0 = 262$, same time constants; $k_1 = 0.008$, $k_2 = 0.010085$ (same ratio, rescaled to the load unit and reduced so that the improvement is plausible) |

Other departures from the sources: the published fit of Clarke & Skiba uses
the convention "include" (M-02), the simulation uses "exclude" (D-034); in
neither source were the data generated from a known model.

---

## Sources

**Read for this registry** (as Markdown conversions): Morton, Fitz-Clarke &
Banister 1990 (*J Appl Physiol* 69:1171-7); Clarke & Skiba 2013 (*Adv Physiol
Educ* 37:134-52) with supplemental spreadsheet; Busso & Chalencon 2023 (*Med
Sci Sports Exerc* 55(7):1274-85), the accepted manuscript with SDC 2-3 and,
from 2026-11-27, the published version; Vermeire et al. 2022 (*Int J Sports
Physiol Perform* 17:810-3); Imbach et al. 2022 (*Sports Med Open* 8:29);
Marchal et al. 2025 (*Sci Rep* 15:3706); Kontro et al. 2025 (author
manuscript); Wang et al. 2025 (*PLOS One* 20:e0337824); Ceddia et al. 2025
(arXiv preprint); Stephens Hemingway et al. 2021 and Swinton et al. 2021
(SportRxiv preprints, Parts I and II); Baty et al. 2015, as the vignette of
the nlstools package revised in July 2021 (Markdown conversion), Section 3.5
and Eq. 3. Volume, pages and DOI of Baty et al. 2015 were supplied by the
author and not checked against that file.

**Read as PDF:** Foster 1998; Foster et al. 2001; Carey et al. 2017; Williams
et al. 2017. The Foster 1998 file is a print of the journal web page; its
Table 1 was read from the embedded image.

**Full citations** (checked by the author against the files in `bib/`;
used in help pages and articles):

- Morton RH, Fitz-Clarke JR, Banister EW (1990). Modeling human performance
  in running. *Journal of Applied Physiology*, 69(3), 1171-1177.
- Clarke DC, Skiba PF (2013). Rationale and resources for teaching the
  mathematical modeling of athletic training and performance. *Advances in
  Physiology Education*, 37, 134-152.
- Busso T, Chalencon S (2023). Validity and accuracy of impulse-response
  models for modeling and predicting training effects on performance of
  swimmers. *Medicine & Science in Sports & Exercise*, 55(7), 1274-1285.
- Vermeire K, Ghijs M, Bourgois JG, Boone J (2022). The fitness-fatigue
  model: what's in the numbers? *International Journal of Sports Physiology
  and Performance*, 17, 810-813.
- Marchal A, Benazieb O, Weldegebriel Y, Méline T, Imbach F (2025).
  Statistical flaws of the fitness-fatigue sports performance prediction
  model. *Scientific Reports*, 15, 3706.
- Baty F, Ritz C, Charles S, Brutsche M, Flandrois J-P, Delignette-Muller
  M-L (2015). A Toolbox for Nonlinear Regression in R: The Package nlstools.
  *Journal of Statistical Software*, 66(5), 1-21.
  https://doi.org/10.18637/jss.v066.i05 (supplied by the author; see above)
- Ceddia D, Bondell H, Taylor P (2025). Mathematical modelling and
  optimisation of athletic performance: tapering and periodisation.
  arXiv:2505.20859 (preprint).

**Not yet read** (needed before the entries that cite them can be `verified`):
Banister et al. 1975; Beale 1960; Bates & Watts 1988; Calvert et al. 1976; Fitz-Clarke et al. 1991; Busso et
al. 1991; Busso 2003; Hellard et al. 2005 and 2006; Banister 1991.
