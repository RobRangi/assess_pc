# Rename refactor: Housing IRR Income Report

JIRA: DMAID-16587

Terms follow [CONTEXT.md](CONTEXT.md).

## Goal

Give every unclear name in `hsg_tenancy_income_changes_n_weeks` a name that says what it holds, without changing any results.

## In scope

Rename these where the current name is unclear:

- dataset columns and arrays
- macro variables the program creates
- work datasets
- macros, functions and macro parameters
- formats

Cryptic source columns that later steps use are renamed after they are read. If merged tables share a column, both sides are renamed together, because one value overwrites the other.

## Must not change

- Column names, titles and order in all four outputs. See [ADR 0001](docs/adr/0001-freeze-output-column-names.md).
- Names of the output datasets, which set the history table and S2P staging table names.
- Control table parameter names, scheduler values, and source table and column names where they are read.
- Shared site macros and formats.
- Logic, step order, arithmetic and rounding.
- The wording of errors and warnings, except for renamed items. Names printed in log notes may change.

Suspected defects are logged, not fixed.

## Naming rules

| Topic | Rule |
|---|---|
| Three estimates | End with `_nt_nb`, `_ot_nb` or `_ot_ob` |
| Thresholds | `old_threshold` and `new_threshold` |
| FTC and Jobseeker rates | `_before_aga` for the earlier rate, no suffix for the current rate |
| Board and rent | Show the source: `swiftt_`, `cms_` or `assessed_` |
| Abbreviations | Keep business and system acronyms, and spell out the rest |
| Length | Up to 32 characters, or 31 for formats |

## Delivery

1. A name table lists each old name, new name and meaning. The program owner approves it before any code changes.
2. A script applies the whole table at once to a new file, `hsg_tenancy_income_changes_n_weeks_v11.sas`. v10 stays unchanged.
3. Comments match the new names, and the change log has a v11 entry for DMAID-16587.

## Acceptance

- Reversing the renames in v11 gives v10's code, apart from a reviewed list of additions such as the output mapping.
- v10 and v11 run in DEV on the same inputs, with separate copies of `HSGDAY` and test mailboxes, and all four outputs match:
  1. S2P CSV file
  2. `HSGDAY.HSG_TENANCY_INCOME_CHANGE`
  3. Suppressed-records CSV file
  4. `HSGDAY.INCOME_D15_OTH_INC_CIRP`
