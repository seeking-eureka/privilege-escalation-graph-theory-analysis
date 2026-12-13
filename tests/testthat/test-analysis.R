suppressPackageStartupMessages(library(igraph))
source(file.path("..", "..", "R", "analysis.R"))

# ann reaches DA only through G1; bob through G1 or G2 (two equal routes);
# root is a named administrator; cat has no path. G1 -> DA is flagged.
toy_graph <- function() {
  users <- data.frame(
    username = c("ann", "bob", "cat", "root"), user_type = "human",
    department = "IT", is_senior = FALSE,
    intended_admin = c(FALSE, FALSE, FALSE, TRUE)
  )
  groups <- data.frame(
    group_name = c("Domain-Admins", "G1", "G2", "G3"), tier = c(1L, 2L, 3L, 4L)
  )
  memberships <- data.frame(
    member_name = c("ann", "bob", "bob", "cat", "root", "G1", "G2"),
    group_name = c("G1", "G1", "G2", "G3", "Domain-Admins", "Domain-Admins", "Domain-Admins"),
    member_type = c("user", "user", "user", "user", "user", "group", "group"),
    misconfiguration = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE),
    misconfig_id = c(NA, NA, NA, NA, NA, "M1", NA)
  )
  build_privilege_graph(users, groups, memberships)
}

test_that("reachability and hop counts follow membership direction", {
  r <- reachable_principals(toy_graph())
  expect_setequal(r$name, c("ann", "bob", "root"))
  expect_equal(r$path_length[r$name == "root"], 1L)
})

test_that("carriers split credit across equal paths and skip named admins", {
  carried <- with(escalation_carriers(toy_graph()), setNames(carried, group))
  expect_equal(carried[["G1"]], 1.5)
  expect_equal(carried[["G2"]], 0.5)
})

test_that("blast radius counts only principals with no other route", {
  g <- toy_graph()
  expect_equal(blast_radius_single(g)$single, 1L)
  expect_equal(blast_radius_sequential(g)$marginal, 1L)
  expect_equal(exposed_by_edge(g, "G1", "Domain-Admins"), "ann")
})

test_that("minimum cut severs group nestings and leaves the admin alone", {
  cut <- min_cut_to_target(toy_graph())
  expect_setequal(cut$from, c("G1", "G2"))
  expect_true(all(cut$to == "Domain-Admins"))
})

test_that("tier rule flags anything reaching the target below its declared tier", {
  found <- tier_mismatch(toy_graph())$name
  expect_setequal(found, c("G1", "G2", "ann", "bob"))
})

test_that("flags survive the CSV round trip as logicals", {
  ad <- load_ad_data(file.path("..", "..", "data"))
  expect_type(ad$memberships$misconfiguration, "logical")
  expect_equal(sum(ad$memberships$misconfiguration), 6)
})
