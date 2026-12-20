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

## Section 1

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Macro variable | `aga_default` | `default_aga_effective_date` | Latest 1 April, used when the control table gives no AGA date |  |
| Macro variable | `strict_default` | `default_strict_options` | Y outside PROD, N in PROD |  |
| Macro parameter | `vars` | `parameter_names` | Space-separated parameter names to check |  |
| Macro | `check_numeric_macro` | `check_numeric_parameters` | Counts parameters that are missing, blank or not numeric |  |
| Macro variable | `var_name` | `parameter_name` | The parameter being checked |  |
| Macro | `assert_numeric_macro` | `assert_numeric_parameters` | Stops the run if a parameter is not numeric |  |
| Column | `check` | `validation_check` | Always N, kept for the S2P layout | Yes |
| Macro | `check_yn` | `check_yes_no_parameter` | Checks that a switch holds Y or N |  |
| Dataset | `srte` | `benefit_payment_rates` | SWIFTT benefit rate records in force |  |
| Column | `chgtp` | `rate_change_type_code` | Why the benefit rate changed, used to recognise the AGA |  |
| Macro variable | `ob_active` | `old_boarder_rule_active` | 1 until the old boarder rule ends on 02MAR2027 |  |
| Macro variable | `end_period` | `report_period_end` | Last day of the reporting period |  |
| Macro variable | `start_period` | `report_period_start` | First day of the reporting period |  |
| Macro variable | `ot_active` | `old_threshold_active` | Always 1, because the old threshold comparison is permanent |  |
| Macro variable | `view_date` | `mart_extract_date` | Date the tenancy mart data was extracted |  |
| Macro variable | `next_n_days` | `milestone_window_end` | Last expected end date that excludes a case with a milestone |  |
| Macro | `get_var_attrs` | `get_column_attributes` | Looks up a column's position and format |  |
| Macro parameter | `vnum_out` | `position_out` | Macro variable that receives the column position |  |
| Macro parameter | `fmt_out` | `format_out` | Macro variable that receives the column format |  |
| Macro | `date_expr` | `sas_date_expression` | Returns code that gives a SAS date from a date or datetime |  |
| Macro variable | `vnum` | `column_position` | Position of the column, 0 if it is absent |  |
| Macro variable | `fmt` | `column_format` | Format of the column |  |
| Macro variable | `fmt_name` | `format_name` | Format name without its width |  |
| Macro variable | `fmt_category` | `format_category` | SAS category of the format, such as DATETIME |  |
| Macro | `var_exists` | `column_exists` | Returns 1 if a column exists |  |
| Macro variable | `nobs` | `row_count` | Number of rows in the dataset |  |
| Column | `source` | `event_source` | System the income change came from |  |
| Column | `gross` | `untaxed_amount` | Gross pay still to be taxed, inside the tax function |  |
| Column | `net` | `net_amount` | Net pay built up band by band, inside the tax function |  |
| Macro parameter | `fmt_data` | `format_data` | Dataset the format was built from |  |
| Macro variable | `n_codes` | `household_types_found` | Number of household types that have a rate |  |
| Column | `srtet` | `payable_rate_code` | Benefit rate code on the person's benefit |  |
| Macro | `assert_old_below_new` | `assert_old_threshold_below_new` | Stops the run unless old thresholds are below new ones |  |
| Macro variable | `sole_tenant` | `sole_tenant_new_threshold` | New threshold for sole tenants |  |
| Macro variable | `sole_tenant_old` | `sole_tenant_old_threshold` | Old threshold for sole tenants |  |
| Macro variable | `other_tenant` | `other_tenant_new_threshold` | New threshold for other tenants |  |
| Macro variable | `other_tenant_old` | `other_tenant_old_threshold` | Old threshold for other tenants |  |

## Section 2(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `tax_rates_now` | `current_tax_bands` | Code G tax bands in force |  |
| Function | `tax_m_week` | `net_weekly_pay` | Net weekly pay for a gross weekly amount |  |
| Macro variable | `tax_rate_s` | `secondary_tax_rate` | Tax code S rate, as a decimal |  |
| Macro variable | `min_wage_20_net` | `minimum_wage_net_pay_20_hours` | Net weekly pay for 20 hours at the minimum wage |  |
| Macro variable | `min_wage_30_net` | `minimum_wage_net_pay_30_hours` | Net weekly pay for 30 hours at the minimum wage |  |

## Section 2(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `fsrtt` | `ftc_rate_history` | FTC rates effective by the period end |  |
| Column | `pre_aga_found` | `rate_before_aga_found` | 1 when a rate dated before the active AGA date exists |  |
| Column | `pre_aga_first_0_15` | `first_child_rate_before_aga` | First child FTC rate before the active AGA date |  |
| Column | `pre_aga_second_0_12` | `other_child_rate_before_aga` | FTC rate for other children before the active AGA date |  |
| Macro variable | `ftc_first_0_15` | `ftc_first_child_rate` | Weekly FTC rate for the first child |  |
| Macro variable | `ftc_second_0_12` | `ftc_other_child_rate` | Weekly FTC rate for each other child |  |
| Macro variable | `ftc_first_0_15_pre` | `ftc_first_child_rate_before_aga` | First child FTC rate before the active AGA date |  |
| Macro variable | `ftc_second_0_12_pre` | `ftc_other_child_rate_before_aga` | FTC rate for other children before the active AGA date |  |

## Section 2(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `srtet_exmp` | `benefit_rate_history` | Benefit rates effective by the period end |  |
| Column | `srtecde` | `benefit_rate_code` | Code that identifies a benefit rate |  |
| Column | `reffecdt` | `rate_effective_date` | Date the benefit rate took effect |  |
| Column | `ratepw` | `weekly_rate` | Benefit rate per week |  |
| Column | `ratedec2` | `rate_description` | Description of the benefit rate, such as MARRIED |  |
| Column | `abrate` | `threshold_amount` | Income threshold held on rate codes 046 and 051 |  |
| Dataset | `srtet_full_rate` | `latest_benefit_rates` | Latest rate for each benefit rate code |  |
| Dataset | `current_js_rate_fmt` | `js_rate_format_data` | Data for the current Jobseeker rate format |  |
| Dataset | `pre_aga_js_fmt` | `js_rate_before_aga_format_data` | Data for the earlier Jobseeker rate format |  |
| Column | `pre_aga_ratepw` | `weekly_rate_before_aga` | Weekly rate before the active AGA date |  |
| Column | `pre_aga_abrate` | `threshold_amount_before_aga` | Threshold amount before the active AGA date |  |
| Format | `household_type_to_js_rate` | `household_type_js_rate` | Current Jobseeker rate for a household type |  |
| Format | `hh_type_to_js_rate_pre` | `hh_type_js_rate_before_aga` | Jobseeker rate for a household type before the active AGA date |  |
| Macro parameter | `js` | `js_irr` | IRR based on the Jobseeker rate |  |

