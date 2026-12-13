# Shared by every page: packages, plot theme, table helper and computed results.

library(kableExtra)
library(knitr)
library(tidyverse)
library(igraph, warn.conflicts = FALSE)
library(ggraph)
library(ggrepel)
library(reactable)

source("R/analysis.R")

brand_primary   <- "#1A1A2E"
brand_secondary <- "#16213E"
brand_accent    <- "#0F3460"
brand_highlight <- "#E94560"
brand_text      <- "#1A1A2E"

tier_colors <- c(
  "Tier 1 — Domain"     = brand_highlight,
  "Tier 2 — Privileged" = brand_accent,
  "Tier 3 — Senior"     = "#5B6C8F",
  "Tier 4 — Standard"   = "#AAB4C3",
  "Human"               = "#4A90D9",
  "Service"             = "#E8A838"
)

theme_nexacore <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      text             = element_text(family = "sans", color = brand_text),
      plot.title       = element_text(face = "bold", size = base_size + 2,
                                      color = brand_primary, margin = margin(b = 6)),
      plot.subtitle    = element_text(size = base_size - 1, color = "#555555",
                                      margin = margin(b = 10)),
      plot.caption     = element_text(size = base_size - 3, color = "#888888",
                                      hjust = 0, margin = margin(t = 8)),
      panel.grid.major = element_line(color = "#EEEEEE", linewidth = 0.4),
      panel.grid.minor = element_blank(),
      legend.position  = "bottom",
      legend.title     = element_text(size = base_size - 2, face = "bold")
    )
}
theme_set(theme_nexacore())

graph_theme <- function() {
  theme_graph(base_family = "sans") +
    theme(
      plot.title      = element_text(face = "bold", size = 13, color = brand_primary),
      plot.subtitle   = element_text(size = 10, color = "#555555"),
      plot.caption    = element_text(size = 8, color = "#888888"),
      legend.position = "bottom",
      legend.box      = "vertical"
    )
}

house_table <- function(data, col.names = names(data), full_width = TRUE) {
  kbl(data, format = "html", col.names = col.names, row.names = FALSE) |>
    kable_styling(
      bootstrap_options = c("striped", "hover", "condensed"),
      full_width = full_width, position = "left", font_size = 13
    )
}

# Results used in the page text, tables and figures

ad <- load_ad_data("data")
users <- ad$users
groups <- ad$groups
memberships <- ad$memberships
g <- build_privilege_graph(users, groups, memberships)

n_principals <- nrow(users)
n_human      <- sum(users$user_type == "human")
n_service    <- sum(users$user_type == "service")
n_groups     <- nrow(groups)
n_edges      <- nrow(memberships)

reachable <- reachable_principals(g)
exposed   <- filter(reachable, !intended_admin)
intended  <- filter(reachable, intended_admin)
exp_human <- filter(exposed, node_type == "human")
exp_svc   <- filter(exposed, node_type == "service")
exp_standard <- filter(exp_human, !is_senior)

flagged <- flagged_edges(g)
n_misc  <- nrow(flagged)
single  <- blast_radius_single(g)
seq_radius <- blast_radius_sequential(g)
blast <- single |>
  left_join(select(seq_radius, misconfig_id, order, marginal, still_reachable),
            by = join_by(misconfig_id))

g_fixed  <- delete_named_edges(g, flagged$from, flagged$to)
residual <- reachable_principals(g_fixed)
residual_unintended <- filter(residual, !intended_admin)
residual_svc <- filter(residual_unintended, node_type == "service")
residual_human <- filter(residual_unintended, node_type == "human")
n_dependent <- nrow(exposed) - nrow(residual_unintended)

carriers <- escalation_carriers(g)
top_carrier <- carriers$group[1]
cut_edges <- min_cut_to_target(g)
multiplicity <- path_multiplicity(g)
mismatch <- tier_mismatch(g)
injected <- inject_anomalies(g, k = 3, seed = 2026)

betweenness_global <- tibble(name = V(g)$name, node_type = V(g)$node_type,
                             score = betweenness(g, directed = TRUE, normalized = TRUE)) |>
  filter(node_type == "group") |>
  arrange(desc(score))

fd <- users |>
  filter(title == "Finance Director", username %in% exposed$name) |>
  slice_head(n = 1)
fd_name <- fd$username
fd_hops <- exposed$path_length[exposed$name == fd_name]

humans_via_t3 <- sum(all_paths_cross_tier(g, exp_human$name, 3))
svc_via_t3 <- sum(all_paths_cross_tier(g, exp_svc$name, 3))
svc_two_hops <- filter(exp_svc, path_length == 2)
svc_two_hops_design <- intersect(svc_two_hops$name, residual_svc$name)

m1 <- filter(blast, misconfig_id == "M1")
m1_lost <- exposed_by_edge(g, m1$from, m1$to)
m1_by_dept <- users |> filter(username %in% m1_lost) |> count(department, sort = TRUE)

pct <- function(x, n) sprintf("%.1f%%", 100 * x / n)
code_list <- function(x) combine_words(paste0("`", x, "`"))
