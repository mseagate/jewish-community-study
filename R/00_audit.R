# Run from the project folder: Rscript R/00_audit.R "path/to/adults.dta"
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1 || !file.exists(args[1])) {
  stop('Usage: Rscript R/00_audit.R "path/to/adults.dta"', call. = FALSE)
}
if (!requireNamespace("haven", quietly = TRUE)) {
  stop('Install the Stata file reader first with install.packages("haven") in R.', call. = FALSE)
}

adults <- haven::read_dta(args[1])
respondents <- subset(adults, adult_row == 1 & is.finite(resp_jhhwt) & resp_jhhwt > 0)
jewish <- subset(respondents, rjewish == 1)
cat(sprintf("%d rows and %d variables | %d positive-weight respondents | %d Jewish\n",
            nrow(adults), ncol(adults), nrow(respondents), nrow(jewish)))
cat(sprintf("Positive-weight respondent rows unique by household ID: %s\n",
            !anyDuplicated(respondents$respid)))

# In Stata, . is an ordinary missing value and .a, .b, etc. carry extra labels.
# Keep those distinctions when counting codes. No individual records are printed.
stata_code <- function(x) {
  value <- as.numeric(x)
  result <- as.character(value)
  result[is.na(value)] <- "."
  tagged <- haven::is_tagged_na(value)
  result[tagged] <- paste0(".", haven::na_tag(value[tagged]))
  result
}

codes <- list(nyjcommunity = 1:4, jimport = 1:4, jprograms = 1:4,
              jprayer = 1:5, shabbat = 1:3)
for (name in names(codes)) {
  answers <- jewish[[name]]
  cat("\n", name, "\n", sep = "")
  labels <- attr(answers, "labels")
  print(data.frame(code = stata_code(labels), label = names(labels)), row.names = FALSE)
  print(table(stata_code(answers)))
  cat("Substantive answers:", sum(as.numeric(answers) %in% codes[[name]]), "\n")
}

cat("\nIdentity importance by interview mode and split form\n")
print(with(jewish, table(identity = stata_code(jimport), mode = stata_code(xchannel),
                         form = stata_code(hsampleab))))
cat("\nProgram codes among people routed past the prayer item\n")
print(table(stata_code(jewish$jprograms[which(jewish$jprayer == 7)])))

# Candidate fields still need to be confirmed against the survey methodology.
variable_labels <- vapply(adults, function(x) {
  label <- attr(x, "label")
  if (is.null(label)) "" else label
}, character(1))
candidate <- grepl("weight|strat|cluster|design|replic|sample|\\bpsu\\b|recontact",
                   paste(names(adults), variable_labels), ignore.case = TRUE)
cat("\nPossible design fields to check against the methodology\n")
print(variable_labels[candidate])