## Section 3(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `tenancy_case` | `tenancy_cases` | Tenancy cases due for review |  |
| Format | `tenancy_case` | `tenancy_case_id` | Finds a tenancy case due for review |  |
| Dataset | `waitlist_case` | `waitlist_cases` | Waitlist cases due for review |  |
| Format | `waitlist_case` | `waitlist_case_id` | Finds a waitlist case due for review |  |
| Dataset | `tenancy_caseparticipant` | `tenancy_participants` | People on the tenancy cases |  |
| Column | `pnswn` | `partner_swn` | SWN of the person's partner |  |
| Column | `serv` | `service_code` | Benefit service code |  |
| Column | `srvst` | `benefit_status_code` | Status of the benefit |  |
| Dataset | `waitlist_caseparticipant` | `waitlist_participants` | People on the waitlist cases |  |
| Dataset | `all_caseparts_with_aprole` | `participants_all_roles` | Everyone on a reviewed case, including children and additional occupants |  |
| Dataset | `all_caseparticipant` | `assessed_participants` | People whose income is assessed |  |
| Format | `all_case` | `reviewed_case_id` | Finds a case under review |  |
| Format | `all_caseparticipant` | `assessed_participant_id` | Finds a person whose income is assessed |  |
| Format | `all_swn` | `assessed_swn` | Finds the SWN of a person whose income is assessed |  |
| Dataset | `additional_householdunit` | `additional_occupant_units` | Household units made up of additional occupants |  |
| Dataset | `caseparticipant_child` | `case_children` | Children on the reviewed cases |  |

## Section 3(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `type_custody` | `child_custody` | Children in shared or full custody |  |
| Column | `type_of_custody` | `custody_type` | Shared or full custody |  |
| Column | `wkly_days_in_care` | `weekly_days_in_care` | Average days a week the child is in care |  |
| Array | `full` | `full_rates` | Household full rates, current and before the AGA |  |
| Dataset | `mixed_custody` | `child_custody_scenario` | Children with the household's custody scenario |  |
| Column | `mixed_custody` | `has_mixed_custody` | Y when a household has both shared and full custody |  |
| Column | `diff_days` | `has_different_days_in_care` | Y when days in care differ between children |  |
| Column | `ftc_scenario` | `ftc_custody_scenario` | 1 to 4, the custody pattern that decides how FTC is worked out |  |
| Column | `custody_variation_cnt` | `custody_variation_count` | Children whose custody type differs from the first child's |  |
| Column | `day_variation_cnt` | `day_variation_count` | Children whose days in care differ from the first child's |  |
| Column | `first_custody` | `first_child_custody_type` | Custody type of the first child |  |
| Column | `first_days` | `first_child_weekly_days` | Weekly days in care of the first child |  |
| Column | `custody_flag` | `custody_differs` | 1 when this child's custody type differs from the first child's |  |
| Column | `diff_day_flag` | `days_in_care_differ` | 1 when this child's days in care differ from the first child's |  |
| Dataset | `ftc_calculation` | `child_ftc_rates` | FTC rate for each child |  |
| Array | `child_rate` | `child_full_rates` | Full child rates, current and before the AGA |  |
| Column | `ftc_child_rate` | `child_ftc_full_rate` | Full weekly FTC rate for the child |  |
| Column | `ftc_child_rate_pre` | `child_ftc_full_rate_before_aga` | Full weekly FTC rate for the child before the active AGA date |  |
| Array | `child_wkly_rate` | `child_adjusted_rates` | Custody-adjusted child rates, current and before the AGA |  |
| Column | `ftc_child_wkly_rate` | `child_ftc_adjusted_rate` | Weekly FTC rate for the child after allowing for custody |  |
| Column | `ftc_child_wkly_rate_pre` | `child_ftc_adj_rate_before_aga` | Custody-adjusted rate for the child before the active AGA date |  |
| Dataset | `household_ftc` | `household_ftc_totals` | FTC rates added up for each household |  |
| Column | `full_rate` | `household_ftc_full_rate` | Total full FTC rate for the household |  |
| Column | `calculated_rate` | `household_ftc_adjusted_rate` | Total custody-adjusted FTC rate for the household |  |
| Column | `full_rate_pre` | `household_ftc_full_before_aga` | Total full FTC rate before the active AGA date |  |
| Column | `calculated_rate_pre` | `household_ftc_adj_before_aga` | Total custody-adjusted FTC rate before the active AGA date |  |
| Dataset | `ftc_rates` | `household_ftc_entitlement` | FTC entitlement for each case |  |
| Column | `ftc_rate` | `ftc_entitlement` | Weekly FTC entitlement, capped at the first child rate |  |
| Column | `ftc_rate_pre` | `ftc_entitlement_before_aga` | Weekly FTC entitlement before the active AGA date |  |
| Array | `calculated` | `adjusted_rates` | Household adjusted rates, current and before the AGA |  |
| Array | `household_rate` | `entitlements` | FTC entitlements, current and before the AGA |  |
| Array | `first_child_cap` | `entitlement_caps` | First child rates used as the cap |  |

