# Jewish practice, identity, and community connection in New York

Which Jewish practices and activities are most strongly associated with how important being Jewish is to someone and how connected they feel to the New York Jewish community? The project uses the 2023 Jewish Community Study of New York, which covers the five New York City boroughs and Nassau, Suffolk, and Westchester counties.

The Statistics II paper, *Measuring Identity and Action*, used combined identity and engagement scores (PDF pp. 10–14). This project keeps personal importance and local belonging as two outcomes, meaning two answers the analysis tries to explain. The Data, Culture, and Society paper, *The Data of Identity*, discusses how survey choices shape which practices are visible (PDF pp. 8–11). That concern matters here because some respondents received a different questionnaire. The papers supply the framework and the questionnaire supplies wording and routing, meaning which questions each respondent received. The current project request governs the analysis and deliverables.

## 2023 data audit

The public adult file has **34,396 rows and 551 variables**. A row can describe the respondent or another adult in the household. `adult_row = 1` selects the person who answered. Among those rows, 5,901 have a positive respondent weight, with one row per household ID. Of those, **5,499** have `rjewish = 1`, meaning the study classified the respondent as personally Jewish. This is the starting sample for both outcomes. See adult codebook rows 2–5, 13, and 56, and the [DataBank study record](https://www.jewishdatabank.org/databank/search-results/study/1274).

Counts in the last column are from the 5,499 positive-weight Jewish respondents. Codebook rows refer to the supplied `Sheet1` CSV, counting the header as row 1 and treating multiline cells as single rows. Hardcopy locators are question numbers from the supplied standard paper form. The public Stata file supplies value labels and additional routing evidence.

| Measure and source | Exact wording | Substantive answers | Who received it and what else appears in the file |
| --- | --- | --- | --- |
| **Community connection** `nyjcommunity` · Q85 · codebook row 76 · hardcopy Q2 | To what extent do you feel like you are a part of a Jewish community in the New York area? | 1 Not at all, 2 Only a little, 3 Some, 4 A lot | All respondents, per the codebook. Among the 5,499 Jewish respondents, 5,449 valid, 4 `.a`, 46 `.b`. |
| **Identity importance** `jimport` · Q86d · row 79 · hardcopy Q3, row “Is important to you?” | How much, if at all, do you feel that being Jewish is important to you? | 1 Not at all, 2 Not much, 3 Some, 4 A great deal | Jewish respondents on web/phone form A. The standard paper form includes the item and 843 paper respondents gave valid answers with the form flag blank. Across modes, 2,893 valid, 2,537 `.`, 4 `.a`, 65 `.b`. |
| **Jewish programs** `jprograms` · Q87 · row 101 · hardcopy Q24 | In the past year, how often, if at all, did you participate in Jewish programs, excluding prayer services? | 1 Never, 2 Every few months, 3 One to three times a month, 4 Once a week or more | Jewish-household respondents under standard routing, including respondents who are personally non-Jewish. Among Jewish respondents, 4,845 valid, 412 `.`, 8 `.a`, 234 `.b`. The 412 ordinary blanks are the same cases with code 7 for prayer and Shabbat. |
| **Prayer attendance** `jprayer` · Q94 · row 106 · hardcopy Q28 | How often do you attend any type of Jewish prayer service, excluding occasions like weddings and funerals? | 1 Never, 2 A few times a year, 3 Every few months, 4 Once or twice a month, 5 At least once a week | Jewish-household respondents under standard routing. Among Jewish respondents, 4,864 valid, 412 code 7, 1 `.a`, 222 `.b`. |
| **Marking Shabbat** `shabbat` · Q99 · row 111 · hardcopy Q22 | Do you mark Shabbat in a way different from other days? | 1 Yes, every week, 2 Yes, sometimes, 3 No | Jewish respondents under standard routing, per the codebook. Among Jewish respondents, 4,908 valid, 412 code 7, 13 code 4, 83 `.`, 2 `.a`, 81 `.b`. Code 4 is “I don't know what Shabbat means,” a separate option on the paper form. |

In Stata, `.` is an ordinary missing value. It includes cases routed past a question and can also appear on records with unavailable answers. `.a` is labeled “Don't Know” and `.b` “Refused.” The methods report explains that some omissions on the Haredi-specific paper form were recorded as refusals, so `.b` cannot always establish that someone actively declined to answer. `.c` (NA), `998` and `999` (numeric labels for don't know/refused) appear in some label dictionaries and were absent for these items in the analysis base. The script keeps the listed substantive codes.

