# Paper figures drawn from paper/figure-functions.R (shared with the project-overview deck).
#   Rscript paper/make_paper_figures.R      (from the repo root)
# Writes paper/figures/decision_impact.png (05-findings.qmd) and var_item_index_arrows.png (02-variables.qmd).
source("paper/figure-functions.R")
save_fig <- function(p, name, w, h) ggsave(file.path("paper/figures", name), p, width = w, height = h, dpi = 200, bg = "white")
save_fig(fig_impact(base = 14, caption = FALSE), "decision_impact.png", 10, 5.2)   # the chapter supplies the caption
save_fig(fig_item_index(base = 14), "var_item_index_arrows.png", 10, 5.2)
cat("wrote paper/figures/decision_impact.png, var_item_index_arrows.png\n")
