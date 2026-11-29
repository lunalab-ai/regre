fields <- c("St", "At", "Pt", "Et", "At.1", "Pt.1")
means <- c(22.4757913636364, 1.75295727272727, .754545454545455,
           .493181818181818, 1.79609681818182, .709090909090909)
centered <- matrix(c(
  335.450487263659, -6.21691333321818, 21.0676973636364, 9.49185510454545, -10.4977151208045, -2.13067927272728,
  -6.21691333321818, 3.96785820943636, -1.51410872727273, -.163619909090909, -.522818265290909, -2.20880845454545,
  21.0676973636364, -1.51410872727273, 4.53454545454545, .0851818181818182, -1.26574018181818, -1.41090909090909,
  9.49185510454545, -.163619909090909, .0851818181818182, .408477272727273, -.199784377272727, .297363636363636,
  -10.4977151208045, -.522818265290909, -1.26574018181818, -.199784377272727, 3.52778954927727, -1.50227836363636,
  -2.13067927272728, -2.20880845454545, -1.41090909090909, .297363636363636, -1.50227836363636, 4.99818181818182
), 6, 6, byrow = TRUE)
ad <- as.data.frame(sweep(poly(seq_len(22), length(fields)) %*% chol(centered), 2, means, "+"))
names(ad) <- fields

# W14A · 같은 22행에서 AIC로 후보를 탐색합니다.
# W13B의 요약 통계로 재구성한 행입니다. 개별 자료의 잔차 분석에는 쓰지 않습니다.
candidate_terms <- c("At", "Pt", "Et", "At.1", "Pt.1")
selection_data <- ad[complete.cases(ad[c("St", candidate_terms)]), c("St", candidate_terms)]

selection_fit <- function(direction, data = selection_data) {
  # direction: "forward", "backward", "both" 중 하나입니다.
  # 반환값은 시작 모형, 선택된 모형, step() 경로표입니다.
  direction <- match.arg(direction, c("forward", "backward", "both"))
  common <- data[complete.cases(data[c("St", candidate_terms)]), ]
  lower <- St ~ 1
  upper <- reformulate(candidate_terms, response = "St")
  initial <- lm(if (direction == "forward") lower else upper, data = common)
  result <- step(initial, scope = list(lower = lower, upper = upper),
                 direction = direction, trace = 0)
  stopifnot(identical(rownames(model.frame(initial)), rownames(model.frame(result))))
  list(initial = initial, fit = result, path = result$anova)
}

selection_candidates <- function(data = selection_data) {
  # 제외·포함의 모든 조합을 만들어 자료가 같을 때의 AIC를 나란히 봅니다.
  term_sets <- c(list(character()), unlist(lapply(seq_along(candidate_terms), function(k) {
    combn(candidate_terms, k, simplify = FALSE)
  }), recursive = FALSE))
  values <- lapply(term_sets, function(terms) {
    model <- lm(reformulate(if (length(terms)) terms else "1", "St"), data = data)
    data.frame(terms = paste(if (length(terms)) terms else "1", collapse = "+"),
               n = nobs(model), AIC = AIC(model))
  })
  scores <- do.call(rbind, values)
  scores[order(scores$AIC), ]
}

selection_residuals <- function() {
  # 탐색과는 별개의 모의 자료를 적합해 잔차를 읽습니다.
  set.seed(582)
  x <- seq(-1, 1, length.out = 44)
  curved <- lm((4 + 3 * x + 1.7 * x^2 + .12 * rnorm(length(x))) ~ x)
  fan <- lm((4 + 3 * x + (.10 + .65 * (x + 1)) * rnorm(length(x))) ~ x)
  list(curved = curved, fan = fan)
}

plot_selection_residuals <- function(fits = selection_residuals()) {
  old <- par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
  on.exit(par(old))
  labels <- c("Curvature", "Increasing spread")
  for (i in seq_along(fits)) {
    fit <- fits[[i]]
    plot(fitted(fit), resid(fit), main = labels[i], xlab = "Fitted values",
         ylab = "Residuals", pch = 19, col = "#136D74")
    abline(h = 0, lty = 2, col = "#A24E28")
  }
}

# 슬라이드 12. 두 표에서 <none>이 무엇인지 찾으세요.
lower_fit <- lm(St ~ 1, data = selection_data)
upper_fit <- lm(reformulate(candidate_terms, "St"), data = selection_data)
print(add1(lower_fit, scope = formula(upper_fit)))
print(drop1(upper_fit))

# 슬라이드 13. 먼저 실행한 뒤 아래 "forward"를 "backward" 또는 "both"로 고쳐 보세요.
direction <- "forward"
search <- selection_fit(direction)
print(search$path[, c("Step", "AIC")])
print(formula(search$fit))
cat("최종 AIC():", AIC(search$fit), "\n")
cat("서로 같은 행:", nobs(search$initial) == nobs(search$fit), "\n")

# 슬라이드 15. 전체 후보에서 1위와 2위의 차이를 읽으세요.
candidate_scores <- selection_candidates()
print(head(candidate_scores, 4))
plot_selection_residuals()
