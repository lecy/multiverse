# Paper update plan: bring the chapters in line with run 113 and the project-overview deck

*2026-12-01. Audit of `paper/01`–`05` against the current state of the analysis: run v11 (432,432 core
specifications, 13-covariate lean model), run 113 (54,252 corporate-HQ add-on + 796,392 subsector
strata), and the framing of the project-overview deck (`paper/slides/project-overview.qmd`).*

> **How to read.** Each item names the chapter, what is out of date, and what to do. Status: **done**
> means changed in this pass; everything else is open. Priority 1 items change numbers a reader would
> cite; priority 2 items change framing; priority 3 items are illustrations.

## Where things stand

| Chapter | Last substantive edit | Current? |
|---|---|---|
| `01-stylized-facts.qmd` | 2026-11-18 | Numbers current; structure (seven facts) differs from the deck (five) |
| `02-variables.qmd` | — | Current (13-covariate model). Item-vs-index figure replaced (**done**) |
| `03-multiverse-overview.qmd` | 2026-11-17 snapshot | **Out of date**: describes the run-v10 grid (605,352 specs, 34 covariate sets) |
| `04-design-decisions.qmd` | 2026-11-29 | Current through run 113; D11 framing to reconcile (below) |
| `05-findings.qmd` | 2026-12-01 | Current results; headline count and subsector framing to update |

## Done in this pass

- **02-variables.** `fig-var-index` is now the item → index arrow chart (`var_item_index_arrows.png`,
  2022, grouped as twins / borrows a signal / separate constructs). The old three-marker figure stays
  as a linked "full comparison" (pooled panel and standardized mean).
- **05-findings.** New `fig-impact` (three-column bar chart of the verdicts-changed column of
  `tbl-impact`) under the table. New `fig-strata-filers` and `fig-strata-spending` (within-metro
  heatmaps, shaded only where at least half the specifications are significant) in "Who responds".
- **Shared source.** `paper/figure-functions.R` draws the impact and item-vs-index charts for both the
  paper (`paper/make_paper_figures.R`) and the deck, so the two cannot drift. All four figures are
  registered in `paper/figures.csv`.

## Open items

### Priority 1: numbers a reader would cite

1. **03-overview: rebuild the grid section on runs v11 + 113.** The mermaid `fig-grid` and its text
   give 605,352 specifications, "Covariate sets (34) … add one measure (13)", and the v5–v10 growth
   history. Replace with the v11 lean grid (432,432) plus the two run-113 layers, matching the deck's
   "1,283,076 specifications from five layers" slide: data → strata → **subsector (D11)** → forks →
   covariate sets (default · drop one · swap one · add one corporate-HQ measure) → clean-up. Keep the
   append-only ID history in one sentence. Check `tbl-forks` against `npdensity::mv_spec_config("lean")`.
2. **03-overview: the three explainer figures and their numbers.** `mv_partial_r_explainer.png`,
   `mv_spec_curve_nonwhite.png` and `mv_eta2_explainer.png` date from the 2026-11-17 snapshot, and the
   text quotes run-v10 counts (55,912 specs in the counts cross-section stratum; 964 default-model
   specs; % nonwhite median −.02, 61% …). `figures.csv` already points them at
   `R/notes/58_outline_analyses.R` with `MV_RUN=run_principled_v11`: rerun part D/E on v11, check the
   new figures, and update every number in "One metric", "Reading one covariate" and "Attributing the
   spread". The deck uses the same two figures (slides "One yardstick" and "Reading one covariate");
   drop their "earlier run" notes once updated.
3. **Headline count everywhere.** `05-findings` opens with "All results are from run v11: 432,432
   specifications"; `03-overview` has 605,352; `index.qmd` and `site/08` mention parts. State one
   total (1,283,076 = 432,432 + 54,252 + 796,392; grassroots refit 39,312 on top) and say which
   results come from which part, as the deck now does.

### Priority 2: framing

4. **Subsector (NTEE major group) as a design decision in the models.** The deck now shows subsector
   as its own layer of the grid. The paper still says "treat subsector as an estimand stratum, not a
   fork to cross into the main universe" (`04` D11 recommendations; `05` "Who responds"). These are
   compatible (a layer of strata, each matched to its full-sector twin, never pooled) but the paper
   should say it the same way:
   - 03-overview: add the subsector layer to the grid (item 1).
   - 04 D11: reword "not a fork to cross into the main universe" as "a layer of strata: every filer and
     spending specification is refitted per subsector and compared with its full-sector twin".
   - 05: add a subsector row (or a short companion table) to the decision-importance section: share of
     verdicts that change between the full sector and each subsector in matched pairs, from
     `run_principled_strata_extra/summary_strata_all9.csv`. Then `fig-impact` can show it as a
     separate, labelled band rather than leaving subsector out.
5. **01-stylized-facts: five facts, as in the deck.** The deck (from `stylized-facts-short.pptx`)
   uses five: (1) two populations, (2) scaling, (3) size and market share set carrying capacity
   (current Facts 5 + 6), (4) density rank is stable, (5) two clocks. Current Fact 7 (data hazards)
   moves to `site/02-construction.qmd` (known breaks) or an appendix, since it is about the data, not
   the sector. Renumber cross-references (`@sec-fact*`) in 02–05 and the site, update
   `index.qmd` ("Seven regularities"), and the fact → decision table.
6. **01-stylized-facts: the size-flips-a-sign example.** Fact 6's evidence (S&L earnings .33 / −.20 /
   .83; % BA .24 / .53 / −.06) comes from the six-covariate model (`data/outline/v10/fact6_*`). Rerun
   on the 13-covariate model or label it as the earlier model, here and on the deck's "Mishandling
   size can flip a sign" slide.

### Priority 3: illustrations and housekeeping

7. **v10 output paths in 01.** Evidence notes cite `D:/MULTIVERSE/data/outline/v10/gap_lag_*`,
   `fact6_*`, `gap_floor_*`. Point them at the clean-room build (`MV_BUILD`) and confirm the files
   exist in the v11 rebuild.
8. **Figure sources outside the live build.** `R/paper/make_figures.R` reports 27 cited figures whose
   `data/...` sources exist only under `D:/MV_CLEAN/build` (outline, variables, catchup). Either copy
   those outputs into the live build or note in `figures.csv` which build each needs, so a clean
   replication run can find them.
9. **Six-covariate comparisons in 04.** Several cards compare with "the old six-covariate model"
   (D1, D2, D4, D6, D8, D9, D11). They are correct as history; keep them, but consider moving them to
   one "what changed from v10 to v11" box per card so the main text reads on the current model.

## Order of work

1. Items 1–3 (03-overview grid and numbers; rerun `58_outline_analyses.R` parts D/E on v11).
2. Item 4 (subsector framing, and the subsector impact row if the summary file supports matched pairs).
3. Items 5–6 (five-fact restructure; size example on the 13-covariate model).
4. Items 7–9, then `Rscript R/paper/make_figures.R` (expect 0 missing for the chapters touched),
   `quarto render`, and re-render the deck so the slides and paper agree.
