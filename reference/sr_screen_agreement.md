# Agreement between two reviewers

Cohen's kappa for the records both reviewers decided in the worksheet.

## Usage

``` r
sr_screen_agreement(sheet, reviewers = c("R1", "R2"))
```

## Arguments

- sheet:

  The worksheet: a data frame or the path of \`review_sheet.csv\`.

- reviewers:

  The two reviewer codes to compare.

## Value

A list with \`n\` (records decided by both), \`agree\`, \`percent\`,
\`kappa\`, \`table\` and \`disagreements\` (data frame), of class
\`sr_agreement\`.

## Examples

``` r
w <- data.frame(id = 1:6, title = letters[1:6], decision_R1 = c(1, 1, 0, 0, 1, 0),
                decision_R2 = c(1, 0, 0, 0, 1, 0))
sr_screen_agreement(w)
#> Agreement R1 vs R2: 6 records decided by both, 5 agree (83.3%), Cohen's kappa = 0.67
#>   1 disagreements: fill `final` in the worksheet
```
