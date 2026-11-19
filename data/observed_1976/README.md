# Damage and losses observed in 1976

`riva_damage_losses.csv` is Table 4 of the article: damage and losses observed in the municipality of Riva del Garda after the 1976 Santa Lucia earthquake, from post-event reconnaissance reports.

| Column | Meaning |
|---|---|
| `information` | type of information, as in the table |
| `unit` | `EUR` (economic losses, revalued to 2025 euros) or `n` (number of people or buildings) |
| `recorded_value` | recorded value |
| `ratio_percent` | ratio (%) with respect to the total building stock, population or exposed value, as defined in Tables 1 and 3 of the article; empty where the table has none |
| `source` | source of the data |

DS5 (collapse) is not in the table because no collapse was reported. The total building stock of Riva del Garda in 1976 is 2081 buildings (Table 1).

`analysis/matlab/m12_goodness_of_fit.m` uses the same values, written as constants (`N_obs`, `obs_DS1_DS4`, `obs_DS5`, `obs_loss_ratio`). It does not read this file: if a value changes, change it in both.
