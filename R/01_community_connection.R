# Run from the project folder: Rscript R/01_community_connection.R "path/to/adults.dta"
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1 || !file.exists(args[1])) {
  stop('Usage: Rscript R/01_community_connection.R "path/to/adults.dta"', call. = FALSE)
}
if (!requireNamespace("haven", quietly = TRUE)) {
  stop('Install the Stata file reader first with install.packages("haven") in R.', call. = FALSE)
}

# Read only the five columns used here. as.numeric keeps the survey codes.
adults <- haven::read_dta(
  args[1], col_select = c(adult_row, rjewish, resp_jhhwt, nyjcommunity, jprograms)
)
for (name in names(adults)) {
  adults[[name]] <- as.numeric(adults[[name]])
}

# Keep the adult who answered for themself, identifies as Jewish, and has a weight.
jewish <- subset(adults, adult_row == 1 & rjewish == 1 &
                   is.finite(resp_jhhwt) & resp_jhhwt > 0)
connection_labels <- c("Not at all", "Only a little", "Some", "A lot")
program_labels <- c("Never", "Every few months", "One to three times a month",
                    "Once a week or more")

# Only the four substantive answer codes enter each denominator.
connection <- subset(jewish, nyjcommunity %in% 1:4)
programs <- subset(jewish, jprograms %in% 1:4)
both <- subset(connection, jprograms %in% 1:4)
stopifnot(nrow(connection) > 0, nrow(programs) > 0, nrow(both) > 0)

connection_weight <- vapply(1:4, function(code) {
  sum(connection$resp_jhhwt[connection$nyjcommunity == code])
}, numeric(1))
overall <- data.frame(
  connection = connection_labels,
  unweighted_n = tabulate(connection$nyjcommunity, nbins = 4),
  weighted_percent = 100 * connection_weight / sum(connection_weight)
)

# A weighted mean of TRUE/FALSE is the weighted share answering “A lot.”
# The denominator is the sum of weights within each program-frequency group.
by_program <- do.call(rbind, lapply(1:4, function(code) {
  group <- both[both$jprograms == code, ]
  stopifnot(nrow(group) > 0)
  top <- group$nyjcommunity == 4
  data.frame(
    program_frequency = program_labels[code], unweighted_n = nrow(group),
    weighted_group_total = sum(group$resp_jhhwt),
    weighted_a_lot_total = sum(group$resp_jhhwt[top]),
    weighted_percent_a_lot = 100 * weighted.mean(top, group$resp_jhhwt)
  )
}))
stopifnot(abs(sum(overall$weighted_percent) - 100) < 1e-8,
          sum(by_program$unweighted_n) == nrow(both))

# Save only group summaries and the chart. The input stays in its original location.
dir.create("results", showWarnings = FALSE)
write.csv(overall, "results/community_connection.csv", row.names = FALSE)
write.csv(by_program, "results/community_connection_by_programs.csv", row.names = FALSE)

png("results/community_connection_by_programs.png", width = 1550, height = 970,
    res = 165, bg = "#FFFFFF")
par(mar = c(7, 15, 6.6, 2.4), family = "sans", fg = "#24344A", xaxs = "i")
percent <- rev(by_program$weighted_percent_a_lot)
positions <- barplot(percent, horiz = TRUE, xlim = c(0, 102), axes = FALSE,
                     border = NA, col = "#216768", width = 0.72, space = 0.55)
axis(1, at = seq(0, 100, 25), labels = paste0(seq(0, 100, 25), "%"),
     col = "#8A9BA8", col.axis = "#42556A", tck = -0.015, cex.axis = 0.86)
axis(2, at = positions, labels = rev(program_labels), las = 1, tick = FALSE,
     col.axis = "#24344A", cex.axis = 0.94, hadj = 1)
text(percent + 1.8, positions, sprintf("%.1f%%", percent), pos = 4,
     offset = 0, col = "#24344A", font = 2, cex = 0.92)
mtext("Feeling part of a Jewish community in New York", side = 3, line = 3.9,
      at = 0, adj = 0, cex = 1.30, font = 2, xpd = NA)
mtext('Share answering "A lot," by Jewish program participation in the past year',
      side = 3, line = 2.3, at = 0, adj = 0, cex = 0.92, xpd = NA)
mtext(sprintf("Source: 2023 Jewish Community Study of New York (%s valid responses).",
              format(nrow(both), big.mark = ",")), side = 1, line = 3.5, at = 0, adj = 0,
      col = "#42556A", cex = 0.76, xpd = NA)
mtext("Percentages use respondent weights. Programs exclude prayer services.",
      side = 1, line = 4.7, at = 0, adj = 0, col = "#42556A", cex = 0.76, xpd = NA)
invisible(dev.off())

cat(sprintf("Positive-weight Jewish respondents: %d\n", nrow(jewish)))
cat(sprintf("Valid connection: %d | Valid programs: %d | Both: %d\n",
            nrow(connection), nrow(programs), nrow(both)))
print(overall, row.names = FALSE, digits = 5)
cat(sprintf("Some or a lot: %.2f%%\n", sum(overall$weighted_percent[3:4])))
print(by_program[, c("program_frequency", "unweighted_n", "weighted_percent_a_lot")],
      row.names = FALSE, digits = 5)
