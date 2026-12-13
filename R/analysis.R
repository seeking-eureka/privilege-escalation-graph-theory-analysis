# Shared analysis functions for index.qmd, scripts/pipeline_diagnostic.R and tests/.
# Edge direction is member -> group, so a path to the target means "inherits the target's access".

TARGET <- "Domain-Admins"

load_ad_data <- function(dir = "data") {
  read <- function(file, ...) {
    readr::read_csv(
      file.path(dir, file),
      col_types = readr::cols(..., .default = readr::col_guess())
    )
  }
  list(
    users = read(
      "users.csv",
      is_senior = readr::col_logical(),
      intended_admin = readr::col_logical(),
      enabled = readr::col_logical()
    ),
    groups = read("groups.csv", tier = readr::col_integer()),
    memberships = read(
      "memberships.csv",
      misconfiguration = readr::col_logical(),
      misconfig_id = readr::col_character()
    )
  )
}

build_privilege_graph <- function(users, groups, memberships) {
  nodes <- dplyr::bind_rows(
    dplyr::transmute(
      users,
      name = username, node_type = user_type, department, is_senior,
      intended_admin, tier = NA_integer_
    ),
    dplyr::transmute(
      groups,
      name = group_name, node_type = "group", department = NA_character_,
      is_senior = FALSE, intended_admin = FALSE, tier
    )
  )
  edges <- dplyr::transmute(
    memberships,
    from = member_name, to = group_name, member_type, misconfiguration,
    misconfig_id
  )
  igraph::graph_from_data_frame(edges, directed = TRUE, vertices = nodes)
}

principal_names <- function(g) {
  igraph::V(g)$name[igraph::V(g)$node_type %in% c("human", "service")]
}

intended_admins <- function(g) {
  igraph::V(g)$name[igraph::V(g)$intended_admin %in% TRUE]
}

hops_to_target <- function(g, nodes, target = TARGET) {
  d <- igraph::distances(g, v = nodes, to = target, mode = "out")[, 1]
  stats::setNames(d, nodes)
}

reachable_principals <- function(g, target = TARGET) {
  d <- hops_to_target(g, principal_names(g), target)
  d <- d[is.finite(d)]
  v <- igraph::V(g)[names(d)]
  tibble::tibble(
    name = names(d),
    node_type = v$node_type,
    department = v$department,
    is_senior = v$is_senior,
    intended_admin = v$intended_admin,
    path_length = as.integer(d)
  ) |>
    dplyr::arrange(path_length, name)
}

geodesics <- function(g, from, target = TARGET) {
  paths <- igraph::all_shortest_paths(g, from = from, to = target, mode = "out")
  lapply(paths$vpaths, \(p) igraph::V(g)$name[as.integer(p)])
}

shortest_path_string <- function(g, from, target = TARGET) {
  paths <- vapply(geodesics(g, from, target), paste, character(1), collapse = " -> ")
  sort(paths)[[1]]
}

path_multiplicity <- function(g, target = TARGET) {
  names <- reachable_principals(g, target)$name
  tibble::tibble(
    name = names,
    n_paths = vapply(
      names,
      \(n) length(igraph::all_simple_paths(g, n, target, mode = "out")),
      integer(1)
    )
  )
}

# For each group: principals whose geodesics to the target pass through it,
# counting 1/k for a group on one of k equally short paths.
escalation_carriers <- function(g, target = TARGET, exclude = intended_admins(g)) {
  from <- setdiff(reachable_principals(g, target)$name, exclude)
  shares <- lapply(from, \(p) {
    paths <- geodesics(g, p, target)
    via <- unlist(lapply(paths, \(x) setdiff(x[-1], target)))
    table(via) / length(paths)
  })
  shares <- unlist(lapply(shares, \(s) stats::setNames(as.numeric(s), names(s))))
  if (length(shares) == 0) {
    return(tibble::tibble(group = character(), carried = numeric()))
  }
  tibble::tibble(group = names(shares), carried = unname(shares)) |>
    dplyr::summarise(carried = sum(carried), .by = group) |>
    dplyr::arrange(dplyr::desc(carried), group)
}

flagged_edges <- function(g) {
  ids <- which(igraph::E(g)$misconfiguration)
  ends <- igraph::ends(g, ids)
  tibble::tibble(
    misconfig_id = igraph::E(g)$misconfig_id[ids],
    from = ends[, 1],
    to = ends[, 2],
    edge = paste(ends[, 1], "->", ends[, 2]),
    member_type = igraph::E(g)$member_type[ids]
  ) |>
    dplyr::arrange(misconfig_id)
}

delete_named_edges <- function(g, from, to) {
  if (length(from) == 0) return(g)
  igraph::delete_edges(g, igraph::get_edge_ids(g, as.vector(rbind(from, to))))
}

n_reachable <- function(g, target = TARGET) nrow(reachable_principals(g, target))

blast_radius_single <- function(g, target = TARGET) {
  base <- n_reachable(g, target)
  flagged_edges(g) |>
    dplyr::mutate(
      single = vapply(
        seq_along(from),
        \(i) base - n_reachable(delete_named_edges(g, from[i], to[i]), target),
        integer(1)
      )
    )
}