For prayer and Shabbat, code `7` is labeled “Not asked of Haredi respondents.” The Haredi-specific form is a questionnaire route, and some Haredi respondents did answer these items. Preserve route information and use recorded answers for respondent comparisons. The released numbers for weekly prayer and Shabbat are consistent with folding code 7 into the highest response category, but the published tables do not establish how each skipped record was treated. Seek UJA/SSRS's tabulation rules before presenting those published percentages as direct reports from individuals or using such a recode in a model. [SSRS 2023 methods report, Development of Questionnaire and Screener, Haredi Questionnaire](https://communitystudy.ujafedny.org/sites/default/files/resources/2023%20JCSNY%20-%20Methods%20Report%202.6.24.docx). [UJA published ritual and participation tables](https://communitystudy.ujafedny.org/topic-areas/jewish-engagement-community-connections).

For identity importance, codebook row 5 defines `hsampleab = 1` as form A and `2` as form B. Web/phone form A has 2,056 assigned Jewish respondents and 2,050 valid answers. Form B has zero substantive answers. All 1,259 positively weighted Jewish paper respondents have the form flag blank, so testing only `hsampleab == 1` would discard valid paper answers. The paper records have 843 substantive answers, 355 ordinary blanks and 61 `.b` values. Use a separate identity analysis sample and check whether SSRS recommends a split-form adjustment or a separate weight for combining form A and paper. Avoid assuming all paper blanks share one cause.

### Weight and uncertainty

