# Subsector-strata figures for the findings deck V2 (build_findings_deck_v2.ps1).
# Reads the nine-stratum summary written by R/multiverse/113_hq_subsector_strata.R (MV_STRATA_SET=extra)
# plus the nine-stratum combine step: $MV_BUILD/data/spec/run_principled_strata_extra/summary_strata_all9.csv.
# Cells: median within-metro partial r over the full principled grid; bold with a dark outline where at least
# half the specifications are significant (p < .05). The _sig versions leave the other cells white.
#   Rscript paper/slides/make_strata_figures.R
suppressPackageStartupMessages({ library(ggplot2); library(data.table) })

here <- function(...) {
  args <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", args[grep("^--file=", args)])
  d <- if (length(f)) dirname(normalizePath(f)) else "paper/slides"
  file.path(d, ...)
}
out <- here("figs"); dir.create(out, showWarnings = FALSE)
B <- Sys.getenv("MV_BUILD"); stopifnot(nzchar(B))
S <- fread(file.path(B, "data/spec/run_principled_strata_extra/summary_strata_all9.csv"))

ink <- "#1F2933"; muted <- "#5F6B7A"; font <- "Arial"
lab <- c("full sector" = "Full\nsector", "human services" = "Human\nservices", "health (excl. hospitals)" = "Health",
         "public & societal benefit" = "Public\nbenefit", "education (excl. universities)" = "Education",
         "arts" = "Arts", "environment" = "Environ-\nment", "religion-related" = "Religion-\nrelated",
         "hospitals" = "Hospitals", "universities" = "Univer-\nsities")
terms <- list(
  filers = c(lag_g10 = "Growth lag (10-yr)", pct_ba = "% BA", turnout = "Turnout", pct_nonwhite = "% nonwhite",
             pcpi = "Per-capita income*", unemp_rate = "Unemployment*", age_sd = "Age SD"),
  spending = c(gov_earn_sl = "S&L govt earnings", cog_dge = "Direct general exp.*", tr_medicaid = "Medicaid",
               contrib_per_return = "Contributions per return*", pcpi = "Per-capita income*", age_sd = "Age SD"))

heat <- function(cn, sig_only = FALSE) {
  tt <- terms[[cn]]
  d <- S[construct == cn & ident == "within" & term %in% names(tt)]
  d[, st := factor(lab[stratum], lab)][, tm := factor(tt[term], rev(tt))]
  d[, strong := share_sig >= .5 & sign(med_pr) != 0]
  d[, txt := sub("^(-?)0[.]", "\\1.", sprintf("%.2f", round(med_pr, 2) + 0))][, txt := sub("^-", "\u2212", txt)]
  ggplot(d, aes(st, tm)) +
    geom_tile(aes(fill = if (sig_only) ifelse(strong, med_pr, NA) else med_pr),
              colour = if (sig_only) "#D5DAE1" else "white", linewidth = if (sig_only) .5 else 1.6) +
    geom_tile(data = d[strong == TRUE], fill = NA, colour = ink, linewidth = .9, width = .9, height = .86) +
    geom_text(aes(label = txt, fontface = ifelse(strong, "bold", "plain")), family = font, size = 4.1,
              colour = ifelse(abs(d$med_pr) > .09 & (!sig_only | d$strong), "white", ink)) +
    geom_vline(xintercept = 1.5, colour = muted, linewidth = .6) +
    scale_fill_gradient2(low = "#C2410C", mid = "#E9ECF0", high = "#2A78D6", midpoint = 0, limits = c(-.16, .16), oob = scales::squish, na.value = "white", guide = "none") +
    scale_x_discrete(position = "top") +
    labs(x = NULL, y = NULL) +
    theme_minimal(base_size = 13, base_family = font) +
    theme(panel.grid = element_blank(), axis.text.x = element_text(colour = ink, size = 11, lineheight = .9),
          axis.text.y = element_text(colour = ink, size = 12), plot.margin = margin(4, 6, 4, 4))
}
## _sig: the same heatmap with only the significant (outlined) cells shaded; the rest are white
for (cn in names(terms)) for (so in c(FALSE, TRUE))
  ggsave(file.path(out, sprintf("strata_within_%s%s.png", cn, if (so) "_sig" else "")), heat(cn, so),
         width = 9.6, height = .5 + .52 * length(terms[[cn]]) + .6, dpi = 250, device = ragg::agg_png, bg = "white")
## the paper (05-findings.qmd, "Who responds") uses the _sig versions from paper/figures/
for (cn in names(terms)) file.copy(file.path(out, sprintf("strata_within_%s_sig.png", cn)), here("..", "figures"), overwrite = TRUE)
cat("wrote strata_within_{filers,spending}.png and their _sig versions (also copied to paper/figures)\n")
