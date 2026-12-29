# Run with Rscript from any directory. Requires Python 3, ggplot2 and svglite.
library(ggplot2)
library(svglite)
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
folder <- dirname(normalizePath(script))
# Always rebuild the inputs from the current immutable response JSON files.
python <- Sys.which("python3")
if (!nzchar(python)) stop("Python 3 is required to refresh response data")
status <- system2(python, shQuote(file.path(folder, "export_responses.py")))
if (status != 0) stop("Response export failed; analysis was not regenerated")
ratings <- read.csv(file.path(folder, "test_response.csv"), check.names = FALSE)
attention <- read.csv(file.path(folder, "attention_rating.csv"))
# Python's CSV writer uses True/False; parse these explicitly for R.
stopifnot(all(tolower(attention$correct) %in% c("true", "false")))
attention$correct <- tolower(attention$correct) == "true"
minimum_attention_accuracy <- 0.75
maximum_mean_rating_correlation <- 0.75
# Match expression labels across slider order and pool both target colors.
# Each pair's "other" response is a distinct option. The fitted mean for each
# option is calculated across all test trials of that participant.
correlation_long <- rbind(
  data.frame(id = ratings$id, expression = ratings$modal1, rating = ratings$rating1),
  data.frame(id = ratings$id, expression = ratings$modal2, rating = ratings$rating2),
  data.frame(id = ratings$id,
             expression = paste("other", pmin(ratings$modal1, ratings$modal2),
                                pmax(ratings$modal1, ratings$modal2), sep = "_"),
             rating = ratings$rating_other)
)
correlation_long$mean_rating <- ave(correlation_long$rating,
  correlation_long$id, correlation_long$expression, FUN = mean)
eligibility <- do.call(rbind, lapply(sort(unique(ratings$id)), function(id) {
  x <- correlation_long[correlation_long$id == id, ]
  r <- if (nrow(x) >= 2 && sd(x$rating) > 0 && sd(x$mean_rating) > 0)
    cor(x$rating, x$mean_rating, method = "pearson") else NA_real_
  checks <- attention$correct[attention$id == id]
  attention_accuracy <- if (length(checks)) mean(checks) else NA_real_
  # Apply only the two requested exclusion rules. An undefined correlation
  # is not evidence that r > 0.75; absent checks cannot establish >25% wrong.
  correlation_pass <- !is.finite(r) || r <= maximum_mean_rating_correlation
  attention_pass <- !is.finite(attention_accuracy) ||
    attention_accuracy >= minimum_attention_accuracy
  conditions <- unique(ratings$condition[ratings$id == id])
  stopifnot(length(conditions) == 1)
  data.frame(id = id, condition = conditions,
             ratings = nrow(x), mean_rating_correlation = r,
             attention_checks = length(checks), attention_correct = sum(checks),
             attention_wrong = sum(!checks), attention_accuracy = attention_accuracy,
             correlation_pass = correlation_pass, attention_pass = attention_pass,
             included = correlation_pass && attention_pass)
}))
write.csv(eligibility, file.path(folder, "participant_filtering.csv"), row.names = FALSE)
total_participants <- nrow(eligibility)
total_trials <- nrow(ratings)
ratings <- ratings[ratings$id %in% eligibility$id[eligibility$included], ]
write.csv(ratings, file.path(folder, "filtered_response.csv"), row.names = FALSE)
if (!all(c("cautious", "confident") %in% ratings$condition))
  stop("Both conditions need participants passing correlation and attention criteria")
panel_order <- c("cautious speaker", "confident speaker")

# Reuse the reference plotting function without executing its reports or fits.
reference <- file.path(folder, "../../adapt_uncertain/experiments/1_context_adapt/analysis/plot_ratings.R")
for (code in parse(reference)) {
  if (is.call(code) && identical(code[[1]], as.name("<-")) &&
      is.symbol(code[[2]]) &&
      as.character(code[[2]]) %in% c("plot_comparison", "linear_tie_point")) eval(code)
}

