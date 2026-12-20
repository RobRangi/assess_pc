# Name table for DMAID-16587

**Status: approved and applied in v11.** `make-v11.mjs` builds v11 from v10 and this table, and `check-v11.mjs` reverses the renames and compares the code with v10.

This table lists every name in v10 that the refactor changes. Edit a new name in `names.txt`, then rebuild this file with `node .scratch/rename-variables/build-table.mjs`. The script rejects names that are too long, already used or not in the program.

## How to read it

- **Section** is where the name first appears, or where this use of it appears if one word has several uses.
- **Output: Yes** means the column also appears in an output. Only the internal name changes. The output keeps its v10 name.
- Meanings come from reading the code. Please correct any that are wrong.

## Please check these

| Old name | Proposed name | Why |
|---|---|---|
| `abrate` | `threshold_amount` | The program uses it only as the income threshold. I don't know its official meaning. |
| `recompdt` | `recompliance_date` | Guessed from the abbreviation |
| `swn2` | `second_swn` | Probably the partner's SWN, but the code doesn't say so |
| `srtet` | `payable_rate_code` | Matched to the benefit rate code, but the official meaning isn't in the code |
| `effdt`, `inpdt` | `effective_from_date`, `input_date` | Guessed from the abbreviations |

## Left unchanged on purpose

- `filedate`, `repdate` and `maints`. The shared site macros filter on them, including on work datasets.
- `otherincome_standard` and `otherincome_summed` where they are built. They are columns in the CIRP output table. The household step uses the clearer name `cms_other_income`, and the other CMS amounts follow the same pattern.
- The datasets `hsg_tenancy_income_change`, `hsg_ten_income_chg_s2p` and `hsg_irr_suppressed`. Their names set the history and S2P staging table names.
- Names that are already clear, such as `caseid`, `swn`, `asset_threshold` and `mftc_eligible`.

## Names built by the CMS evidence macro

The macro builds dataset names from a short name for each evidence type. The short names change from `D6_ASSET`, `D15_OTHER_INCOME`, `D37_WAGES_SALARY`, `D38_FTC` and `D39_MFTC` to `cms_asset`, `cms_other_income`, `cms_wages_salary`, `cms_ftc` and `cms_mftc`.

| Old pattern | New pattern | What it holds |
|---|---|---|
| `income_<name>_all` | `<name>_evidence` | Evidence in force |
| `income_<name>` | `<name>_current` | Latest evidence that is still current |
| `income_<name>_summed` | `<name>_weekly` | Weekly amounts for each participant |
| `income_<name>_last` | `<name>_latest` | Latest record for each participant |
| `exclusion_<name>` | `<name>_new_evidence` | Evidence that is new this period |
| `exc_check_<name>` | `<name>_amount_check` | Amounts compared with the previous record |
| `exclusions_<name>` | `<name>_changes` | Evidence whose amount changed |