## Section 3(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `caseparticipant_incare` | `children_in_care` | Children in care at least 3 days a week |  |
| Dataset | `single_vs_other_threshold` | `children_in_tenant_household` | Children who are not in an additional occupant's unit |  |
| Format | `eligible_children` | `case_with_eligible_children` | Finds a case with children in the tenant's household |  |
| Format | `daysincare_case` | `case_with_child_in_care` | Finds a case with a child in care at least 3 days a week |  |
| Dataset | `case_ten_wait` | `tenancy_and_waitlist_cases` | All cases due for review |  |
| Column | `total_day_incare` | `has_child_in_care` | Y when the case has a child in care at least 3 days a week |  |
| Dataset | `case_info` | `case_details` | Case details and FTC entitlement |  |
| Dataset | `caseptner_sig` | `partnered_participants` | Participants who have a partner |  |
| Dataset | `both_ptners_sign` | `partner_not_primary` | Participants whose partner is not the primary client |  |
| Dataset | `partner_of_primary` | `partner_is_primary` | Participants whose partner is the primary client |  |
| Format | `pn_swn` | `signing_partner_swn` | Finds a signing partner of the primary client |  |
| Dataset | `signatory` | `joint_signatories` | People where both partners signed |  |
| Format | `primary_swn` | `joint_signatory_primary_swn` | Finds a primary client whose partner also signed |  |
| Dataset | `sign_flag` | `partner_signature_flags` | Partnered participants, marked when both partners signed |  |
| Column | `partners_sign` | `both_partners_signed` | Y when both partners signed |  |
| Dataset | `sben` | `swiftt_benefits` | SWIFTT benefits for assessed people |  |
| Column | `nonstandard` | `is_nonstandard_rate` | Y when the benefit is paid at a non-standard rate |  |
| Dataset | `keep_nonstandard` | `nonstandard_rate_benefits` | Benefits paid at a non-standard rate |  |
| Column | `nsrt` | `nonstandard_rate` | Non-standard benefit rate |  |
| Column | `rsncd` | `benefit_reason_code` | Reason code for the benefit status |  |
| Column | `freq` | `income_frequency_code` | How often the income is received |  |
| Format | `nonst_swn` | `nonstandard_rate_swn` | Finds a person paid at a non-standard rate |  |
| Dataset | `active_sben` | `active_benefits` | Benefits with status 3, 4 or 5 |  |
| Dataset | `clint` | `client_details` | SWIFTT client details |  |
| Dataset | `incm` | `swiftt_income_declarations` | SWIFTT income declarations |  |

## Section 4(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Format | `slp_swn` | `slp_exemption_swn` | Finds a person whose SLP benefit qualifies for an exemption |  |
| Dataset | `keep_incm_cce` | `child_care_cost_income` | Declarations that include child care costs |  |
| Column | `childcarecost` | `child_care_exemption` | Text shown when child care costs apply |  |
| Dataset | `active_keep_incm_slp` | `active_slp_exemptions` | People with a current SLP exemption |  |
| Column | `slp_exemptions` | `slp_exemption_text` | Text shown when an SLP exemption applies |  |
| Column | `effdt` | `effective_from_date` | Date the SWIFTT record takes effect |  |
| Dataset | `active_keep_incm_cce` | `active_child_care_exemptions` | People with child care costs on an active benefit |  |
| Dataset | `sben_obf` | `benefits_with_obligations` | Active benefits that can carry work obligations |  |
| Format | `useswn` | `obligation_benefit_swn` | Finds a person on a benefit that can carry obligations |  |
| Dataset | `wami` | `sanction_history` | Work obligation sanctions |  |
| Column | `inpdt` | `input_date` | Date the SWIFTT record was entered |  |
| Column | `inptime` | `input_time` | Time the SWIFTT record was entered |  |
| Column | `sanctcd` | `sanction_code` | Type of sanction |  |
| Column | `recompdt` | `recompliance_date` | Date the person complied again |  |
| Column | `sanctdt` | `sanction_date` | Date of the sanction |  |
| Column | `sanctpct` | `sanction_percent` | Sanction as a percentage |  |
| Column | `sanctamt` | `sanction_amount` | Sanction as an amount |  |
| Dataset | `wamidta` | `latest_sanction` | Latest sanction for each person |  |
| Dataset | `swiftt_wt_graduated_sanctions` | `active_graduated_sanctions` | People with a graduated sanction in force |  |
| Column | `obligation_fail` | `sanction_exception` | Text shown when a sanction applies |  |
| Format | `actswn` | `benefit_swn` | Finds a person on a benefit other than service 839 |  |
| Dataset | `wasp_warrant` | `warrant_records` | Warrant to arrest records |  |
| Format | `wtaoid` | `warrant_record_id` | Finds a warrant record by its identifier |  |
| Dataset | `wasp_warrant_status` | `warrant_statuses` | Status history of the warrants |  |
| Dataset | `wasp_warrant_status_det` | `warrant_status_details` | Warrant status history with warrant details |  |
| Dataset | `wasp_warrant_case_status` | `latest_warrant_status` | Latest status of each warrant |  |
| Dataset | `warrant_to_arrest_current` | `active_warrants` | People with a current warrant to arrest |  |
| Column | `warrants` | `warrant_exception` | Text shown when a warrant applies |  |
| Macro | `exceptions_input` | `add_case_to_exceptions` | Adds the case to one type of exception |  |
| Macro parameter | `input` | `exception_data` | Exceptions of one type, by person |  |
| Macro parameter | `output` | `result_data` | The same exceptions with the case added |  |
| Dataset | `active_cce` | `child_care_exception_cases` | Child care exceptions, with the case |  |
| Dataset | `active_slp` | `slp_exception_cases` | SLP exceptions, with the case |  |
| Dataset | `active_wta` | `warrant_exception_cases` | Warrant exceptions, with the case |  |
| Dataset | `active_sanc` | `sanction_exception_cases` | Sanction exceptions, with the case |  |
| Dataset | `case_exceptions` | `possible_exceptions_by_case` | Possible exceptions sorted by case |  |
| Dataset | `exceptions_type` | `case_exception_types` | Exception types that apply to each case |  |

