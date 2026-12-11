# Rscript R/03_adjusted_associations.R "path/to/adults.dta"
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1 || !file.exists(args[1])) {
  stop('Usage: Rscript R/03_adjusted_associations.R "path/to/adults.dta"',
       call. = FALSE)
}
for (package in c("haven", "MASS", "jsonlite", "sandwich")) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop(sprintf('Install the %s package in R before running this script.', package), call. = FALSE)
  }
}

adults <- haven::read_dta(args[1], col_select = c(
  adult_row, rjewish, resp_jhhwt, nyjcommunity, jimport, jprograms, jprayer,
  shabbat, adult_age4, county, denom4, haredi
))
jewish <- subset(adults, adult_row == 1 & rjewish == 1 &
                   is.finite(resp_jhhwt) & resp_jhhwt > 0)

behaviors <- list(jprograms = 1:4, jprayer = 1:5, shabbat = c(3, 2, 1))
behavior_titles <- c(jprograms = "Jewish programs", jprayer = "Prayer services",
                     shabbat = "Marking Shabbat")
outcomes <- c(nyjcommunity = "Community connection", jimport = "Identity importance")
outcome_top <- c(nyjcommunity = "A lot", jimport = "A great deal")

# Factor levels use audited response codes. Other codes become missing.
# Keep the same respondents in the main and denomination sensitivity fits.
for (name in names(behaviors)) {
  jewish[[name]] <- factor(as.numeric(jewish[[name]]), levels = behaviors[[name]])
}
jewish$age <- factor(as.numeric(jewish$adult_age4), levels = 1:4)
jewish$county <- factor(as.numeric(jewish$county), levels = 1:8)
jewish$denomination <- factor(as.numeric(jewish$denom4), levels = 1:4)

ordered_model <- y ~ jprograms + jprayer + shabbat + age + county
denomination_model <- update(ordered_model, . ~ . + denomination)

fit_ordered <- function(formula, sample, ...) {
  # polr's starting-value regression can warn about non-integer weighted counts.
  # They are expected with the normalized survey weights used here.
  model <- withCallingHandlers(
    MASS::polr(formula, data = sample, weights = fit_weight,
               method = "logistic", ...),
    warning = function(w) {
      if (grepl("non-integer #successes", conditionMessage(w), fixed = TRUE)) {
        invokeRestart("muffleWarning")
      }
    }
  )
  if (model$convergence != 0) stop("Ordered model did not converge.", call. = FALSE)
  model
}

# For the highest outcome, compare model probabilities averaged over the same
# weighted respondent profiles. Only the selected behavior changes.
predict_percentages <- function(fit, sample, binary = FALSE) {
  vapply(names(behaviors), function(behavior) {
    group_levels <- levels(sample[[behavior]])
    levels_to_compare <- group_levels[c(1, length(group_levels))]
    vapply(levels_to_compare, function(level) {
      scenario <- sample
      scenario[[behavior]][] <- level
      probability <- if (binary) {
        predict(fit, newdata = scenario, type = "response")
      } else {
        predict(fit, newdata = scenario, type = "probs")[, "4"]
      }
      100 * weighted.mean(probability, sample$fit_weight)
    }, numeric(1), USE.NAMES = FALSE)
  }, numeric(2))
}

make_labels <- function(behavior) {
  labels <- attr(adults[[behavior]], "labels")
  codes <- behaviors[[behavior]]
  names(labels)[match(codes[c(1, length(codes))], as.numeric(labels))]
}

# Linearize a weighted contrast. Each respondent contributes to the model fit
# (the score times inverse information) and to the average over profiles.
# Combining both terms keeps their covariance and lets us compare two gaps.
contrast_contributions <- function(fit, sample, differences) {
  beta <- coef(fit)
  thresholds <- fit$zeta
  terms_without_y <- delete.response(terms(fit))
  score <- sandwich::estfun(fit)
  influence_parameters <- score %*% sandwich::bread(fit)
  weights <- sample$fit_weight / mean(sample$fit_weight)

  vapply(names(behaviors), function(behavior) {
    group_levels <- levels(sample[[behavior]])
    predictions <- lapply(group_levels[c(1, length(group_levels))], function(level) {
      scenario <- sample
      scenario[[behavior]][] <- level
      x <- model.matrix(terms_without_y, data = scenario)[, names(beta), drop = FALSE]
      p <- plogis(drop(x %*% beta) - tail(thresholds, 1))
      slope <- 100 * p * (1 - p) * weights
      gradient <- c(colMeans(x * slope), rep(0, length(thresholds) - 1), -mean(slope))
      list(percent = 100 * p, gradient = gradient)
    })
    individual <- predictions[[2]]$percent - predictions[[1]]$percent
    gradient <- predictions[[2]]$gradient - predictions[[1]]$gradient
    stopifnot(isTRUE(all.equal(weighted.mean(individual, weights),
                              unname(differences[behavior]), tolerance = 1e-8)))
    drop(influence_parameters %*% gradient) + weights * (individual - differences[behavior])
  }, numeric(nrow(sample)))
}

