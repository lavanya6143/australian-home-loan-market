# Australian Home Loan Market

A Power BI report on who is winning the Australian home loan market, built from official APRA bank data (March 2019 to October 2026).

**Live page: https://lavanya6143.github.io/australian-home-loan-market/**

![Market overview](images/1_market_overview.jpg)

## What it shows (October 2026)

- Banks hold **$2.52 trillion** in home loans, up **5.3%** in a year.
- **Macquarie** grew **22.7%** and took **25%** of all growth, with only **7.7%** of the market.
- The Big 4 share fell from **78.9%** in March 2019 to **73.1%**.
- Westpac looks weak at **2.6%** growth, but it sold its RAMS home loans (about $15.4 billion) in August 2026. With those added back, it grew **5.7%**.

## Pages

1. **Market overview**: how big is the market, and is it growing?
2. **Who is winning**: which banks are winning and losing share?
3. **Bank profile**: pick any bank and compare it with the market
4. **Loans and deposits**: do banks lend more than they hold in deposits?
5. **Who borrows**: are more loans going to investors?
6. **Data checks**: can we trust the numbers?

![Who is winning](images/2_who_is_winning.jpg)

![Bank profile](images/3_bank_profile.jpg)

More pictures are in the `images` folder.

## How it works

APRA Excel file → SQL cleaning and checks → star schema → Power BI model and DAX → report

| Folder | What is in it |
|---|---|
| `raw` | The APRA workbook |
| `sql` | 5 SQL files: staging, dimensions, facts, KPI views, quality checks |
| `data` | Clean tables that Power BI loads, and the SQL KPI results |
| `powerbi` | The report (`Home_Loan_Market.pbix`) and the same report as a Power BI project (`.pbip`) |
| `docs` | Every DAX measure explained |
| `images` | Pictures of all six pages |
| `web` and `index.html` | The live page and its data |

## Open it

To look at the report, open `powerbi\Home_Loan_Market.pbix` in Power BI Desktop. The data is already inside.

To load the data again from the files:

1. Put this folder at `C:\Users\<you>\Downloads\Home_Loan_Market`.
2. Open `powerbi\Home_Loan_Market.pbip` in Power BI Desktop.
3. If the folder is somewhere else: **Transform data > Edit parameters > DataFolder**. End the path with `\`.
4. Click **Refresh**.

To rebuild the data: `pip install duckdb pandas openpyxl`, then `python build.py`.

## Check your numbers

With no year chosen, Power BI should show these. They come from the SQL KPI views.

| KPI | Expected |
|---|---|
| Home loans | $2.52T |
| Yearly growth | 5.3% |
| Yearly growth without sales | 5.9% |
| Big 4 share | 73.1% |
| Market concentration (HHI) | 1,524 |
| Loan to deposit ratio | 118% |
| Investor share | 32.5% |
| Macquarie: share, rank, growth index | 7.7%, 5, 533.3 |

## Limits

- Only banks and other deposit takers that report to APRA are included.
- A merger looks like sudden growth for the bank that continues. The Data checks page lists the big jumps, and the "won the most share" sentence leaves those banks out.
- Investor share drops by about 1.2 points in March 2021. Most of it is Westpac: investor loans fell $20.4 billion while owner occupied loans rose $22.2 billion in one month, which looks like loans changing category, not customers changing.
- The sale value is the amount Westpac announced. APRA shows a net fall of $14.1 billion that month.

## Source

Australian Prudential Regulation Authority (APRA), *Monthly authorised deposit-taking institution statistics*, back-series March 2019 to October 2026, licensed under [CC BY 3.0 AU](https://creativecommons.org/licenses/by/3.0/au/). The data was cleaned and reshaped. APRA does not endorse this work.