## Section 4(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `sbens` | `active_benefits_with_client` | Active benefits with client details |  |
| Column | `incst` | `income_status_code` | Status of the income declaration |  |
| Dataset | `incm_all` | `current_income_declarations` | Current SWIFTT income declarations |  |
| Dataset | `incms` | `swiftt_income_items` | Separate income items on a declaration |  |
| Column | `incno` | `income_record_number` | Links income items to their declaration |  |
| Macro | `income_all` | `derive_weekly_income` | Converts SWIFTT income items to weekly amounts |  |
| Macro parameter | `datain1` | `benefit_data` | Benefits to find income for |  |
| Macro parameter | `dataout` | `output_suffix` | Ending of the output dataset name |  |
| Macro parameter | `income_cds` | `income_codes` | Income codes to include |  |
| Dataset | `nzincm` | `benefit_declarations` | Income declarations matched to benefits |  |
| Dataset | `nzincms` | `benefit_income_items` | Income items matched to benefits |  |
| Column | `date` | `income_as_at_date` | Period end date stored on each item |  |
| Column | `amnt` | `income_amount` | Income amount for the stated frequency |  |
| Column | `latest_flag` | `latest_declaration_found` | y once the latest declaration has been found |  |
| Column | `output_flag` | `is_latest_declaration` | y while reading the latest declaration |  |
| Column | `inccd` | `income_code` | Type of income |  |
| Column | `weekinc` | `weekly_income` | Income converted to a weekly amount |  |
| Dataset | `incmo` | `total_income_by_benefit` | Weekly income added up for each person and benefit |  |
| Dataset | `income_excep` | `income_exceptions` | Weekly income used for the exception test (name built by the macro) |  |
| Column | `income` | `total_weekly_income` | Total weekly income for the person and benefit |  |
| Macro variable | `thrshld_nocost_amt` | `income_limit_no_exemption` | Income limit when no exemption applies |  |
| Macro variable | `thrshld_cost_amt` | `income_limit_with_exemption` | Income limit when a child care or SLP exemption applies |  |
| Dataset | `income_entitlement` | `exception_income_test` | Possible exceptions compared with the income limit |  |
| Column | `entitlement` | `income_limit_result` | Whether income is "under" or "over" the limit |  |
| Format | `full_rate_swn` | `under_limit_swn` | Finds a person whose income is under the limit |  |
| Dataset | `exceptions` | `cases_over_income_limit` | Cases over the income limit, with exception types |  |

## Section 4(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `rate_swn` | `full_benefit_rates` | Full benefit rate for people under the income limit |  |
| Format | `marriedsrte` | `married_rate_code` | Finds a married benefit rate code |  |
| Format | `halfsrte` | `half_married_rate_code` | Finds a half-married benefit rate code |  |
| Dataset | `rate_srtet_sign` | `payable_benefit_rates` | Full rates, halved when both partners signed |  |
| Format | `ratepw_swn` | `full_rate_client_swn` | Finds a person whose full benefit rate is used |  |

## Section 5(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `ccs_cohort` | `ccs_records` | CCS records for assessed people |  |
| Column | `swn2` | `second_swn` | Second SWN on the CCS record |  |
| Column | `temp` | `swap_swn` | Holds an SWN while the two are swapped |  |
| Column | `order` | `read_order` | Order in which the CCS record was read |  |
| Dataset | `ccs_inclu` | `current_ccs_records` | Current CCS records |  |
| Dataset | `inclusions_ccs` | `latest_ccs_income` | Latest CCS income for each person |  |
| Column | `ccs_income_all` | `ccs_gross_income` | Total CCS income before tax |  |
| Column | `ccs_income` | `ccs_net_income` | CCS income after tax | Yes |

## Section 5(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Format | `findswn` | `active_benefit_swn` | Finds a person with an active benefit |  |
| Dataset | `srte_all_exc` | `benefit_rate_changes` | Benefit rate changes this period |  |
| Dataset | `psrteo` | `benefit_payments` | Net benefit and supplement payments |  |
| Array | `svcd` | `supplement_codes` | The nine supplement codes |  |
| Array | `amnt` | `supplement_amounts` | The nine supplement amounts |  |
| Column | `ftcpaid` | `swiftt_ftc_paid` | FTC paid through SWIFTT | Yes |
| Column | `suppaid` | `supplements_paid` | Total supplements other than FTC |  |
| Column | `paidn` | `benefit_net_paid` | Net benefit paid, or the full rate for people under the income limit | Yes |
| Dataset | `signatory_rate_under` | `assessed_benefit_payments` | Benefit payments after applying full rates |  |
| Dataset | `benefit_sum_now` | `benefit_totals` | Benefit and FTC totals for each person |  |

## Section 5(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `all` | `taxed_income_items` | Weekly income items after tax |  |
| Column | `tax_rate_s` | `income_tax_rate` | Secondary tax rate, as a column |  |
| Column | `weekinc_tax` | `net_weekly_income` | Weekly income after tax, or the asset value for code 12 |  |
| Dataset | `ben_incm` | `swiftt_income_by_type` | SWIFTT income for each person, split by type |  |
| Column | `incomeg_now_ern` | `swiftt_earnings` | Earnings | Yes |
| Column | `incomeg_now_sup` | `swiftt_superannuation` | Superannuation | Yes |
| Column | `incomeg_now_oth` | `swiftt_other_income` | Other income, set to zero for non-standard rate clients | Yes |
| Column | `incomeg_now_acc` | `swiftt_acc` | ACC payments | Yes |
| Column | `incomeg_now_ope` | `swiftt_overseas_pension` | Overseas pension | Yes |
| Column | `incomeg_now_csreg` | `swiftt_child_support_regular` | Regular child support | Yes |
| Column | `incomeg_now_cspriv` | `swiftt_child_support_private` | Private child support | Yes |
| Column | `incomeg_now_cspart` | `swiftt_child_support_partner` | Partner's child support | Yes |
| Column | `incomeg_now_renpor` | `swiftt_rental_income` | Rental property income | Yes |
| Column | `incomeg_now_all` | `swiftt_income_without_rental` | Total of the types above, without rental income |  |
| Column | `new_incomeg_now_all` | `swiftt_income_with_rental` | The same total plus rental income |  |
| Dataset | `income_sum_now_int` | `swiftt_interest_totals` | Interest for each person |  |
| Column | `incomeg_now_int` | `swiftt_interest` | Interest, not included in either total above | Yes |
| Dataset | `income_sum_now_div` | `swiftt_dividend_totals` | Dividends for each person |  |
| Column | `incomeg_now_div` | `swiftt_dividends` | Dividends, not included in either total above | Yes |
| Dataset | `income_sum_now_asset` | `swiftt_asset_totals` | Cash assets for each person |  |
| Column | `incomeg_now_asset` | `swiftt_cash_assets` | Value of cash assets, not income | Yes |
| Column | `has_all` | `has_counted_income` | 1 when the person has income of a counted type |  |
| Column | `has_int` | `has_interest` | 1 when the person has interest |  |
| Column | `has_div` | `has_dividends` | 1 when the person has dividends |  |
| Column | `has_asset` | `has_cash_assets` | 1 when the person has cash assets |  |
| Dataset | `tenti_b_r` | `tenti_board_rent_history` | TENTI board and rent records |  |
| Dataset | `tenant_costs` | `latest_tenti_board_rent` | Latest TENTI board and rent records |  |
| Dataset | `sum_b_r_amount` | `tenti_board_rent_totals` | TENTI board and rent for each person |  |
| Column | `b_r_income` | `swiftt_board_rent` | TENTI board and rent, full amount | Yes |
| Column | `b_r_income_62` | `swiftt_board_rent_62_percent` | 62% of TENTI board and rent |  |
| Dataset | `non_accommodation` | `non_accommodation_payments` | TENTI non-accommodation payments |  |
| Dataset | `sum_nap` | `nap_totals` | Non-accommodation payments for each person |  |