Use **`resp_jhhwt`**. A survey weight tells us how much a respondent counts toward a population estimate. SSRS calibrated the respondent weight separately to Jewish and non-Jewish adult benchmarks and trimmed extremes. This weight applies to what the responding adult says about themself. `adult_jhhwt` covers adults on the household roster and `jhh_jhhwt` applies to households. See the supplied *Explanation of Data Weights*, `RESP_JHHWT` section, codebook row 13, and the [SSRS 2023 methods report, Weighting](https://communitystudy.ujafedny.org/sites/default/files/resources/2023%20JCSNY%20-%20Methods%20Report%202.6.24.docx).

SSRS sampled residential addresses using five design groups and 40 geographic subgroups. Sampling strata are groups sampled separately. The methods report describes these groups and publishes a full-sample margin of sampling error of ±1.5 percentage points for the final adult-level Jewish-household weight. The 551-variable public file has geography and a household identifier. I found no documented record-level sampling-stratum or primary sampling-unit field for variance estimation and no replicate weights, which are alternate weight sets used to estimate sampling variability. County alone does not reconstruct the documented design. Use the published ±1.5 points only for its stated full-sample context. Request a 2023 design-variable file with documented strata and sampling-unit IDs, or replicate weights with the variance method and settings, before describing intervals as reflecting the full design. Weighted percentages are available now. If only the public weight is available for later modeling, label any intervals from a weight-only design as approximate and state the assumption of independent sampled respondents. [2023 methods report, Sample Stratification, Geographic Substrata, and Table 10](https://communitystudy.ujafedny.org/sites/default/files/resources/2023%20JCSNY%20-%20Methods%20Report%202.6.24.docx).

## First verified result

Start with **program participation and community connection**. Programs have four clear response categories and avoid the explicit code 7 that complicates prayer and Shabbat. Program responses still have a form-related coverage gap, so the chart represents the 4,810 Jewish respondents who supplied both answers under the available routing. There were 4,845 valid program answers and 5,449 valid community connection answers before intersecting them.

| Past-year program participation | Respondents | Weighted share answering “A lot” |
| --- | ---: | ---: |
| Never | 2,067 | 8.2% |
| Every few months | 1,617 | 30.6% |
| One to three times a month | 586 | 68.3% |
| Once a week or more | 540 | 87.2% |

For each group, divide the sum of respondent weights for “A lot” by the sum of respondent weights for everyone in that group with both answers, then multiply by 100. In the “Never” group this is `100 × 37,788.7691 ÷ 462,806.9190 = 8.17%`. The weighted gap between weekly and never is about 79.0 percentage points. It is a descriptive association before accounting for differences between the groups. A percentage point is a subtraction between two percentages.

As a separate verification, across all 5,449 respondents with a connection answer, the weighted shares are 14.47% “Not at all,” 23.82% “Only a little,” 25.61% “Some,” and 36.10% “A lot.” The last two groups sum to 61.71%, which rounds to the published 62%. [UJA, Connection to Community Among Jewish Adults](https://communitystudy.ujafedny.org/topic-areas/jewish-engagement-community-connections).

![The weighted share answering A lot increases from 8.2% for never to 30.6% every few months, 68.3% one to three times a month, and 87.2% weekly or more.](results/community_connection_by_programs.png)

## Reproduce the audit and chart in R

Obtain the Adult Data File from the [Berman Jewish DataBank](https://www.jewishdatabank.org/databank/search-results/study/1274). Keep it in Downloads or in the ignored `data/` directory. In R or the RStudio Console, run this once to install the reader for Stata `.dta` files.

```r
install.packages("haven")
```

In PowerShell, open this project directory and run the scripts. Replace the path with the location of your file. If PowerShell does not recognize `Rscript`, use the full path to `Rscript.exe` with PowerShell's `&` operator, which runs the quoted executable path.

```powershell
$adultFile = "$env:USERPROFILE/Downloads/2023_Study_Adults_and_Households_Public (1).dta"
Rscript --vanilla R/00_audit.R $adultFile
Rscript --vanilla R/01_community_connection.R $adultFile
```

The first script reads the file's labels and prints group counts and question-routing checks. The second selects eligible adults, builds the two denominators, and computes weighted percentages. In R, `group$nyjcommunity == 4` is `TRUE` for someone answering “A lot” and `FALSE` for the other three responses. `weighted.mean()` treats these as 1 and 0 and gives each person the influence in `resp_jhhwt`. The script writes two summary CSVs and a PNG to `results/`. R 4.5.1 and an independent Python calculation using pandas produced the same counts and percentages.

## Adjusted R analysis

`R/03_adjusted_associations.R` fits separate survey-weighted ordinal logistic models in `MASS::polr`. An ordinal model uses all four answers in their natural order. The three practices, age group, and county are categories. The analysis uses 4,497 complete community-connection records and 2,526 complete identity-importance records. For each outcome, the comparison with denomination uses the same people as the main model. Codebook rows 14 and 61 document county and denomination. `adult_age4` uses the four age groups recorded in the adult file’s value labels. [R ordered model documentation](https://stat.ethz.ch/R-manual/R-devel/library/MASS/help/polr.html).

For each practice, the script predicts the share choosing the highest answer twice over the same people. It changes only the practice being compared, from never to weekly or more for programs and prayer, or from no to weekly for Shabbat. The difference is reported in percentage points. The script also calculates an unadjusted gap on the same records, refits with denomination, and checks a binary model that uses the highest answer versus every other answer. That last check tests sensitivity to using a model that shares one set of coefficients across the three answer cutoffs. The sparse combinations of practices and the form-specific coverage limit which comparisons the estimates can represent.

Approximate 95% intervals use a linearization calculation. It combines each respondent’s influence on the fitted model and on the weighted average of predictions. This method treats respondents as independent and uses the final weights as given. The public inputs did not include the design fields needed to reproduce full survey-design precision. The leading point estimate is prayer attendance for both outcomes. Its identity-importance gap could be similar to the Shabbat gap within the estimated uncertainty. The starting chart and model results are in `results/`.

## Direction and follow-up data

The 2023 survey is cross-sectional, meaning each respondent's behavior and feelings were measured in one survey round. Stronger connection could encourage program attendance, participation could strengthen connection, or factors such as upbringing and access to programs could influence both. Adjusting for recorded characteristics does not establish which came first or remove unmeasured influences. The same logic applies to identity importance.

SSRS recontacted original participants in 2024 and 2025. The 2025 methods report says participants confirmed they were the same people who answered in 2023 and describes follow-up weighting for opt-in and nonresponse. UJA published individual-level change summaries for local connection across waves, repeated identity-importance results across all three waves, and side-by-side measures of program participation and prayer attendance for 2023 and 2025. The 2025 Shabbat result uses a frequency battery, whose comparability to 2023 Q99 requires the full instrument. I found no public download for linked person-level records on UJA's follow-up page or the 2023 DataBank listing. [UJA Recontact Methods](https://communitystudy.ujafedny.org/methodology). [2025 Recontact Study, Sections 1–2 and Appendix Tables 3–4](https://communitystudy.ujafedny.org/topic-areas/2025-follow-study). [DataBank files](https://www.jewishdatabank.org/databank/search-results/study/1274).

For the optional extension, request the de-identified 2023–2025 linked respondent file or an approved crosswalk, the wave questionnaires and codebooks with eligibility and response options, and the longitudinal weights and variance instructions for the matched sample. With those, a two-direction check could test whether 2023 program participation predicts 2025 connection after accounting for 2023 connection, and whether 2023 connection predicts 2025 participation after accounting for 2023 participation. Repeat separately for identity importance if comparable responses and sufficient cases are available. That establishes which measurements precede others, while causal interpretation remains limited by selection and unmeasured changes.

## Interactive GitHub Pages draft

Open [docs/index.html](docs/index.html) directly in a browser. The navigation links to the home page, the two featured-quote chapters, the explorer, the adjusted analysis, and methods and sources. Each quote jumps to the same wording in the readable full text of [The Data of Identity](docs/survey-paper.html) or [Measuring Identity and Action](docs/identity-paper.html). Highlights identify the passages with optional, separately labeled Codex notes. The full text includes the original bibliographies and statistics output figures.

`docs/explore.html` offers three controls for practice, outcome, and answer. `docs/explorer.js` updates the chart from `docs/survey-summaries.js`, which contains group counts and weighted percentages. The adjusted page uses `docs/analysis.js` and `docs/adjusted-associations.js` to display the model estimates and sensitivity checks. Both data files are generated by R and load when a browser opens the local HTML.

Install the additional export and variance packages in the R console with `install.packages(c("jsonlite", "sandwich"))`. The model also uses the recommended R package `MASS`. From the project folder, regenerate both summaries from your privately stored adult file, then refresh the browser.

```powershell
Rscript --vanilla R/02_build_explorer_data.R $adultFile
Rscript --vanilla R/03_adjusted_associations.R $adultFile
```

To add a descriptive measure, audit its response codes, questionnaire routing, and applicable weight first. In `R/02_build_explorer_data.R`, add its column to `read_dta()`, add its title, valid codes and coverage note to `measures`, and include it in `outcomes` or `behaviors`. Put practice codes from least frequent to most frequent. The adjusted models in `03_adjusted_associations.R` fit the three audited practices together and would need an explicit formula and eligibility update for a new measure.

The `docs/` folder contains the website and aggregate data. The project ignores local data directories and common raw file types. GitHub Pages can serve `docs/` from a chosen branch after commit and publishing approval. [GitHub Pages publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site).
