# French Motor Insurance: SQL Analysis

SQL analysis of French motor insurance data (678,013 policies, from the freMTPL2 dataset). Looks at which factors, such as driver age, area and claims history, are linked to more frequent or more costly claims.

**Tools:** Python, DuckDB (SQL), pandas, Jupyter in VS Code.

## Data

- freMTPL2freq.csv and freMTPL2sev.csv from Kaggle free dataset download.

## Approach

1. Checked the raw data for missing values, duplicates and mismatches between the two files.
2. Utilised AI assistance to build a DuckDB database with a cleaned view (claim counts capped at 4, exposure capped at 1, age bands added).
3. Ran SQL queries with the guidance of AI (aggregation, joins, CTEs, window functions) to compare claim frequency and cost across groups.
4. Manually interpreted the results, writing findings for each query and ranking the factors by the size of the gaps between groups.
5. Utilised AI to help structure and present the code cleanly as well as to setup and introduce how Visual Studio Code operates.

## Why each query

- Q1: Shows the overall portfolio and gives the baseline claim frequency that is used for comparision
- Q2: Shows how many policies never claim. 
- Q3-Q6: Test one rating factor at a time (driver age, vehicle age, area, fuel type). Helps show which factors separate low-risk from high-risk groups.
- Q7: Looks at claim size by vehicle brand. 
- Q8: Combines frequency and claim size into pure premium (claim cost per exposure year) by brand. This helps show the baseline for pricing for specific groups.
- Q9 & 10: Rank regions, then compare each one to the portfolio average (relativity). 
- Q11: Shows which ages the claims come from. 
- Q12: Finds the costliest segments (age band and fuel type). Segments under 1,000 exposure years are excluded because small groups after the data inconsistently.
- Q13: Checks whether bonus-malus (the claims history score) lines up with claim frequency.
- Q14: Data quality check on whether the frequency table and claims table agree. 
- Q15: Groups areas into rural, mixed and urban so the pattern is easier to read.

## Formulas

- **Claim frequency** = total claims / total exposure (claims per policy-year)
- **Severity** = total claim cost / number of claims (average cost per claim)
- **Pure premium** = total claim cost / total exposure (claim cost per policy-year). 
- **Relativity** = group frequency / overall portfolio frequency. A value of 1.20 means 20% above average.

## Which factors seem to matter most

Based on the one-way tables only, ranked by the gap between the highest and lowest group:

**Bonus-malus:** Biggest gap by far. Frequency runs from 0.0823 to 0.3758 (about 4.6x) and rises at every band. It is built from past claims so a strong link is expected.
**Driver age:** About 1.9x, but mostly one spike. 
**Region:** About 1.9x (0.0753 to 0.1399). 
**Vehicle age:** About 1.7x. Frequency generally falls as vehicles get older.
**Area:** About 1.7x. Rises steadily from rural (0.0816) to urban (0.1392).
**Fuel type:** About 1.1x. Barely separates risk.

Other options:

**Brand** matters more for cost than frequency. Average claim size ranges from 1,564 to 3,357 and pure premium from 98 to 324.
**Interactions:** Fuel type looks weak alone (Q6), but for 18-25 year-olds regular fuel has a pure premium of 1,019 against 393 for diesel (Q12). One-way tables can hide this.

## Considerations

- One-way tables ignore overlap between factors, so a factor can look stronger or weaker than it really is.
- The ranking is based on the size of the gaps, not a statistical test.
- Patterns show association, not cause.
- Project B (GLM) will test which factors still matter once the others are held constant.