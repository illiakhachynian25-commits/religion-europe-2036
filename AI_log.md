# AI-Use Log

* **Tool:** Google Gemini
* **Tier:** Free 
* **Date:** December 2, 2026

## 1. Exact Prompts (Verbatim)
1. `HOMEWORK: “Religion in Europe, 2036” (individual)

Question: what will religion in Europe look like in 2036 — who will believe, who will belong, and who will practise?

Data: the joint EVS/WVS file (free after registering with GESIS or WVSA). Choose one European country other than Poland with at least three survey waves.

What you build:
1. A small system (code or notebook) that calculates believing, belonging and practice by birth cohort and by wave.
2. A forecast of each of the three dimensions to 2036, with a range (not a single number).
3. A self-test: use your system to “predict” a past wave you already have (a back-cast) and show how close it gets.
4. A one-page scenario for a general reader: what religion in your country will look like in 2036, and why.
5. YOUR OWN FORECAST — AT THE END. After you have finished the analysis, write in your own words your forecast for 2036 for the three dimensions (believing, belonging, practice): 5–7 lines, with your reasons. Save it as MY_FORECAST.md and commit it to your repository as your last step.

AI-use log (required), with four elements:
- tool, tier and date;
- your exact prompts, verbatim;
- what you did with the AI’s output, and why;
- at least one claim checked against a named source.
The free version of Gemini is sufficient.

Timing:
- Start: Thursday, 26 November, 9:00 (the practical that day is independent work on this assignment).
- Deadline: Thursday, 3 December, 12:00 (noon), Kyiv time.
- Late work: up to 3 days late with a 50% penalty, as in the syllabus.

HOW TO SUBMIT — IMPORTANT, please follow exactly:
1. Create your OWN GitHub repository (personal, not your group’s). Make it public so that I can open it without an invitation.
2. Put everything in it: the code/notebook, the results (tables and charts), the one-page scenario, MY_FORECAST.md, and the AI-use log (for example, as AI_log.md).
3. Send me a separate email (a new message, not a reply to this one) to tbrik@kse.org.ua with:
- Subject: Sociology HW Religion 2036 – First name Last name
- Body: the link to your repository.
Submissions are collected automatically from these emails. A repository I have not received by email, or an email without a link, will not be counted.`
2. `Choose the country you like`
3. `which one I should download?` *(with screenshot of GESIS "Other documents" popup)*
4. `where?` *(with screenshot of GESIS ZA7504 page)*
5. `Where the button to createe the account?` *(with screenshot of GESIS SSO login)*
6. `here is nothing lower too` *(with screenshots of GESIS login page)*
7. `Ok, so where I should change it?` *(with screenshot of RStudio)*
8. *[Screenshot of R console error `could not find function "Trends_VS_1981_2022_Rds_v4_1"`]*
9. `now it is good?` *(with screenshot of R console warnings)*
10. *[Screenshot of `by_wave`, `backcast_eval`, and `forecast_2036` showing NAs]*
11. `cant find it`
12. *[Screenshot of R console running cleanly]*
13. *[Screenshot of final `by_wave`, `backcast_eval`, and `forecast_2036` tables]*

## 2. What I Did With the AI's Output, and Why
* **Data sourcing:** Switched from GESIS (EVS ZA7503) to the WVSA portal (`WVS_Trend_1981_2022_v4_1.rds`) after GESIS's login page lacked a registration link.
* **Code debugging & variable adjustment:** Ran the AI-generated R script in RStudio. When the initial output returned `NA`s for `F024` (1995–2011) and `F050` (2007) in Spain's WVS waves, I updated the script to use `F063` (Importance of God, 6–10) for Believing and `F025` (Religious denomination) for Belonging, and fixed the chart captions to cite the WVS Trend File 1981–2022 (v4.1).
* **Scenario writing:** Used the AI to structure the one-page general-reader scenario (`scenario_2036.md`) around my actual R output tables, then reviewed the numbers against my exported CSVs.
* **Personal forecast:** Wrote `MY_FORECAST.md` independently in my own words as my final commit.

## 3. Claim Checked Against a Named Source
* **Claim checked:** That Spain's secularization continued rapidly after 2011, with denominational belonging falling toward the lower end of the model's 2036 range (~58%) and active practice remaining low.
* **Named source:** Centro de Investigaciones Sociológicas (CIS) Spain Barometer (September 2026, N = 4,020) and CIS 2024–2025 religious identification data.
* **Verification result:** Confirmed. According to the CIS September 2026 survey, **54.4%** of Spaniards identify as Catholic (38.5% non-practicing, 15.9% practicing) and **3.2%** with other faiths—putting total religious belonging at **57.6%**, while **40.6%** identify as atheist, agnostic, or indifferent. This confirms both the direction of my WVS model and my back-cast finding that Spain's actual decline in belonging has moved even faster than a 1990–2011 linear cohort model predicts.