## Section 5(D)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Format | `stpc` | `current_student_swn` | Finds a person with a current study period |  |
| Dataset | `sals_current_apps` | `sals_current_applications` | Applications for a current study period |  |
| Format | `curr_sal` | `sals_current_applicant_swn` | Finds a person with a current application |  |
| Column | `i_start_date` | `income_start_date` | Start date of the SALS income |  |
| Column | `i_end_date` | `income_end_date` | End date of the SALS income |  |
| Column | `i_start_dt` | `income_start_datetime` | Start of the SALS income, as a datetime |  |
| Column | `i_end_dt` | `income_end_datetime` | End of the SALS income, as a datetime |  |
| Dataset | `sals_income_curr` | `sals_latest_income` | Latest SALS income for each change date |  |
| Dataset | `sals_income_excl` | `sals_income_changed_in_period` | SALS income that changed this period |  |
| Column | `last_income` | `previous_income` | Income on the previous record |  |
| Column | `change` | `income_changed` | Y when income differs from the previous record |  |
| Dataset | `sals_income_curr_final` | `sals_current_income` | Current SALS income for each person |  |
| Column | `assessment_dt` | `assessment_datetime` | Assessment date and time |  |
| Column | `aspr_start_date` | `assessment_period_start_date` | Start of the assessment period |  |
| Column | `aspr_end_date` | `assessment_period_end_date` | End of the assessment period |  |
| Column | `aspr_start_dt` | `assessment_start_datetime` | Start of the assessment period, as a datetime |  |
| Column | `aspr_end_dt` | `assessment_end_datetime` | End of the assessment period, as a datetime |  |
| Dataset | `sals_current_assessment_appr` | `sals_approved_assessments` | Approved student allowance assessments |  |
| Macro variable | `sals_rate_var` | `allowance_rate_column` | Name of the column that holds the allowance rate |  |
| Dataset | `sals_current_assess_changes` | `sals_latest_assessment` | Latest approved assessment, with its change date |  |
| Dataset | `sals_sa_change_events` | `student_allowance_changes` | Each start or rate change of an allowance |  |
| Column | `old_end_date` | `previous_end_date` | End date of the previous assessment |  |
| Column | `old_rate` | `previous_rate` | Allowance rate of the previous assessment |  |
| Dataset | `sals_current_sa_appr` | `current_student_allowances` | Current student allowances |  |
| Dataset | `sals_current_sa_excl` | `changed_student_allowances` | Current allowances that changed this period |  |
| Column | `stable_sa` | `allowance_is_stable` | Y when the allowance did not change this period |  |
| Dataset | `sals_final_output` | `sals_income_and_allowance` | SALS income and allowance for each person |  |
| Column | `sals_current_app` | `has_current_sals_application` | Y when the person has a current application |  |
| Column | `sals_allowance` | `sals_student_allowance` | Net student allowance | Yes |

## Section 5(E)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `ccs_exclu` | `ccs_changes` | CCS records that changed this period |  |
| Dataset | `incm_now_exc` | `income_declaration_changes` | Income declarations that changed this period |  |
| Dataset | `ssup` | `residential_support_supplements` | Residential Support Service supplements, code 830 |  |
| Dataset | `prntsupo` | `residential_support_clients` | Benefit clients with Residential Support Service |  |
| Dataset | `exclusions_swn` | `excluded_people` | People who cause their case to be excluded |  |
| Format | `excluded_swns` | `excluded_swn` | Finds an excluded person |  |
| Format | `swn_exc_caseid` | `case_excluded_by_person` | Finds a case excluded because of a person |  |
| Dataset | `cirp_supp_details` | `cirp_payments` | CIRP payments |  |
| Column | `cirp` | `cirp_weekly_payment` | Weekly CIRP payment | Yes |
| Column | `chgdt` | `cirp_change_date` | Date the CIRP payment changed |  |

## Section 6(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Macro | `extract_cms_evidences` | `extract_cms_evidence` | Reads the five types of CMS income evidence |  |
| Macro variable | `table1` | `evidence_table1` | CMS asset table (2 to 5 follow the same pattern) |  |
| Macro variable | `short_name_table1` | `evidence_name1` | Short name used to build dataset names (2 to 5 follow the same pattern) |  |
| Macro variable | `income_variable1` | `amount_column1` | Income amount column (2 to 5 follow the same pattern) |  |
| Macro variable | `income_variable1_1` | `asset_value_column` | Asset value column |  |
| Macro variable | `freq_variable1` | `frequency_column1` | Frequency column (2 and 3 follow the same pattern) |  |
| Macro variable | `loop_counter` | `evidence_number` | Evidence type being read, 1 to 5 |  |
| Macro variable | `tbl` | `evidence_table` | Table being read |  |
| Macro variable | `short` | `evidence_name` | Short name of the evidence being read |  |
| Macro variable | `inc_var` | `amount_column` | Amount column being read |  |
| Macro variable | `freq_var` | `frequency_column` | Frequency column being read |  |
| Format | `caseparticipantroleid_one` | `changed_evidence_participant` | Finds a person with new evidence this period |  |
| Format | `successionid_one` | `changed_evidence_succession` | Finds an evidence record that is new this period |  |
| Column | `change_flag` | `amount_changed` | 1 when the amount differs from the previous record |  |
| Format | `caseparticipantroleid_three` | `changed_amount_participant` | Finds a person whose evidence amount changed |  |

