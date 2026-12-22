# Download progress of every query and source

Download progress of every query and source

## Usage

``` r
sr_progress(cfg, sources = SOURCES)
```

## Arguments

- cfg:

  An \`sr_config\`.

- sources:

  Sources to report (default: all three, so a paused source stays
  visible).

## Value

A data frame with one row per (source, query).

## Examples

``` r
d <- file.path(tempdir(), "sysrev_progress_demo")
cfg <- sr_config(sr_init(d, language = "en", overwrite = TRUE))
#> Created /tmp/RtmpLOK15w/sysrev_progress_demo/sysrev.yml. Next: edit it, then sr_set_key("scopus") / sr_set_key("wos") / sr_set_key("openalex"), then sr_run("/tmp/RtmpLOK15w/sysrev_progress_demo/sysrev.yml").
head(sr_progress(cfg, sources = "scopus"))   # nothing downloaded yet
#>   source            qid       search  role
#> 1 scopus       B1_cpt_1       B1_cpt block
#> 2 scopus       B1_cpt_2       B1_cpt block
#> 3 scopus B2_sentiment_1 B2_sentiment block
#> 4 scopus    B3_rlport_1    B3_rlport block
#> 5 scopus    B3_rlport_2    B3_rlport block
#> 6 scopus   B4_vietnam_1   B4_vietnam block
#>                                                                                                                                                               sent
#> 1             TITLE-ABS-KEY(("prospect theory" OR "loss aversion") AND (portfolio OR "asset pricing" OR "stock returns")) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#> 2                            TITLE-ABS-KEY("probability weighting" AND (portfolio OR "asset pricing" OR "stock returns")) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#> 3                       TITLE-ABS-KEY("investor sentiment" AND ("stock returns" OR "asset pricing" OR "sentiment index")) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#> 4  TITLE-ABS-KEY("reinforcement learning" AND ("portfolio management" OR "portfolio optimization" OR "asset allocation")) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#> 5                                  TITLE-ABS-KEY("reinforcement learning" AND ("stock trading" OR "algorithmic trading")) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#> 6 TITLE-ABS-KEY(Vietnam AND ("investor sentiment" OR "behavioral finance" OR "behavioural finance" OR herding) AND stock) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#>   date total retrieved  done
#> 1 <NA>    NA         0 FALSE
#> 2 <NA>    NA         0 FALSE
#> 3 <NA>    NA         0 FALSE
#> 4 <NA>    NA         0 FALSE
#> 5 <NA>    NA         0 FALSE
#> 6 <NA>    NA         0 FALSE
```
