# Quantitative Sociology Replication Portfolio (R): Educational Inequality & Gender Parity in Pakistan

**Author:** Muhammad Ahmed (M.Phil. Sociology, University of the Punjab; B.A. Statistics & Sociology, G.D. Sondhi Gold Medalist, GCU Lahore)  
**ORCID:** [0009-0007-6807-745X](https://orcid.org/0009-0007-6807-745X) | **SSRN:** [Author ID 13193148](https://papers.ssrn.com/sol3/cf_dev/AbsByAuth.cfm?per_id=13193148) | **LinkedIn:** [linkedin.com/in/tajalee](https://www.linkedin.com/in/tajalee)

## Overview
This repository provides a fully reproducible **R** quantitative workflow (runnable 100% in the browser via **Google Colab R Runtime** with zero local installation) analyzing educational inequality, gender parity, and compounding shock vulnerability in Pakistan and South Asia.

It demonstrates end-to-end empirical research engineering:
1. **Programmatic API Data Ingestion (`jsonlite` + `tidyverse`):** Fetches live 2000–2024 panel data from the official **World Bank World Development Indicators (WDI) API** for Pakistan, Bangladesh, India, and Sri Lanka (`SE.ADT.LITR.FE.ZS`, `SE.ADT.LITR.MA.ZS`, `SE.ENR.PRSC.FM.ZS`, `SE.XPD.TOTL.GD.ZS`, `SE.PRM.CMPT.FE.ZS`, `SE.PRM.CMPT.MA.ZS`).
2. **Verified Sub-National Pakistan Stratification Data:** Incorporates published provincial literacy and gender-gap statistics from **PBS HIES / Pakistan Economic Survey 2024–25** and Class 5 foundational learning proficiency from **ASER Pakistan 2021**.
3. **Publication-Ready Visualizations (`ggplot2`):** Exports 300-DPI academic figures tracking South Asia's Gender Parity Index (GPI) and Pakistan's sub-national learning stratification.
4. **Two-Way Fixed Effects (TWFE) Panel Estimation (`fixest` + `modelsummary`):** Estimates country- and year-fixed-effects models with country-clustered standard errors.
5. **Difference-in-Differences (DiD) & Triple-Difference (DDD) Template (`fixest::i()`):** Provides a clean, pre-registered econometric estimation module ready to ingest district-level ASER Pakistan (2019–2023) or PBS PSLM microdata paired with 2022 flood-exposure records (UNICEF / PDNA).

## Files in This Repository
- `Pakistan_Education_Inequality_Replication_Colab_R.ipynb` — Native **R** Jupyter/Colab notebook (open directly in Google Colab and click *Runtime -> Run all*).
- `pakistan_education_inequality_replication.R` — Standalone `.R` script for batch execution or GitHub/OSF archiving.
- `README.md` — Documentation, data sources, and replication instructions.

## How to Run in Google Colab (Zero Local Setup)
1. Upload `Pakistan_Education_Inequality_Replication_Colab_R.ipynb` to Google Drive or GitHub.
2. Open it in **Google Colab** (`colab.research.google.com`). It is pre-configured with the **R kernel** (`ir`).
3. Click **Runtime -> Run all**. All required R packages (`tidyverse`, `jsonlite`, `fixest`, `modelsummary`, `scales`) install automatically and generate CSV datasets, 300-DPI PNG figures, a Markdown regression table, and `session_info_R.txt` inside `./outputs/`.

## Verified Primary Data Sources
- **World Bank Open Data (WDI API v2):** `https://api.worldbank.org/v2/` (Indicators: `SE.ADT.LITR.FE.ZS`, `SE.ADT.LITR.MA.ZS`, `SE.ENR.PRSC.FM.ZS`, `SE.XPD.TOTL.GD.ZS`, `SE.PRM.CMPT.FE.ZS`, `SE.PRM.CMPT.MA.ZS`).
- **ASER Pakistan 2021 National Rural Survey Report:** Idara-e-Taleem-o-Aagahi (ITA), `https://aserpakistan.org/document/aser/2021/reports/national/ASER_report_National_2021.pdf`.
- **Pakistan Bureau of Statistics (PBS) HIES 2024–25 & Pakistan Economic Survey 2024–25:** National literacy 63% (Male 73%, Female 54%); Punjab 68%, Sindh 58%, KP 58%, Balochistan 49%.
- **UNICEF Pakistan End-of-Year 2023 Humanitarian Situation Report & Pakistan Floods 2022 PDNA:** 30,389 schools damaged/destroyed; >3.5M children's education disrupted (`https://thedocs.worldbank.org/en/doc/4a0114eb7d1cecbbbf2f65c5ce0789db-0310012022/original/Pakistan-Floods-2022-PDNA-Main-Report.pdf`).

## Data Integrity Note
Zero synthetic or fabricated observations are included. All empirical results rely exclusively on live World Bank API records and verbatim published official statistics.