## Section 6(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `exclusions_cp` | `excluded_participants` | People whose CMS evidence changed this period |  |
| Dataset | `exclusions_d15_other_income` | `cms_other_income_changes` | CMS other income evidence whose amount changed this period |  |
| Dataset | `exclusions_d37_wages_salary` | `cms_wages_salary_changes` | CMS wages and salary evidence whose amount changed this period |  |
| Dataset | `exclusions_d38_ftc` | `cms_ftc_changes` | CMS FTC evidence whose amount changed this period |  |
| Dataset | `exclusions_d39_mftc` | `cms_mftc_changes` | CMS MFTC evidence whose amount changed this period |  |
| Dataset | `exclusions_d6_asset` | `cms_asset_changes` | CMS asset evidence whose amount changed this period |  |
| Format | `excluded_caseparticipants` | `excluded_participant_id` | Finds a person whose CMS evidence changed |  |
| Format | `cp_exc_caseid` | `case_excluded_by_participant` | Finds a case excluded because of CMS evidence |  |
| Dataset | `income_d15_other_income_min` | `cms_other_income_remaining` | CMS other income that is neither student nor CIRP income |  |
| Dataset | `income_d15_oth_inc_sals` | `cms_other_income_student` | CMS other income identified as student income |  |
| Dataset | `income_d15_other_income_summed` | `cms_other_income_weekly` | CMS other income evidence added up for each participant |  |
| Column | `regex` | `student_income_pattern` | Compiled search pattern for student income |  |
| Column | `flag_sal` | `student_income_match` | Above 0 when the details mention student income |  |
| Column | `flag_cirp` | `is_cirp_income` | 1 when the details mention CIRP |  |

## Section 7(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `det16_cohort` | `cms_board_evidence` | CMS board payments for the cases under review |  |
| Dataset | `exclusions_boarders` | `board_changes` | Board evidence that changed this period |  |
| Format | `excluded_boarders` | `case_with_board_change` | Finds a case whose board changed this period |  |
| Dataset | `boarders_all` | `current_board_evidence` | Board evidence for cases without a change |  |
| Dataset | `boarders` | `current_boarders` | Current board payments |  |
| Dataset | `boarders_income` | `cms_board_totals` | CMS board for each case |  |
| Column | `count` | `boarder_number` | Position of the boarder, largest payment first |  |
| Column | `sum_except_first_two` | `cms_board_without_top_two` | CMS board without the two largest payments |  |
| Column | `all_board_income` | `cms_board` | CMS board, full amount | Yes |
| Column | `sum_board_income_62` | `cms_board_62_without_top_two` | 62% of CMS board without the two largest payments | Yes |

## Section 7(A1)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `rental_prty` | `rental_evidence` | CMS rental property evidence |  |
| Dataset | `evidencedescriptor_te` | `rental_evidence_descriptors` | Links rental evidence to cases |  |
| Dataset | `caseparticipantrole_te` | `rental_primary_participants` | Primary participants on cases with rental evidence |  |
| Dataset | `concernrole_te` | `rental_participant_swns` | SWNs of those participants |  |
| Dataset | `rent_income_cms` | `latest_cms_rent` | Latest CMS rent record for each participant |  |
| Macro variable | `rent_amt_invalid_cnt` | `invalid_rent_amount_count` | CMS rent amounts that are not numbers |  |
| Column | `rent_amt_invalid_cnt` | `invalid_rent_amount_count` | The same count, as a column |  |
| Dataset | `merge_b_r` | `cms_board_rent_totals` | CMS board and rent for each case |  |
| Column | `amountpaid_` | `cms_rent_text` | CMS rent amount, held as text |  |
| Column | `all_rent_income` | `cms_rent` | CMS rent as a number |  |
| Column | `sum_board_rent` | `cms_board_rent` | CMS board and rent, full amount | Yes |
| Column | `sum_board_rent_62` | `cms_board_rent_62_percent` | 62% of CMS board and rent | Yes |

## Section 7(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `exclusions_milestone` | `milestone_exclusions` | Cases excluded because of a milestone |  |
| Dataset | `casedecisions_all` | `case_decisions` | Case decisions for the cases under review |  |
| Dataset | `exclusions_reg_eligibility` | `eligibility_exclusions` | Cases with an eligibility decision this period |  |
| Dataset | `exclusions_irr_amount` | `irr_amount_exclusions` | Cases whose IRR amount changed this period |  |
| Dataset | `exclusions_irr_cal_reason` | `irr_reason_exclusions` | Cases whose IRR change reason changed this period |  |
| Format | `excluded_irr_changereason` | `case_with_irr_reason_change` | Finds a case whose IRR change reason changed |  |

## Section 7(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `exclusions_caseid` | `excluded_cases` | Cases excluded by a case-level rule |  |
| Format | `exc_caseid` | `excluded_case_id` | Finds a case excluded by a case-level rule |  |

## Section 8(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `all_swn_income` | `participant_swiftt_income` | SWIFTT, SALS, CIRP and TENTI income for each participant |  |
| Dataset | `all_swn_cp_income` | `participant_income` | All income for each participant |  |
| Column | `weeklyincome_summed` | `cms_asset_weekly_income` | Weekly income from assets in CMS | Yes |
| Dataset | `income_d6_asset_summed` | `cms_asset_weekly` | CMS asset evidence added up for each participant |  |
| Column | `assetsvalue_summed` | `cms_asset_value` | Value of assets in CMS | Yes |
| Column | `otherincome_summed` | `cms_other_income` | Weekly other income in CMS | Yes |
| Dataset | `income_d37_wages_salary_summed` | `cms_wages_salary_weekly` | CMS wages and salary evidence added up for each participant |  |
| Column | `wagesorsalary_summed` | `cms_wages_salary` | Weekly wages and salary in CMS | Yes |
| Dataset | `income_d38_ftc_last` | `cms_ftc_latest` | Latest CMS FTC evidence for each participant |  |
| Dataset | `income_d39_mftc_last` | `cms_mftc_latest` | Latest CMS MFTC evidence for each participant |  |
| Dataset | `total_swn_cp_income` | `case_income_totals` | Income added up for each case |  |
| Dataset | `all_income` | `household_income` | Income and details for each household |  |
| Array | `summary_vars` | `income_totals` | Totals to set to zero when missing |  |