approximate_interval <- function(estimate, contributions) {
  standard_error <- sd(contributions) / sqrt(length(contributions))
  unname(estimate + qnorm(c(0.025, 0.975)) * standard_error)
}

published <- list()
table_rows <- list()
for (outcome in names(outcomes)) {
  sample <- jewish
  sample$y <- ordered(as.numeric(sample[[outcome]]), levels = 1:4)
  needed <- c(names(behaviors), "age", "county", "denomination", "y")
  sample <- sample[complete.cases(sample[needed]), ]
  sample$fit_weight <- sample$resp_jhhwt / mean(sample$resp_jhhwt)
  main_fit <- fit_ordered(ordered_model, sample, Hess = TRUE)
  point <- predict_percentages(main_fit, sample)
  differences <- point[2, ] - point[1, ]
  denom_fit <- fit_ordered(denomination_model, sample)
  denom_point <- predict_percentages(denom_fit, sample)
  sample$top <- as.integer(sample$y == "4")
  top_fit <- glm(update(ordered_model, top ~ .), family = quasibinomial(),
                 data = sample, weights = fit_weight)
  stopifnot(top_fit$converged)
  top_point <- predict_percentages(top_fit, sample, binary = TRUE)

  # Treat rows as independent with supplied weights fixed. This approximation
  # cannot incorporate unprovided sampling strata or replicate weights.
  influence <- contrast_contributions(main_fit, sample, differences)
  limits <- vapply(names(behaviors), function(behavior) {
    approximate_interval(differences[behavior], influence[, behavior])
  }, numeric(2))
  rank <- names(sort(differences, decreasing = TRUE))
  rank_difference <- differences[rank[1]] - differences[rank[2]]
  rank_influence <- influence[, rank[1]] - influence[, rank[2]]
  rank_interval <- approximate_interval(rank_difference, rank_influence)

  rows <- lapply(names(behaviors), function(behavior) {
    labels <- make_labels(behavior)
    codes <- levels(sample[[behavior]])
    raw_percentages <- vapply(codes[c(1, length(codes))], function(code) {
      in_group <- sample[[behavior]] == code
      100 * weighted.mean(sample$top[in_group], sample$fit_weight[in_group])
    }, numeric(1))
    list(behavior = behavior, title = unname(behavior_titles[behavior]),
         least = labels[1], most = labels[2],
         unadjustedDifference = unname(diff(raw_percentages)),
         leastPercent = unname(point[1, behavior]), mostPercent = unname(point[2, behavior]),
         difference = unname(differences[behavior]),
         lower = limits[1, behavior], upper = limits[2, behavior],
         withDenomination = denom_point[2, behavior] - denom_point[1, behavior],
         topAnswerOnly = top_point[2, behavior] - top_point[1, behavior])
  })
  published[[outcome]] <- list(
    title = unname(outcomes[outcome]), topAnswer = unname(outcome_top[outcome]),
    n = nrow(sample), haredi = sum(sample$haredi == 1, na.rm = TRUE),
    rows = rows, ranking = list(first = rank[1], second = rank[2],
      difference = unname(rank_difference),
      lower = rank_interval[1], upper = rank_interval[2])
  )
  table_rows[[outcome]] <- do.call(rbind, lapply(rows, function(row) {
    data.frame(outcome = outcome, n = nrow(sample), row, check.names = FALSE)
  }))
  cat(sprintf("\n%s: %d complete records, including %d with the Haredi flag.\n",
              outcomes[outcome], nrow(sample), published[[outcome]]$haredi))
  print(table_rows[[outcome]][, c("title", "leastPercent", "mostPercent", "difference", "lower",
                                  "upper", "withDenomination", "topAnswerOnly")],
        digits = 5, row.names = FALSE)
}

dir.create("results", showWarnings = FALSE)
dir.create("docs", showWarnings = FALSE)
write.csv(do.call(rbind, table_rows), "results/adjusted_associations.csv", row.names = FALSE)
payload <- jsonlite::toJSON(list(outcomes = published), auto_unbox = TRUE,
                           pretty = TRUE, digits = 7)
writeLines(c("// Generated by R/03_adjusted_associations.R. Group summaries only.",
             paste0("window.adjustedAssociations = ", payload, ";")),
           "docs/adjusted-associations.js", useBytes = TRUE)