# Integrate the piecewise-linear curves shown in the figures, on p = 0–1.
auc <- function(p, y) sum(diff(p) * (head(y, -1) + tail(y, -1)) / 2)
html_table <- function(x) {
  cells <- apply(x, 1, function(row) paste0("<tr><td>", paste(row, collapse = "</td><td>"), "</td></tr>"))
  paste0("<table><thead><tr><th>", paste(names(x), collapse = "</th><th>"),
         "</th></tr></thead><tbody>", paste(cells, collapse = ""), "</tbody></table>")
}
fmt <- function(x) ifelse(is.finite(x), sprintf("%.3f", x), "NA")
report <- c('<!DOCTYPE html><html lang="en"><meta charset="utf-8">',
  '<title>Rating curves and speaker contrasts</title>',
  '<style>body{font:17px system-ui;max-width:1200px;margin:40px auto;padding:0 20px;color:#222}svg{width:100%;height:auto}table{border-collapse:collapse;margin:20px 0}td,th{padding:10px 16px;border-bottom:1px solid #ddd;text-align:right}td:first-child,th:first-child{text-align:left}p{line-height:1.6}</style>',
  '<body><h1>Rating curves and speaker contrasts</h1>',
  sprintf('<p>Data refreshed from hosting/private/responses, hosting/private/response_history/batch1, and hosting/private/response_history/trial1 only on %s: %d participants and %d test trials (%d cautious; %d confident participants).</p>',
          format(Sys.time(), "%Y-%m-%d %H:%M %Z"), length(unique(ratings$id)),
          nrow(ratings), length(unique(ratings$id[ratings$condition == "cautious"])),
          length(unique(ratings$id[ratings$condition == "confident"]))),
  sprintf('<p>Included %d of %d participants (%d of %d test trials). Exclude participants with more than 25%% wrong attention checks or Pearson correlation greater than 0.75 between their actual test ratings and their per-expression mean ratings. The former blue/orange correlation filter is not applied. Per-participant decisions are saved in participant_filtering.csv; included test rows are saved in filtered_response.csv.</p>',
          length(unique(ratings$id)), total_participants, nrow(ratings), total_trials),
  '<p>Attention checks are pooled across test and exposure phases. Correct means within ±30 percentage points (inclusive) of the target-color probability. Exactly 25% wrong passes. Expression means pool blue and orange scenes, match expression labels regardless of slider position, and keep each pair’s other option separate. Each actual rating is paired with that participant’s mean for the same expression; one Pearson correlation pools both expression pairs and other options. Exactly r = 0.75 passes. Undefined correlations and absent attention checks do not trigger either exclusion rule.</p>',
  sprintf('<p>Attention exclusions: %d; mean-rating correlation exclusions: %d; both: %d. Undefined correlations: %d; participants without attention checks: %d.</p>',
          sum(!eligibility$attention_pass), sum(!eligibility$correlation_pass),
          sum(!eligibility$attention_pass & !eligibility$correlation_pass),
          sum(!is.finite(eligibility$mean_rating_correlation)),
          sum(eligibility$attention_checks == 0)),
  '<p>Ratings are averaged within participant, then across included participants, pooling male and female speakers. Shading shows pointwise 95% participant-bootstrap intervals.</p>',
  '<p>A = AUC(weak) − AUC(strong), integrating the displayed piecewise-linear curves over event probability 0–1, with ratings on 0–100. ΔA = A(cautious) − A(confident), in rating points. T is the unique positive-to-negative crossing of weak minus strong, linearly interpolated using the reference analysis rule; endpoint equalities alone do not count. ΔT = T(cautious) − T(confident), reported in probability percentage points. Positive contrasts mean greater relative preference for the weak expression, or a later crossover, for cautious speakers.</p>',
  '<p>Contrast intervals use 10,000 independent participant resamples within each condition, preserving each participant’s entire curve. ΔT intervals are conditional on both resampled conditions having identifiable crossovers; the valid-resample percentage is shown. Gray dashed lines mark the supplied pretest references.</p>')