# Greedy: remove the flagged edge with the largest marginal reduction, repeat.
# Ties go to the lowest misconfiguration ID.
blast_radius_sequential <- function(g, target = TARGET) {
  remaining <- flagged_edges(g)
  steps <- list()
  current <- g
  while (nrow(remaining) > 0) {
    before <- n_reachable(current, target)
    after <- vapply(
      seq_len(nrow(remaining)),
      \(i) n_reachable(delete_named_edges(current, remaining$from[i], remaining$to[i]), target),
      integer(1)
    )
    best <- which.max(before - after)
    current <- delete_named_edges(current, remaining$from[best], remaining$to[best])
    steps[[length(steps) + 1]] <- dplyr::mutate(
      remaining[best, ],
      order = length(steps) + 1L,
      marginal = before - after[best],
      still_reachable = after[best]
    )
    remaining <- remaining[-best, ]
  }
  dplyr::bind_rows(steps)
}

# Cheapest set of group-to-group nestings that separates every non-intended
# principal from the target. Principals' own memberships cannot be cut.
min_cut_to_target <- function(g, target = TARGET, exclude = intended_admins(g)) {
  sources <- setdiff(principal_names(g), exclude)
  from_type <- igraph::V(g)$node_type[match(igraph::ends(g, igraph::E(g))[, 1], igraph::V(g)$name)]
  unlimited <- 1e6
  capacity <- ifelse(from_type == "group", 1, unlimited)

  h <- igraph::add_vertices(g, 1, name = "SOURCE")
  h <- igraph::add_edges(h, as.vector(rbind("SOURCE", sources)))
  capacity <- c(capacity, rep(unlimited, length(sources)))

  cut <- igraph::min_cut(h, source = "SOURCE", target = target,
                         capacity = capacity, value.only = FALSE)
  if (cut$value >= unlimited) stop("No finite cut: a principal is a direct member of ", target)
  ends <- igraph::ends(h, cut$cut)
  tibble::tibble(from = ends[, 1], to = ends[, 2]) |> dplyr::arrange(from)
}

# Effective tier is 0 for anything that reaches the target, else the declared tier.
effective_tier <- function(g, target = TARGET) {
  all <- igraph::V(g)$name
  hops <- hops_to_target(g, all, target)
  declared <- igraph::V(g)$tier
  tibble::tibble(
    name = all,
    node_type = igraph::V(g)$node_type,
    intended_admin = igraph::V(g)$intended_admin,
    declared_tier = declared,
    hops = unname(hops),
    effective_tier = ifelse(is.finite(unname(hops)), 0L, declared)
  )
}

# Nodes that reach the target although their declared tier (or role) says they should not.
tier_mismatch <- function(g, target = TARGET) {
  found <- effective_tier(g, target) |>
    dplyr::filter(
      effective_tier == 0, name != target, !intended_admin,
      node_type != "group" | declared_tier >= 2
    )
  next_hop <- vapply(
    found$name,
    \(n) {
      hop <- sort(unique(vapply(geodesics(g, n, target), `[`, character(1), 2)))
      paste(paste(n, "->", hop), collapse = "; ")
    },
    character(1)
  )
  found |>
    dplyr::mutate(first_edge = unname(next_hop)) |>
    dplyr::arrange(node_type != "group", hops, name)
}

# Add k random nestings from Tier 3/4 groups (with no current path) into Tier 2 groups,
# then check whether reachability and the tier rule surface them.
inject_anomalies <- function(g, k = 3, seed = 1, target = TARGET) {
  tiers <- effective_tier(g, target) |> dplyr::filter(node_type == "group")
  sources <- tiers$name[tiers$declared_tier >= 3 & !is.finite(tiers$hops)]
  targets <- tiers$name[tiers$declared_tier == 2]
  set.seed(seed)
  from <- sample(sources, k)
  to <- sample(targets, k, replace = TRUE)
  h <- igraph::add_edges(
    g, as.vector(rbind(from, to)),
    attr = list(misconfiguration = rep(FALSE, k))
  )
  base <- reachable_principals(g, target)$name
  after <- reachable_principals(h, target)$name
  surfaced <- tier_mismatch(h, target)$name
  tibble::tibble(
    from = from,
    to = to,
    newly_exposed = vapply(
      from,
      \(s) {
        members <- igraph::V(h)$name[as.integer(igraph::subcomponent(h, s, mode = "in"))]
        length(intersect(members, setdiff(after, base)))
      },
      integer(1)
    ),
    reaches_target = is.finite(unname(hops_to_target(h, from, target))),
    tier_rule_flags = from %in% surfaced
  )
}

# Principals that lose their path to the target when one edge is removed.
exposed_by_edge <- function(g, from, to, target = TARGET) {
  setdiff(
    reachable_principals(g, target)$name,
    reachable_principals(delete_named_edges(g, from, to), target)$name
  )
}

# TRUE when every simple path from a principal to the target crosses a group of this tier.
all_paths_cross_tier <- function(g, names, tier, target = TARGET) {
  crossing <- igraph::V(g)$name[igraph::V(g)$tier %in% tier]
  vapply(
    names,
    \(n) all(vapply(
      igraph::all_simple_paths(g, n, target, mode = "out"),
      \(p) any(igraph::V(g)$name[as.integer(p)] %in% crossing),
      logical(1)
    )),
    logical(1)
  )
}
