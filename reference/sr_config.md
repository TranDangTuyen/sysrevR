# Read and validate a sysrev.yml configuration

Read and validate a sysrev.yml configuration

## Usage

``` r
sr_config(path = "sysrev.yml", sources = NULL)
```

## Arguments

- path:

  Path to the YAML file.

- sources:

  Optional override of \`sources\` in the file, e.g. \`c("openalex",
  "scopus")\` for a preview while another database is still downloading.

## Value

An object of class \`sr_config\`.

## Examples

``` r
f <- system.file("templates", "sysrev_en.yml", package = "sysrevR")
cfg <- sr_config(f)
cfg
#> sysrevR project: paper8_JBEF
#>   sources:   OpenAlex + Web of Science + Scopus
#>   period:    1990-01-01 - search date
#>   blocks:    4 (6 queries)
#>   intersect: 4
#>   output:    /home/runner/work/_temp/Library/sysrevR/templates/sysrev_output/openalex_wos_scopus
cfg$searches[, c("qid", "role", "query")]
#>               qid         role
#> 1        B1_cpt_1        block
#> 2        B1_cpt_2        block
#> 3  B2_sentiment_1        block
#> 4     B3_rlport_1        block
#> 5     B3_rlport_2        block
#> 6    B4_vietnam_1        block
#> 7      X_cpt_rl_1 intersection
#> 8     X_sent_rl_1 intersection
#> 9    X_cpt_sent_1 intersection
#> 10       X_all3_1 intersection
#>                                                                                                       query
#> 1              ("prospect theory" OR "loss aversion") AND (portfolio OR "asset pricing" OR "stock returns")
#> 2                             "probability weighting" AND (portfolio OR "asset pricing" OR "stock returns")
#> 3                        "investor sentiment" AND ("stock returns" OR "asset pricing" OR "sentiment index")
#> 4   "reinforcement learning" AND ("portfolio management" OR "portfolio optimization" OR "asset allocation")
#> 5                                   "reinforcement learning" AND ("stock trading" OR "algorithmic trading")
#> 6  Vietnam AND ("investor sentiment" OR "behavioral finance" OR "behavioural finance" OR herding) AND stock
#> 7                                       ("prospect theory" OR "loss aversion") AND "reinforcement learning"
#> 8                                         sentiment AND "reinforcement learning" AND (portfolio OR trading)
#> 9                                           ("prospect theory" OR "loss aversion") AND "investor sentiment"
#> 10                        ("prospect theory" OR "loss aversion") AND sentiment AND "reinforcement learning"
```
