# Verify the data and analysis against scripts/expected_values.json.
# Usage, from the repository root: Rscript scripts/pipeline_diagnostic.R
# Exits non-zero if any check fails.

suppressPackageStartupMessages(library(igraph))
source("R/analysis.R")

ad <- load_ad_data("data")
g <- build_privilege_graph(ad$users, ad$groups, ad$memberships)

reachable <- reachable_principals(g)
unintended <- dplyr::filter(reachable, !intended_admin)
flagged <- flagged_edges(g)
g_fixed <- delete_named_edges(g, flagged$from, flagged$to)
sequential <- blast_radius_sequential(g)
carriers <- escalation_carriers(g)
cut <- min_cut_to_target(g)
single <- blast_radius_single(g)

named <- function(values, names) as.list(stats::setNames(values, names))

actual <- list(
  principals = nrow(ad$users),
  humans = sum(ad$users$user_type == "human"),
  service_accounts = sum(ad$users$user_type == "service"),
  intended_admins = sum(ad$users$intended_admin),
  groups = nrow(ad$groups),
  membership_edges = nrow(ad$memberships),
  misconfiguration_edges = sum(E(g)$misconfiguration),
  reachable = nrow(reachable),
  reachable_unintended = nrow(unintended),
  reachable_unintended_humans = sum(unintended$node_type == "human"),
  reachable_unintended_service = sum(unintended$node_type == "service"),
  reachable_after_fixes = sort(reachable_principals(g_fixed)$name),
  hops = named(as.vector(table(reachable$path_length)), names(table(reachable$path_length))),
  principals_with_multiple_paths = sum(path_multiplicity(g)$n_paths > 1),
  single_edge_radius = named(single$single, single$misconfig_id),
  sequential_order = sequential$misconfig_id,
  sequential_marginal = sequential$marginal,
  carriers = named(round(carriers$carried, 2), carriers$group),
  min_cut = paste(cut$from, "->", cut$to),
  tier_mismatch_groups = sort(with(tier_mismatch(g), name[node_type == "group"]))
)

expected <- jsonlite::fromJSON("scripts/expected_values.json", simplifyVector = TRUE)

failures <- character()
for (key in union(names(expected), names(actual))) {
  ok <- isTRUE(all.equal(unlist(expected[[key]]), unlist(actual[[key]]), check.attributes = TRUE,
                         tolerance = 1e-8))
  cat(sprintf("%-32s %s\n", key, if (ok) "ok" else "FAIL"))
  if (!ok) failures <- c(failures, key)
}

if (length(failures) > 0) {
  cat("\nMismatched:", paste(failures, collapse = ", "), "\n")
  quit(status = 1)
}
cat("\nAll", length(expected), "checks passed.\n")