## Section 8(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Column | `asset_value` | `total_asset_value` | SWIFTT and CMS asset value |  |
| Column | `asset_minus_threshold` | `assets_above_threshold` | Assets above the asset threshold |  |
| Column | `annual_income_asset` | `swiftt_annual_asset_income` | Yearly interest and dividends in SWIFTT |  |
| Column | `swf_weekly_inc` | `swiftt_weekly_asset_income` | Weekly SWIFTT income on assets above the threshold |  |
| Column | `inc_per_asset` | `income_per_asset_dollar` | Yearly income for each dollar of SWIFTT assets |  |
| Column | `swf_asset_minus_threshold` | `swiftt_assets_above_threshold` | SWIFTT assets above the asset threshold |  |
| Column | `weekly_inc` | `actual_weekly_asset_income` | Actual weekly income from assets |  |
| Column | `est_asset_inc` | `deemed_weekly_asset_income` | Weekly income assumed at 2.84% a year |  |
| Column | `asset_income` | `assessed_asset_income` | The higher of actual and deemed asset income | Yes |
| Column | `all_income` | `household_income_old_boarder` | Household income under the old boarder rule | Yes |
| Column | `all_income_new` | `household_income_new_boarder` | Household income under the new boarder rule, before board and rent | Yes |
| Column | `ftc_income` | `ftc_received` | FTC received, from SWIFTT or CMS | Yes |
| Column | `b_r_income_62_2` | `swiftt_board_rent_62_or_missing` | 62% of TENTI board and rent, missing when zero | Yes |
| Column | `board_rent_final_62` | `assessed_board_rent_62_percent` | 62% of board and rent, from TENTI or else CMS |  |

## Section 9(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Macro | `hh_irr` | `household_income_irr` | Works out IRR from household income |  |
| Macro parameter | `income` | `household_income` | Household income |  |
| Macro parameter | `board` | `board_rent` | 62% of board and rent, blank for the old boarder rule |  |
| Macro parameter | `out` | `result` | Column that receives the answer |  |
| Macro variable | `board_term` | `board_rent_term` | Extra term added to the sum for board and rent |  |
| Column | `irr_ftc` | `ftc_portion` | The part of the IRR that comes from FTC | Yes |
| Macro | `est_irr` | `estimated_irr` | Takes the higher IRR, rounds it down and applies the minimum |  |
| Macro parameter | `inc` | `income_irr` | IRR based on household income |  |
| Dataset | `single_vs_couple` | `couple_households` | Household units with more than one adult |  |
| Column | `householdunit_count` | `adults_in_household_unit` | Number of adults in the household unit |  |
| Format | `single_vs_couple_caseid` | `couple_case_id` | Finds a case with a couple |  |
| Format | `mftc_caseid` | `case_with_mftc_evidence` | Finds a case with MFTC evidence |  |
| Macro variable | `js_rate_missing_cnt` | `missing_js_rate_count` | Cases with no Jobseeker rate |  |
| Column | `js_rate_missing_cnt` | `missing_js_rate_count` | The same count, as a column |  |
| Dataset | `calculated_mftc_final` | `case_estimated_irrs` | Estimated IRRs for each case, after the MFTC top-up |  |
| Column | `js_rate_25` | `js_rate_25_percent` | 25% of the Jobseeker rate |  |
| Column | `js_rate_25_pre` | `js_rate_25_percent_before_aga` | 25% of the earlier Jobseeker rate |  |
| Column | `earnings` | `weekly_earnings` | Weekly earnings used for the MFTC hours test |  |
| Column | `mftc_topped_nt_nb` | `mftc_top_up_applied_nt_nb` | 1 when the MFTC top-up raised the NT/NB estimate |  |
| Array | `est` | `estimated_irrs` | The three estimated IRRs |  |
| Column | `irr_calculated_new` | `estimated_irr_nt_nb` | Estimated IRR, new threshold and new boarder rule | Yes |
| Column | `irr_calculated_ot_nb` | `estimated_irr_ot_nb` | Estimated IRR, old threshold and new boarder rule | Yes |
| Column | `irr_calculated` | `estimated_irr_ot_ob` | Estimated IRR, old threshold and old boarder rule | Yes |
| Column | `income_threshold` | `new_threshold` | New threshold for this household |  |
| Column | `income_threshold_old` | `old_threshold` | Old threshold for this household |  |
| Column | `js_rate_pre` | `js_rate_before_aga` | Jobseeker rate before the active AGA date |  |
| Column | `irr_ftc_pre` | `ftc_portion_before_aga` | The FTC part, using rates before the active AGA date |  |
| Column | `irr_js_rate` | `js_irr_old_boarder` | Jobseeker minimum IRR, old boarder rule | Yes |
| Column | `irr_js_rate_new` | `js_irr_new_boarder` | Jobseeker minimum IRR, new boarder rule | Yes |
| Column | `irr_js_rate_pre_aga` | `js_irr_before_aga` | Jobseeker minimum IRR using rates before the active AGA date |  |
| Column | `irr_income_new` | `household_income_irr_nt_nb` | IRR from household income, new threshold and new boarder rule | Yes |
| Column | `irr_income_ot_nb` | `household_income_irr_ot_nb` | IRR from household income, old threshold and new boarder rule | Yes |
| Column | `irr_income` | `household_income_irr_ot_ob` | IRR from household income, old threshold and old boarder rule | Yes |
| Column | `js_driven` | `js_irr_sets_estimate` | 1 when the Jobseeker IRR is higher than the income IRR |  |
| Column | `irr_calculated_pre_aga_js` | `estimated_js_irr_before_aga` | Estimated IRR from the earlier Jobseeker rate |  |

## Section 10(A)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `det41_irr_reason_all` | `irr_change_reasons` | IRR change reasons for the cases under review |  |
| Dataset | `det41_irr_reason_sorted` | `irr_change_reasons_sorted` | The same reasons in date order |  |
| Dataset | `irr_reason` | `latest_irr_change_reason` | Latest IRR change reason for each case |  |

