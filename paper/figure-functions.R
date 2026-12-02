# Charts shared by the paper and the project-overview deck, so both show the same picture.
#   paper:  Rscript paper/make_paper_figures.R   -> paper/figures/decision_impact.png, var_item_index_arrows.png
#   deck:   paper/slides/project-overview.qmd sources this file and draws them inline
# Values are transcribed from the chapter tables named in each block (run v11, 13-covariate model);
# update them when those tables change.
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })

FIG_COL <- c(blue = "#2a5c8a", orange = "#c0621f", dark = "#3d3d3a", grey = "#b9b8b3", ink = "#23231f", muted = "#52514e")

fig_theme <- function(base = 17) {
  theme_minimal(base_size = base) +
    theme(panel.grid.minor = element_blank(), legend.position = "none",
          axis.text = element_text(color = FIG_COL[["muted"]]), axis.title = element_text(color = FIG_COL[["muted"]], size = base - 3),
          plot.caption = element_text(color = "#6d6c67", size = base - 5, hjust = 0), plot.caption.position = "plot",
          plot.margin = margin(4, 12, 4, 4))
}

## ---- Decision impact (05-findings.qmd, tbl-impact) -------------------------------------------
## % of covariate verdicts (significantly positive / null / significantly negative) that change when
## only that decision changes. NA: the decision does not apply to that population.
IMPACT <- local({
  dec <- c("Identification (D3)", "Measure, own swap (D7)", "Population (D1)", "Predictor form (D6)",
           "Unit (D2)", "DV form (D4, D5)", "Estimator (D9)", "log P on the right (D6)",
           "Endowment in or out (D8)", "Winsorizing", "Growth kernel in or out (D8)",
           "Year (2022 vs. 2019)", "Hospitals & universities (D10)", "Money measure (D10)")
  d <- data.table(decision = factor(rep(dec, 3), levels = rev(dec)),
                  pop = factor(rep(c("Filers", "Grassroots", "Spending"), each = 14), levels = c("Filers", "Grassroots", "Spending")),
                  pct = c(38, 44, 41, 32, 26, 23, 19, 17, 13, 13, 10,  9,  2, NA,
                          42, 44, 41, 22, 20, 16, 14, 13, 11, 12, 11, 13, NA, NA,
                          29, 27, 37, 26, 22, 27, 20, 14, 10, 14, 10, 14, 23,  5))
  d[, inside := !is.na(pct) & pct >= 8]
  d
})

## Three columns, one per population. Every bar carries its value (white, inside the bar; outside in
## ink when the bar is too short), so there is no grid or x-axis. Shaded: the four largest decisions.
fig_impact <- function(base = 17, caption = TRUE) {
  d <- IMPACT; lab <- base * 0.247
  ggplot(d, aes(pct, decision)) +
    annotate("rect", xmin = -Inf, xmax = Inf, ymin = 10.5, ymax = 14.5, fill = "#fbeee6") +
    geom_col(aes(fill = pop), width = .7, na.rm = TRUE) +
    geom_text(data = d[inside == TRUE], aes(label = paste0(pct, "%")), hjust = 1.12, size = lab, color = "white", fontface = "bold") +
    geom_text(data = d[inside == FALSE], aes(label = ifelse(is.na(pct), "–", paste0(pct, "%")), x = ifelse(is.na(pct), 0, pct)),
              hjust = -0.25, size = lab, color = FIG_COL[["dark"]]) +
    facet_wrap(~pop, nrow = 1) +
    scale_fill_manual(values = c(Filers = FIG_COL[["blue"]], Grassroots = FIG_COL[["orange"]], Spending = FIG_COL[["dark"]])) +
    scale_x_continuous(limits = c(0, 45), expand = expansion(mult = c(0, 0))) +
    labs(x = NULL, y = NULL, caption = if (caption) "Covariate verdicts changed when only this decision changes (run v11, 13 covariates). Shaded: the four decisions that matter most.") +
    fig_theme(base) +
    theme(panel.grid = element_blank(), axis.text.x = element_blank(),
          strip.text = element_text(size = base - 2, face = "bold", hjust = 0), axis.text.y = element_text(size = base - 4, color = FIG_COL[["ink"]]),
          panel.spacing.x = unit(18, "pt"))
}

## ---- Dominant item vs PC1 index (02-variables.qmd, the item-vs-index table) -----------------------
## Partial r in the combined model, 2022, with one construct swapped at a time (R/paper/94_variables_panel_model.R).
ITEM_INDEX <- local({
  d <- data.table(
    construct = rep(c("Need (poverty)", "Growth (10-yr kernel)", "Education (% BA)", "Wealth (foundation assets)",
                      "History (pre-1970 endowment)", "Social capital (turnout)", "Government (S&L earnings)",
                      "Heterogeneity (% nonwhite)"), 3),
    group = rep(c(1, 1, 1, 2, 2, 3, 3, 3), 3),
    pop = rep(c("Filers", "Grassroots", "Spending"), each = 8),
    item  = c(-.27, -.15, .22, .21, .37, .10, .23, -.14,   .02, -.01, .10, .11, .33, .30, .00, .09,   -.06, -.12, .19, .10, .18, .08, .10, -.04),
    index = c(-.29, -.16, .21, .26, .39, -.06, .09, -.11,  .03, -.02, -.03, .10, .18, -.02, .01, .05,  -.04, -.14, .18, .15, .28, .05, .01, -.02))
  d[, construct := factor(construct, levels = rev(unique(construct)))]
  d[, group := factor(group, labels = c("Twins", "Borrows\na signal", "Separate\nconstructs"))]
  d[, shrink := sign(item) * (item - index) >= .08]      # the index pulls the estimate toward (or past) zero by .08+
  d
})

## One arrow per construct and population: from the single item's partial r (dot) to the PC1 index's
## (arrowhead). Orange where the index pulls the estimate toward zero: the items measure different things.
fig_item_index <- function(base = 17) {
  ggplot(ITEM_INDEX, aes(y = construct)) +
    geom_vline(xintercept = 0, color = FIG_COL[["grey"]], linewidth = .5) +
    geom_segment(aes(x = item, xend = index, yend = construct, color = shrink), linewidth = 1.3,
                 arrow = arrow(length = unit(base * .42, "pt"), type = "closed")) +
    geom_point(aes(x = item), size = 2.6, color = FIG_COL[["dark"]]) +
    facet_grid(group ~ pop, scales = "free_y", space = "free_y", switch = "y") +
    scale_color_manual(values = c(`FALSE` = "#a3a29c", `TRUE` = FIG_COL[["orange"]])) +
    scale_x_continuous(limits = c(-.32, .42), breaks = c(-.2, 0, .2, .4), labels = c("−.2", "0", ".2", ".4")) +
    labs(x = "Partial r, 2022: dot = single item, arrowhead = PC1 index; orange = index pulls it toward zero", y = NULL) +
    fig_theme(base) +
    theme(panel.grid.major.y = element_line(color = "#f1f0ec", linewidth = .4), panel.grid.major.x = element_blank(),
          strip.text.x = element_text(size = base - 2, face = "bold", hjust = 0),
          strip.text.y.left = element_text(size = base - 5, angle = 0, hjust = 1, color = FIG_COL[["muted"]]),
          strip.placement = "outside", axis.text.y = element_text(size = base - 4, color = FIG_COL[["ink"]]),
          panel.spacing.x = unit(22, "pt"), panel.spacing.y = unit(8, "pt"))
}