results <- list()
set.seed(20261217)
pairs <- list(c("might", "probably"), c("could", "think"))
references <- c(62.7777777777778, 66.9410319410319) / 100
for (i in seq_along(pairs)) {
  a <- pairs[[i]][1]
  b <- pairs[[i]][2]
  # Match by modal label, regardless of which sentence was presented first.
  selected <- ratings[(ratings$modal1 == a & ratings$modal2 == b) |
                      (ratings$modal1 == b & ratings$modal2 == a), ]
  metadata <- data.frame(id = selected$id,
                         panel = paste(selected$condition, "speaker"),
                         target_p = selected$percentage)
  long <- rbind(
    cbind(metadata, expression = selected$modal1, rating = selected$rating1 * 100),
    cbind(metadata, expression = selected$modal2, rating = selected$rating2 * 100),
    cbind(metadata, expression = "other", rating = selected$rating_other * 100)
  )
  # Average repeated observations within ID before averaging across IDs.
  participant_means <- aggregate(rating ~ id + panel + target_p + expression,
                                 long, mean)
  groups <- split(participant_means, with(participant_means,
                  interaction(panel, target_p, expression, drop = TRUE)))
  summary <- do.call(rbind, lapply(groups, function(group) {
    x <- group$rating
    draws <- matrix(sample(x, length(x) * 10000, replace = TRUE), nrow = length(x))
    interval <- quantile(colMeans(draws), c(0.025, 0.975), names = FALSE)
    data.frame(panel = group$panel[1], target_p = group$target_p[1],
               expression = group$expression[1], mean = mean(x),
               lower = interval[1], upper = interval[2])
  }))
  summary <- summary[order(summary$panel, summary$expression, summary$target_p), ]
  plot <- plot_comparison(summary, a, b)
  plot$labels$linetype <- NULL
  # Preserve reference styling; replace dashed curves/error bars with solid
  # curves and pointwise 95% participant-bootstrap confidence ribbons.
  plot$layers <- list(
    geom_vline(xintercept = references[i], color = "#BDBDBD",
               linetype = "longdash", linewidth = 1.2),
    geom_ribbon(aes(ymin = lower, ymax = upper, fill = expression),
                alpha = 0.18, colour = NA, linetype = 0, show.legend = FALSE),
    geom_line(linewidth = 1.4, linetype = "solid")
  )
  plot <- plot +
    scale_fill_manual(values = setNames(c("#7FB52E", "#4485C5", "#999999"),
                                        c(a, b, "other")), guide = "none") +
    guides(linetype = "none", color = guide_legend(nrow = 1,
           override.aes = list(linetype = "solid")))
  output <- file.path(folder, paste0("rating_", a, "_", b, ".pdf"))
  ggsave(output, plot, width = 14, height = 6.5, device = "pdf",
         bg = "white", useDingbats = FALSE)
  cat("Saved", output, "\n")

  # Bootstrap whole participant curves, retaining weak/strong pairing.
  metrics <- lapply(panel_order, function(panel) {
    x <- participant_means[participant_means$panel == panel, ]
    weak <- x[x$expression == a, c("id", "target_p", "rating")]
    strong <- x[x$expression == b, c("id", "target_p", "rating")]
    paired <- merge(weak, strong, by = c("id", "target_p"), suffixes = c("_weak", "_strong"))
    p <- sort(unique(paired$target_p))
    ids <- sort(unique(paired$id))
    stopifnot(nrow(paired) == length(ids) * length(p), min(p) == 0, max(p) == 1)
    curves <- function(column) t(vapply(ids, function(id) {
      z <- paired[paired$id == id, ]
      z[[column]][match(p, z$target_p)]
    }, numeric(length(p))))
    weak_curves <- curves("rating_weak")
    strong_curves <- curves("rating_strong")
    difference <- weak_curves - strong_curves
    observed <- colMeans(difference)
    tie <- linear_tie_point(p, observed)
    weights <- rmultinom(10000, length(ids), rep(1 / length(ids), length(ids))) / length(ids)
    sampled <- t(difference) %*% weights
    list(n = length(ids), weak = auc(p, colMeans(weak_curves)),
         strong = auc(p, colMeans(strong_curves)), A = auc(p, observed),
         T = tie$pstar, status = tie$status,
         boot_A = apply(sampled, 2, function(y) auc(p, y)),
         boot_T = apply(sampled, 2, function(y) linear_tie_point(p, y)$pstar))
  })
  delta_A <- metrics[[1]]$A - metrics[[2]]$A
  delta_T <- (metrics[[1]]$T - metrics[[2]]$T) * 100
  boot_A <- metrics[[1]]$boot_A - metrics[[2]]$boot_A
  boot_T <- (metrics[[1]]$boot_T - metrics[[2]]$boot_T) * 100
  valid <- is.finite(boot_T)
  ci_A <- quantile(boot_A, c(.025, .975), names = FALSE)
  ci_T <- if (any(valid)) quantile(boot_T[valid], c(.025, .975), names = FALSE) else c(NA, NA)
  results[[i]] <- data.frame(pair = paste(a, b, sep = "_"),
    delta_A = delta_A, delta_A_lower = ci_A[1], delta_A_upper = ci_A[2],
    delta_T_pp = delta_T, delta_T_lower_pp = ci_T[1], delta_T_upper_pp = ci_T[2],
    valid_T_bootstrap_pct = mean(valid) * 100)
  condition_table <- do.call(rbind, lapply(seq_along(metrics), function(j) {
    m <- metrics[[j]]
    data.frame(Condition = panel_order[j], IDs = m$n, `AUC weak` = fmt(m$weak),
      `AUC strong` = fmt(m$strong), `A (weak − strong)` = fmt(m$A),
      `T (%)` = fmt(m$T * 100), `T status` = m$status, check.names = FALSE)
  }))
  contrast_table <- data.frame(Metric = c("ΔA", "ΔT (percentage points)"),
    `Cautious − confident` = fmt(c(delta_A, delta_T)),
    `95% bootstrap interval` = c(paste(fmt(ci_A), collapse = " to "), paste(fmt(ci_T), collapse = " to ")),
    check.names = FALSE)
  svg_path <- tempfile(fileext = ".svg")
  # Keep SVG labels as text and match the PDF device's default Helvetica.
  ggsave(svg_path, plot + theme(text = element_text(family = "Helvetica")),
         width = 14, height = 6.5, device = svglite::svglite)
  svg <- readLines(svg_path, warn = FALSE)
  svg <- svg[seq.int(grep("^<svg", svg)[1], length(svg))]
  # Clip IDs must be unique when two SVGs share an HTML page.
  svg <- gsub('id="', paste0('id="pair', i, '_'), svg, fixed = TRUE)
  svg <- gsub("id='", paste0("id='pair", i, "_"), svg, fixed = TRUE)
  svg <- gsub('href="#', paste0('href="#pair', i, '_'), svg, fixed = TRUE)
  svg <- gsub('url(#', paste0('url(#pair', i, '_'), svg, fixed = TRUE)
  unlink(svg_path)
  report <- c(report, paste0("<h2>", a, " / ", b, " / other</h2>"), svg,
    html_table(condition_table), html_table(contrast_table),
    sprintf("<p>Identifiable ΔT bootstrap resamples: %.2f%% (%d / 10,000).</p>", mean(valid) * 100, sum(valid)))
}
write.csv(do.call(rbind, results), file.path(folder, "rating_contrasts.csv"), row.names = FALSE)
writeLines(c(report, "</body></html>"), file.path(folder, "plot_rating.html"), useBytes = TRUE)
print(do.call(rbind, results), row.names = FALSE)
cat("Saved", file.path(folder, "plot_rating.html"), "\n")