## Section 10(B)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `member_map` | `case_participant_lookup` | Links people to their cases |  |
| Macro variable | `nap_has_date` | `nap_date_column_exists` | 1 when the NAP table has the date column |  |
| Macro variable | `nap_rows` | `nap_row_count` | Number of NAP rows |  |
| Column | `sals_chg_date` | `sals_income_change_date` | Date SALS income changed |  |
| Column | `sa_chg_date` | `student_allowance_change_date` | Date the student allowance changed |  |
| Dataset | `income_d6_asset_all` | `cms_asset_evidence` | CMS asset evidence in force (name built by the macro) |  |
| Column | `d6` | `in_cms_asset` | 1 when the row comes from CMS asset evidence |  |
| Dataset | `income_d15_other_income_all` | `cms_other_income_evidence` | CMS other income evidence in force (name built by the macro) |  |
| Column | `d15` | `in_cms_other_income` | 1 when the row comes from CMS other income evidence |  |
| Dataset | `income_d37_wages_salary_all` | `cms_wages_salary_evidence` | CMS wages and salary evidence in force (name built by the macro) |  |
| Column | `d37` | `in_cms_wages_salary` | 1 when the row comes from CMS wages and salary evidence |  |
| Dataset | `income_d38_ftc_all` | `cms_ftc_evidence` | CMS FTC evidence in force (name built by the macro) |  |
| Column | `d38` | `in_cms_ftc` | 1 when the row comes from CMS FTC evidence |  |
| Dataset | `income_d39_mftc_all` | `cms_mftc_evidence` | CMS MFTC evidence in force (name built by the macro) |  |
| Column | `d39` | `in_cms_mftc` | 1 when the row comes from CMS MFTC evidence |  |
| Column | `in_brd` | `in_cms_board` | 1 when the row comes from CMS board evidence |  |
| Column | `in_rnt` | `in_cms_rental` | 1 when the row comes from CMS rental evidence |  |

## Section 10(C)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `aga_income_flag` | `case_aga_income_result` | Whether each case's income changes were due only to the AGA |  |
| Column | `last_income_change_aga` | `last_income_change_is_aga` | Y when the latest income change was the AGA |  |
| Column | `n_since` | `changes_since_irr_change` | Income changes since the last IRR change |  |
| Column | `n_non_aga_since` | `non_aga_since_irr_change` | Those changes that were not the AGA |  |
| Column | `n_non_aga_window` | `non_aga_changes_in_period` | Changes this period that were not the AGA |  |
| Column | `aga_income_flag` | `income_change_aga_only` | Y when every income change since the last IRR change was the AGA |  |

## Section 10(D)

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `compare_irr` | `cases_for_output` | Cases to report, with IRR differences |  |
| Dataset | `chk_suppressed` | `suppressed_cases` | Cases suppressed, with the reason |  |
| Column | `irr_difference_new` | `irr_difference_nt_nb` | Estimated NT/NB IRR less the current IRR | Yes |
| Column | `irr_difference` | `irr_difference_ot_ob` | Estimated OT/OB IRR less the current IRR | Yes |
| Column | `aga_js_flag` | `js_change_aga_only` | Y when only the AGA change to the Jobseeker rate explains the difference |  |
| Macro variable | `n_total` | `suppressed_count` | All suppressed cases |  |
| Macro variable | `n_thr` | `within_window_count` | Cases suppressed because a difference is small |  |
| Macro variable | `n_nt_nb` | `nt_nb_count` | Cases suppressed on the NT/NB difference |  |
| Macro variable | `n_ot_nb` | `ot_nb_count` | Cases suppressed on the OT/NB difference |  |
| Macro variable | `n_ot_ob` | `ot_ob_count` | Cases suppressed on the OT/OB difference |  |
| Macro variable | `n_old_only` | `old_threshold_only_count` | Cases suppressed only by an old threshold estimate |  |
| Macro variable | `n_supp_aga` | `aga_suppressed_count` | Cases held back because only the AGA changed |  |

## Section 11

| Kind | Old name | New name | What it holds | Output |
|---|---|---|---|---|
| Dataset | `column_spec` | `output_columns` | Columns of the main output |  |
| Macro parameter | `cols_mvar` | `columns_out` | Macro variable that receives the column list |  |
| Macro parameter | `labels_mvar` | `titles_out` | Macro variable that receives the title list |  |
| Dataset | `column_spec_active` | `active_output_columns` | Main output columns used in this run |  |
| Dataset | `supp_column_spec` | `suppressed_file_columns` | Columns of the suppressed-records file |  |
| Dataset | `supp_column_spec_active` | `active_suppressed_file_columns` | Suppressed-records columns used in this run |  |
| Dataset | `s2p_name_check` | `invalid_s2p_titles` | Column titles that break the S2P naming rule |  |
| Macro variable | `s2p_name_errors` | `invalid_new_title_count` | New titles that break the rule |  |
| Macro variable | `s2p_name_existing` | `invalid_existing_title_count` | Existing titles that break the rule, which are accepted |  |
| Macro | `log_s2p_name_check` | `log_s2p_title_check` | Logs titles that break the S2P naming rule |  |
| Column | `n_existing` | `existing_title_count` | Existing titles logged so far |  |
| Macro | `stop_on_name_errors` | `stop_on_invalid_new_titles` | Stops the run if a new title breaks the rule |  |
| Macro variable | `final_var_list` | `output_column_list` | Main output columns, in order |  |
| Macro variable | `label_list` | `output_title_list` | Main output titles |  |
| Macro variable | `supp_var_list` | `suppressed_column_list` | Suppressed-records columns, in order |  |
| Macro variable | `supp_label_list` | `suppressed_title_list` | Suppressed-records titles |  |
| Macro variable | `n_all` | `history_row_count` | Rows written to the history table |  |
| Macro variable | `n_s2p` | `s2p_row_count` | Rows sent to S2P |  |
| Macro variable | `n_held` | `held_back_row_count` | Rows held back from S2P |  |
| Macro | `daily_update` | `update_daily_history` | Replaces the current period in the history table |  |
