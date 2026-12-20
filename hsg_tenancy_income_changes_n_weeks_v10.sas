************************************************************************************;
************************************************************************************;
**** TENANCY INCOME CHANGES N WEEKS                                             ****;
****                                                                            ****;
**** Date Written : 16 May 2018                                                 ****;
**** Author(s)    : Mike ORourke, James Marriott                                ****;
**** JIRA no.     : IID-3506                                                    ****;
************************************************************************************;
**** GENERAL PROGRAM INFORMATION                                                ****;
****                                                                            ****;
**** Program Name : hsg_tenancy_income_changes_n_weeks.sas                      ****;
**** Purpose      : The Income change build output csv file goes to S2P which   ****;
****                then gets turned into workflow tasks that the Centralised   ****;
****                Unit Housing processors manually process.                   ****;
**** Overview     : Attempts to assess if housing tenancy and waitlist clients  ****;
****                have had a permanent change in income prior to the past N   ****;
****                weeks, that could lead to a change in IRRS.                 ****;
**** Code Location: /r02/prod/hsg_housing/measures/sasprogs                     ****;
**** Log Location : /r02/prod/hsg_housing/measures/saslogs                      ****;
**** Re-runable   : Job is rerunable. Note, the output needs to be produced     ****;
****                daily, even if this is done retrospectively                 ****;
************************************************************************************;
**** DEPENDENCIES AND LIMITATIONS                                               ****;
****                                                                            ****;
**** Input(s)     : curcfull.casedecision                                       ****;
****                curcfull.caseparticipantrole                                ****;
****                curcfull.concernrole                                        ****;
****                curcfull.evidencedescriptor                                 ****;
****                curcfull.milestonedelivery                                  ****;
****                curcfull.msddet44                                           ****;
****                hsgday.control_table                                        ****;
****                hsgmart.register_case_daily                                 ****;
****                hsgmart.register_caseparticipants_daily                     ****;
****                hsgmart.tenancy_case_daily                                  ****;
****                hsgmart.tenancy_caseparticipants_daily                      ****;
****                ipvwaifa.det6_p_asset_cms                                   ****;
****                ipvwaifa.det15_p_other_income_cms                           ****;
****                ipvwaifa.det16_p_board_payment_cms                          ****;
****                ipvwaifa.det26_c_inc_rel_rent_cms                           ****;
****                ipvwaifa.det37_p_wages_and_salary_cms                       ****;
****                ipvwaifa.det38_p_fam_tax_credit_cms                         ****;
****                ipvwaifa.det39_p_min_famtax_credit_cms                      ****;
****                ipvwaifa.det41_c_irr_calc_reason_cms                        ****;
****                salsfull.applications                                       ****;
****                salsfull.assessment_periods                                 ****;
****                salsfull.incomes                                            ****;
****                salsfull.study_period_components                            ****;
****                swffull.clint                                               ****;
****                swffull.ccs                                                 ****;
****                swffull.fsrtt                                               ****;
****                swffull.incm                                                ****;
****                swffull.incms                                               ****;
****                swffull.na_payments                                         ****;
****                swffull.sben                                                ****;
****                swffull.srte  (CHGTP used for AGA identification)           ****;
****                swffull.srtet                                               ****;
****                swffull.ssup                                                ****;
****                swffull.tax                                                 ****;
****                swffull.tax_code_mapping                                    ****;
****                swffull.tenant_cost_history                                 ****;
****                swffull.wami                                                ****;
****                waspfull.wasp                                               ****;
****                waspfull.waspstatus                                         ****;
****                                                                            ****;
**** Output(s)    : housing_irr_income_report.csv (S2P - AGA-only rows held     ****;
****                back unless aga_rows_to_s2p=Y)                              ****;
****                HSGDAY.HSG_TENANCY_INCOME_CHANGE (all rows)                 ****;
****                housing_irr_suppressed_report.csv (suppressed rows, to the  ****;
****                suppression mailbox - not the S2P task inbox, SR-FR-01)     ****;
****                HSGDAY.INCOME_D15_OTH_INC_CIRP                              ****;
****                                                                            ****;
**** Dependencies : Control table rows (all optional, defaults in Section 1):   ****;
****                aga_effective_date, boarder_rule_cutoff, aga_chgtp,         ****;
****                aga_income_scope, aga_rows_to_s2p, nap_date_var,            ****;
****                irr_tolerance_lower, irr_tolerance_upper, irr_minimum,      ****;
****                max_s2p_label_length, strict_options, supp_to_s2p,          ****;
****                supp_out_file_name, supp_emstp_prim, supp_emstp_add         ****;
****                                                                            ****;
**** Limitations  : Requires SRTET 046/051 rows for the latest AGA date to be   ****;
****                loaded before 1 April each year (run stops otherwise).      ****;
************************************************************************************;
**** STEPS IN THE PROGRAM                                                       ****;
****                                                                            ****;
**** SECTION ONE  : ASSIGN MACRO PARAMETERS                                     ****;
**** SECTION TWO  : SWF-BASED RATES                                             ****;
****         (A)  : TAX RATES                                                   ****;
****         (B)  : FTC STANDARD RATES (CURRENT AND PRE-AGA)                    ****;
****         (C)  : HOUSEHOLD TYPE RATES (CURRENT AND PRE-AGA)                  ****;
**** SECTION THREE: HOUSEHOLDS AND MEMBER COHORTS                               ****;
****         (A)  : HOUSEHOLD SPECIFIC CLIENT COHORTS                           ****;
****         (B)  : FTC RATES BY HOUSEHOLD CUSTODY TYPE                         ****;
****         (C)  : SETTING UP FLAGS/INFORMATION FOR FURTHER USE                ****;
**** SECTION FOUR : CLIENTS CLASSED AS POSSIBLE EXCEPTIONS                      ****;
****         (A)  : DETERMINE POSSIBLE EXCEPTIONS                               ****;
****         (B)  : INCOME ASSESSMENT FOR POSSIBLE EXCEPTIONS                   ****;
****         (C)  : EXTRACT FULL RATE OF BENEFIT FOR UNDER ENTITLEMENT CLIENTS  ****;
**** SECTION FIVE : SWN BASED INCOME                                            ****;
****         (A)  : SWIFTT CCS INFORMATION                                      ****;
****         (B)  : SWIFTT SRTE INFORMATION                                     ****;
****         (C)  : SWN BASED REPORTED INCOME                                   ****;
****         (D)  : SALS STUDENT REPORTED INCOME                                ****;
****         (E)  : SWN BASED EXCLUSIONS                                        ****;
****         (F)  : CIRP CLIENTS                                                ****;
**** SECTION SIX  : CASEPARTICIPANTROLEID BASED INCOME                          ****;
****         (A)  : EXTRACT INCOME FROM CMS EVIDENCE DET TABLES                 ****;
****         (B)  : CASEPARTICIPANTROLEID BASED EXCLUSIONS                      ****;
**** SECTION SEVEN: CASEID BASED INCOME                                         ****;
****         (A)  : BOARDER INCOME                                              ****;
****         (A1) : RENT PAYMENT                                                ****;
****         (B)  : APPLY EXCLUSION RULES                                       ****;
****         (C)  : CASEID BASED EXCLUSIONS                                     ****;
**** SECTION EIGHT: ALL HOUSEHOLD INCOME                                        ****;
****         (A)  : MERGE INCOME ONTO CASE & APPLY HIERARCHY                    ****;
****         (B)  : ASSET INCOME ASSESSMENT                                     ****;
**** SECTION NINE : ESTIMATED INCOME RELATED RENT (IRR)                         ****;
****         (A)  : THREE-WAY ESTIMATED IRR (NT/NB, OT/NB, OT/OB) + PRE-AGA JS  ****;
****         (B)  : MFTC INCOME RELATED RENT TOP UP                             ****;
**** SECTION TEN  : REVIEW COHORT, THRESHOLD AND AGA SUPPRESSION                ****;
**** SECTION ELEVEN : FINAL OUTPUT, HISTORY AND S2P FEED                        ****;
************************************************************************************;
**** CHANGE CONTROL LOG (LATEST FIRST)                                          ****;
************************************************************************************;
****                                                                            ****;
**** 09NOV2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            v10: S2P column-name registration (business request             ****;
****              09NOV2026). Variables renamed back to production S2P names:   ****;
****                irr_calculated_nt_nb -> irr_calculated_new                  ****;
****                irr_calculated_ot_ob -> irr_calculated                      ****;
****                irr_difference_nt_nb -> irr_difference_new                  ****;
****                irr_difference_ot_ob -> irr_difference                      ****;
****                irr_income_nt_nb     -> irr_income_new                      ****;
****                irr_income_ot_ob     -> irr_income                          ****;
****              Column titles, column order and the OT/NB names unchanged.    ****;
****              No change to any calculation or to which rows are suppressed. ****;
****                                                                            ****;
**** 05NOV2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            v9: suppressed-records file back to its own mailbox (business   ****;
****              request 05NOV2026, SR-D1 reinstated, reverses the v8 shared   ****;
****              mailbox). supp_emstp_prim and supp_emstp_add restored.        ****;
****              supp_emstp_prim defaults to SID_Comet@msd.govt.nz (business   ****;
****              request 05NOV2026), supp_emstp_add to blank. A control-table  ****;
****              row overrides either. Blank mailbox -> WARNING, not sent.     ****;
****              Also not sent, with a WARNING, if supp_emstp_prim is the S2P  ****;
****              task mailbox (emstp_prim), so no row becomes a task.          ****;
****              File name stays housing_irr_suppressed_report.csv (v8).       ****;
****              v8 change-log line fixed (a semicolon ended the comment).     ****;
****                                                                            ****;
**** 03NOV2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            v8: v6 DEV run log follow-up (no change to IRR arithmetic):     ****;
****              A2 boarders_income RETAIN named sum_income_board_62 (typo     ****;
****                 from production, stopped by varinitchk=error). Removed.    ****;
****              C1 exception thresholds read once from THRSHLD_NOCOST /       ****;
****                 THRSHLD_COST into numeric macro variables, so income is    ****;
****                 compared with a number (no implicit conversion NOTE).      ****;
****              C2 MSDDET44 amountpaid_ (character) converted explicitly in   ****;
****                 merge_b_r. Values that are not numbers become missing and  ****;
****                 are counted as DQ (first 20 logged).                       ****;
****              B1 caseid length set to $50 before the merge_b_r MERGE.       ****;
****              B2 nap_date_var default effdt -> START_DATE (NA_PAYMENTS).    ****;
****                 Fallback kept: one WARNING: DQ line if NAP rows exist.     ****;
****              B3 S2P naming check: existing titles logged as one WARNING:   ****;
****                 DQ summary plus the first 20 names as NOTEs.               ****;
****              A1 (THRSHLD_* formats from hsg_initialise.sas) is handled by  ****;
****                 the test harness, not in this program.                     ****;
****              S2P dataset hsg_tenancy_income_change_s2p renamed             ****;
****                 hsg_ten_income_chg_s2p: STHP stages it as D<name><date>    ****;
****                 (6-digit date), max 32 characters (1 + 22 + 6 = 29).       ****;
****              Suppressed-records file: supp_out_file_name default now       ****;
****                 housing_irr_suppressed_report.csv (same .csv convention as ****;
****                 out_file_name). Both S2P emails now use the shared mail    ****;
****                 parameters emstp_prim / emstp_add, supp_emstp_prim and     ****;
****                 supp_emstp_add removed (supersedes SR-D1).                 ****;
****                                                                            ****;
**** 03NOV2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            SR-FR-01 suppressed records reported (no change to which tasks  ****;
****              are raised or to the S2P task feed):                          ****;
****              AGA-only rows held back from S2P are also written to the      ****;
****                suppression table with reason AGA. Table renamed            ****;
****                chk_threshold_suppressed -> chk_suppressed.                 ****;
****              Counts by reason logged, including AGA, and reconciled with   ****;
****                the rows held back from the S2P feed.                       ****;
****              New suppressed-records file emailed to its own mailbox        ****;
****                (supp_to_s2p, supp_out_file_name, supp_emstp_prim/add).     ****;
****              Macro headers to standards v1.2: Macro, Purpose, Parameters,  ****;
****                Output only, 80 characters. Rationale moved into the macro  ****;
****                bodies, and assert_tolerance_window given a header.         ****;
****                                                                            ****;
**** 01NOV2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            v5 review follow-up (no change to IRR arithmetic):              ****;
****              N3 SA history keeps every allowance start / rate change.      ****;
****              H1 JS-rate lookups checked, missing rates counted (DQ).       ****;
****              H2 threshold-suppressed rows kept in chk_threshold_suppressed ****;
****                 with the matching variant, counts logged (Threshold AC3).  ****;
****              H3 strict session options (strict_options, Y outside PROD).   ****;
****              M-1 macro headers. M-2 window, $44 minimum and S2P title      ****;
****                 length moved to control-table parameters (same defaults).  ****;
****              M-3 &syscc checked before history/S2P, end-of-job NOTE.       ****;
****                                                                            ****;
**** 30OCT2026  Rob Rangi      DMAID-15928 / DMAID-15938                        ****;
****            Release: AGA suppression + income threshold suppression.        ****;
****            Threshold: three estimated IRRs (NT/NB, OT/NB, OT/OB) with the  ****;
****              MFTC top-up on each, no task if any active difference is in   ****;
****              -1..+4. Old threshold rolls with the latest 1 April AGA date. ****;
****              OT/OB and the OLD income/JS columns retire on                 ****;
****              boarder_rule_cutoff (default 02MAR2027). OT/NB is permanent.  ****;
****            19.03/19.05/19.06 OLD IRR (new threshold, old boarder rule)     ****;
****              comparison removed by BA decision 30OCT2026, replaced above.  ****;
****            AGA: income-change event history since last IRR change (SRTE    ****;
****              CHGTP, CMS FTC on AGA date = AGA, all other sources incl.     ****;
****              SALS, SA, CIRP, NAP, CMS rental = non-AGA) plus pre-AGA JS    ****;
****              counterfactual. New column IRR Changes Due Solely to AGA.     ****;
****              Y rows kept in HSGDAY, held back from S2P (aga_rows_to_s2p).  ****;
****            Validation Check column retained (constant N) pending S2P/BA    ****;
****              sign-off to remove.                                           ****;
****                                                                            ****;
**** 06MAR2026  Sireesha B     DMAID-11675                                      ****;
****            Req 19.03-19.09: new IRR formula, boarder/renter income,        ****;
****            comparison and exclusion rules, rental-property income, NAP.    ****;
****                                                                            ****;
**** 28AUG2023  Peter Goose    DMAID-2656                                       ****;
****            Split Child Support output into Regular, Private and Partner.   ****;
****                                                                            ****;
**** 20JUN2023  Peter Goose    DMAID-1129                                       ****;
****            Modify income codes used in IRR calculations, add CSC.          ****;
****                                                                            ****;
**** 30NOV2022  S Chhima       DMAID-7569                                       ****;
****            Add new SWIFTT CIF income codes.                                ****;
****                                                                            ****;
**** 21MAR2022  Bia Dias       DMAID-2978                                       ****;
****            Remove ETHNC usage from CLINT.                                  ****;
****                                                                            ****;
**** 29MAR2021  G Frisby       SB-4871                                          ****;
****            Read of control table uses effective and expiry dates.          ****;
****                                                                            ****;
**** 23MAR2021  tfeki001       DMAID-2077                                       ****;
****            MFTC top-up compares to (&mftc_irr_threshold + irr_ftc).        ****;
****                                                                            ****;
**** Earlier changes (2018-2021) retained in source-control history.            ****;
****                                                                            ****;
************************************************************************************;
************************************************************************************;
**** SECTION 1: INITIALISE RUN PARAMETERS AND CONTROL SETTINGS                  ****;
**** - Logs scheduler-supplied run parameters                                   ****;
**** - Loads control table parameters and applies defaults                      ****;
**** - Validates all parameters before any mart data is read                    ****;
**** - Sets strict session options outside PROD                                 ****;
**** - Derives boarder rule flags and reporting period dates                    ****;
**** - Derives report view date from the tenancy mart                           ****;
**** - Logs all run parameters for audit                                        ****;
**** - Derives the milestone exclusion threshold date                           ****;
**** - Defines check, date and tax band helper macros                           ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Log scheduler-supplied run parameters.                                      ;
*   - ENV, ODATE and EXTDATE normally come from the scheduler.                ;
*-----------------------------------------------------------------------------;

%put NOTE: &=env;
%put NOTE: &=odate;
%put NOTE: &=extdate;

*-----------------------------------------------------------------------------;
* Load active run parameters from the control table.                          ;
*   - GLOBAL rows hold values shared across jobs.                             ;
*   - PROGNAME rows hold job-specific values.                                 ;
*   - Only rows effective on the extract date load.                           ;
*   - Values are macro-resolved, then stored as globals.                      ;
*   - Each loaded parameter is echoed to the log.                             ;
*-----------------------------------------------------------------------------;

%global minimum_wage mftc_irr_threshold milestone_expected_end_dt_value period
        sal_regex out_file_name emstp_prim emstp_add emstp_from
        sole_tenant_asset_threshold other_tenant_asset_threshold;

data _null_;
    set hsgday.control_table;
    where progname in ("%upcase(&progname.)", "GLOBAL")
      and not missing(parameter)
      and "&extdate."d between effective_date and expiry_date;

    put 'NOTE: ' parameter '= ' value description;
    call symputx(parameter, resolve(value), 'G');
run;

*-----------------------------------------------------------------------------;
* MACRO DEFAULT_PARAM                                                         ;
*   - Applies a default when the control table omits it.                      ;
*   - NAME: macro variable name (positional, required).                       ;
*   - VALUE: default value (positional, optional).                            ;
*   - Declares NAME global, assigns VALUE only when blank.                    ;
*   - Writes a NOTE to the log when applied.                                  ;
*-----------------------------------------------------------------------------;

%macro default_param(name, value);
    %global &name.;

    %if %length(%superq(&name.)) = 0 %then %do;
        %let &name. = &value.;
        %put NOTE: Parameter &name. not found in control table.;
        %put NOTE- Default applied: &value.;
    %end;
%mend default_param;

*-----------------------------------------------------------------------------;
* Derive defaults that depend on run date or environment.                     ;
*   - AGA_DEFAULT: latest 1 April on or before period end (FR-10).            ;
*   - STRICT_DEFAULT: Y in all environments except PROD (H3).                 ;
*   - Switch strict options on in DEV first.                                  ;
*-----------------------------------------------------------------------------;

data _null_;
    period_end_date = input("&odate.", yymmdd8.);
    aga_date = mdy(4, 1, year(period_end_date) - (month(period_end_date) < 4));

    call symputx('aga_default', put(aga_date, date9.), 'G');
    call symputx('strict_default', ifc(upcase("&env.") = 'PROD', 'N', 'Y'), 'G');
run;

*-----------------------------------------------------------------------------;
* AGA processing parameter defaults.                                          ;
*   - Applied only where the control table gave no value.                     ;
*   - AGA_EFFECTIVE_DATE defaults to the derived 1 April.                     ;
*   - NAP_DATE_VAR: NA_PAYMENTS effective date column (B2).                   ;
*-----------------------------------------------------------------------------;

%default_param(aga_effective_date, &aga_default.);
%default_param(boarder_rule_cutoff, 02MAR2027);
%default_param(aga_chgtp, '117' '118' '119' '120' '136' '142' '185' '194' '456');
%default_param(aga_income_scope, SINCE_LAST_IRR);
%default_param(aga_rows_to_s2p, N);
%default_param(nap_date_var, START_DATE);

*-----------------------------------------------------------------------------;
* Business rule thresholds, formerly v5 literals (M-2, standards §9.2).       ;
*   - Defaults are unchanged from v5.                                         ;
*   - IRR_TOLERANCE_LOWER/UPPER: dollar materiality window (Threshold §3).    ;
*   - IRR_MINIMUM: minimum non-zero estimated IRR (production rule).          ;
*   - MAX_S2P_LABEL_LENGTH: S2P titles must be shorter (FR-09).               ;
*   - STRICT_OPTIONS: defaults by environment (H3).                           ;
*-----------------------------------------------------------------------------;

%default_param(irr_tolerance_lower, -1);
%default_param(irr_tolerance_upper, 4);
%default_param(irr_minimum, 44);
%default_param(max_s2p_label_length, 120);
%default_param(strict_options, &strict_default.);

*-----------------------------------------------------------------------------;
* Suppressed-records file settings (SR-FR-01).                                ;
*   - Sent to its own mailbox, never the S2P inbox.                           ;
*   - Prevents suppressed rows from becoming S2P tasks.                       ;
*   - v9 reinstated separate mailbox after v8 shared it.                      ;
*   - Default mailbox set by business request 05NOV2026.                      ;
*   - A control-table row overrides the default, e.g. DEV.                    ;
*   - Blank or EMSTP_PRIM mailbox: file not sent, WARNING logged.             ;
*   - Rest of the run continues unaffected.                                   ;
*-----------------------------------------------------------------------------;

%default_param(supp_to_s2p, Y);
%default_param(supp_out_file_name, housing_irr_suppressed_report.csv);
%default_param(supp_emstp_prim, SID_Comet@msd.govt.nz);
%default_param(supp_emstp_add, );

*-----------------------------------------------------------------------------;
* MACRO CHECK_NUMERIC_MACRO                                                   ;
*   - Checks listed macro variables exist and are numeric.                    ;
*   - VARS: space-separated names (positional, required).                     ;
*   - Logs an ERROR for every failure, does not stop.                         ;
*   - Adds failures to the caller ERROR_COUNT local variable.                 ;
*   - Caller must declare and initialise ERROR_COUNT first.                   ;
*-----------------------------------------------------------------------------;

%macro check_numeric_macro(vars);
    %local i var_name;

    %do i = 1 %to %sysfunc(countw(&vars., %str( )));
        %let var_name = %scan(&vars., &i., %str( ));

        %if not %symexist(&var_name.) %then %do;
            %put ERROR: Required macro variable &var_name. was not created.;
            %let error_count = %eval(&error_count. + 1);
        %end;
        %else %if %length(%superq(&var_name.)) = 0 %then %do;
            %put ERROR: Macro variable &var_name. is blank.;
            %let error_count = %eval(&error_count. + 1);
        %end;
        %else %if %sysfunc(inputn(%superq(&var_name.), best32.)) = . %then %do;
            %put ERROR: Macro variable &var_name. is non-numeric.;
            %put ERROR- Current value=%superq(&var_name.);
            %let error_count = %eval(&error_count. + 1);
        %end;
    %end;
%mend check_numeric_macro;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_NUMERIC_MACRO                                                  ;
*   - Cancels the run if a listed macro variable is unusable.                 ;
*   - Fails when missing, blank or not numeric.                               ;
*   - VARS: space-separated names (positional, required).                     ;
*   - Positional to match all existing calls (§13.2, v4 N1).                  ;
*   - Reports every failing variable before cancelling the run.               ;
*-----------------------------------------------------------------------------;

%macro assert_numeric_macro(vars);
    %local error_count;
    %let error_count = 0;

    %check_numeric_macro(&vars.);

    %if &error_count. > 0 %then %do;
        %put ERROR: [assert_numeric_macro] &error_count. check(s) failed - stopping.;
        %abort cancel;
    %end;
%mend assert_numeric_macro;

*-----------------------------------------------------------------------------;
* MACRO CHECK_YN                                                              ;
*   - Checks a switch macro variable holds Y or N.                            ;
*   - NAME: macro variable name (positional, required).                       ;
*   - Adds failures to the caller ERROR_COUNT local variable.                 ;
*-----------------------------------------------------------------------------;

%macro check_yn(name);
    %if %qupcase(%superq(&name.)) ne Y
        and %qupcase(%superq(&name.)) ne N %then %do;
        %put ERROR: [check_yn] &name. must be Y or N.;
        %put ERROR- [check_yn] Value found: %superq(&name.);
        %let error_count = %eval(&error_count. + 1);
    %end;
%mend check_yn;

*-----------------------------------------------------------------------------;
* MACRO VALIDATE_PARAMETERS                                                   ;
*   - Runs every run parameter check, then cancels if any failed.             ;
*   - AGA code list and income scope (AGA FR-01, TC-A15).                     ;
*   - STRICT_OPTIONS and SUPP_TO_S2P switches must be Y or N.                 ;
*   - Numeric thresholds, including both asset thresholds.                    ;
*   - Materiality window must not be reversed.                                ;
*   - No parameters. Reads the global macro variables above.                  ;
*-----------------------------------------------------------------------------;

%macro validate_parameters();
    %local error_count;
    %let error_count = 0;

    %*------------------------------------------------------------------------;
    %* Empty AGA code list marks every SRTE row non-AGA.                      ;
    %*   - That silently suppresses nothing, so the run stops.                ;
    %*------------------------------------------------------------------------;

    %if %length(%superq(aga_chgtp)) = 0 %then %do;
        %put ERROR: [validate_parameters] aga_chgtp (AGA codes for SRTE.CHGTP);
        %put ERROR- [validate_parameters] is empty.;
        %let error_count = %eval(&error_count. + 1);
    %end;

    %if %qupcase(%superq(aga_income_scope)) ne SINCE_LAST_IRR
        and %qupcase(%superq(aga_income_scope)) ne LAST_EVENT %then %do;
        %put ERROR: [validate_parameters] aga_income_scope must be;
        %put ERROR- [validate_parameters] SINCE_LAST_IRR or LAST_EVENT.;
        %put ERROR- [validate_parameters] Value found: %superq(aga_income_scope);
        %let error_count = %eval(&error_count. + 1);
    %end;

    %check_yn(strict_options);
    %check_yn(supp_to_s2p);

    %check_numeric_macro(
        minimum_wage mftc_irr_threshold milestone_expected_end_dt_value period
        irr_tolerance_lower irr_tolerance_upper irr_minimum max_s2p_label_length
        sole_tenant_asset_threshold other_tenant_asset_threshold
    );

    %*------------------------------------------------------------------------;
    %* A reversed materiality window would suppress nothing.                  ;
    %*   - Checked only when all earlier checks passed.                       ;
    %*   - Guarantees both bounds are numeric before comparing.               ;
    %*------------------------------------------------------------------------;

    %if &error_count. = 0 %then %do;
        %if %sysevalf(&irr_tolerance_lower. > &irr_tolerance_upper.) %then %do;
            %put ERROR: [validate_parameters] Materiality window is reversed.;
            %put ERROR- [validate_parameters] &=irr_tolerance_lower;
            %put ERROR- [validate_parameters] &=irr_tolerance_upper;
            %let error_count = %eval(&error_count. + 1);
        %end;
    %end;

    %if &error_count. > 0 %then %do;
        %put ERROR: [validate_parameters] &error_count. check(s) failed - stopping.;
        %abort cancel;
    %end;

    %put NOTE: [validate_parameters] All run parameters are valid.;
%mend validate_parameters;

%validate_parameters();

*-----------------------------------------------------------------------------;
* MACRO SET_SESSION_OPTIONS                                                   ;
*   - Strict options make data errors stop the step (§14.1).                  ;
*   - STRICT=Y: turns strict session options on.                              ;
*   - STRICT=N: leaves site default options unchanged.                        ;
*   - Use N in PROD until the DEV run is clean.                               ;
*   - Writes a NOTE stating which mode applied.                               ;
*-----------------------------------------------------------------------------;

%macro set_session_options(strict=);
    %*------------------------------------------------------------------------;
    %* MERGENOBY, DKRICOND, DKROCOND and VARINITCHK set to ERROR.             ;
    %*   - MERGE without BY stops the step.                                   ;
    %*   - KEEP, DROP or RENAME of missing variable stops it.                 ;
    %*   - Misspelt, uninitialised variable stops the step.                   ;
    %*------------------------------------------------------------------------;

    %if %upcase(&strict.) = Y %then %do;
        options mergenoby=error dkricond=error dkrocond=error
                varinitchk=error msglevel=i fmterr;
        %put NOTE: [set_session_options] Strict session options ON.;
    %end;
    %else %do;
        %put NOTE: [set_session_options] Strict session options OFF.;
        %put NOTE- [set_session_options] strict_options=N.;
    %end;
%mend set_session_options;

*-----------------------------------------------------------------------------;
* STD-EXCEPTION (§14.1, options at top of program).                           ;
*   - The strict switch comes from the control table.                         ;
*   - Options are therefore set after the control-table read.                 ;
*   - Still set before any tenancy mart data is read.                         ;
*-----------------------------------------------------------------------------;

%set_session_options(strict=&strict_options.);

*-----------------------------------------------------------------------------;
* Derive reporting period boundaries and boarder rule flags.                  ;
*   - END_PERIOD: the order date ODATE.                                       ;
*   - START_PERIOD: first day of the PERIOD-day window.                       ;
*   - Both stored as DATE9. global macro variables.                           ;
*   - OB_ACTIVE: OT/OB old boarder rule, before cutoff only (FR-07).          ;
*   - OT_ACTIVE: OT/NB old threshold, new boarder rule, permanent.            ;
*-----------------------------------------------------------------------------;

data _null_;
    period_end_date = input("&odate.", yymmdd8.);
    period_start_date = period_end_date - (&period. - 1);
    ob_active = (period_end_date < "&boarder_rule_cutoff."d);

    call symputx('end_period', put(period_end_date, date9.), 'G');
    call symputx('start_period', put(period_start_date, date9.), 'G');
    call symputx('ob_active', ob_active, 'G');
run;

%let ot_active = 1;

%put NOTE: &=start_period &=end_period;

*-----------------------------------------------------------------------------;
* Derive report view date from the tenancy mart.                              ;
*   - Read after validation so bad parameters fail first.                     ;
*   - Reads first row of HSGMART.TENANCY_CASE_DAILY only.                     ;
*   - Stores DATA_EXTRACTED_DATE in global macro VIEW_DATE.                   ;
*   - Value formatted as DATE9. for date literal use.                         ;
*   - Normally equals the reporting period end date.                          ;
*   - Reruns may be later, capturing backdated evidence.                      ;
*-----------------------------------------------------------------------------;

data _null_;
    set hsgmart.tenancy_case_daily (obs=1 keep=data_extracted_date);
    call symputx('view_date', put(data_extracted_date, date9.), 'G');
run;

%put NOTE: &=view_date;

*-----------------------------------------------------------------------------;
* MACRO LOG_PARAMETERS                                                        ;
*   - Writes every run parameter to the log (§9.2).                           ;
*   - Supports audit of each run. No parameters.                              ;
*   - Writes NOTE lines only.                                                 ;
*-----------------------------------------------------------------------------;

%macro log_parameters();
    %put =========================================;
    %put REPORT PARAMETERS;
    %put =========================================;
    %put NOTE: &=minimum_wage;
    %put NOTE: &=mftc_irr_threshold;
    %put NOTE: &=milestone_expected_end_dt_value;
    %put NOTE: &=period;
    %put NOTE: &=sole_tenant_asset_threshold;
    %put NOTE: &=other_tenant_asset_threshold;
    %put NOTE: Report will be emailed to: &emstp_prim. %superq(emstp_add);
    %put NOTE: Report will be emailed from: &emstp_from.;
    %put NOTE: Regular expression to remove SAL CMS Evidence: %superq(sal_regex);
    %put NOTE: &=out_file_name;
    %put NOTE: &=aga_effective_date;
    %put NOTE: &=boarder_rule_cutoff;
    %put NOTE: &=ob_active;
    %put NOTE: &=ot_active;
    %put NOTE: aga_chgtp=%superq(aga_chgtp);
    %put NOTE: &=aga_income_scope;
    %put NOTE: &=aga_rows_to_s2p;
    %put NOTE: &=nap_date_var;
    %put NOTE: &=irr_tolerance_lower;
    %put NOTE: &=irr_tolerance_upper;
    %put NOTE: &=irr_minimum;
    %put NOTE: &=max_s2p_label_length;
    %put NOTE: &=strict_options;
    %put NOTE: &=supp_to_s2p;
    %put NOTE: &=supp_out_file_name;
    %put NOTE: supp_emstp_prim=%superq(supp_emstp_prim);
    %put NOTE: supp_emstp_add=%superq(supp_emstp_add);
    %put =========================================;
%mend log_parameters;

%log_parameters();

*-----------------------------------------------------------------------------;
* Derive milestone exclusion threshold date.                                  ;
*   - NEXT_N_DAYS: VIEW_DATE plus MILESTONE_EXPECTED_END_DT_VALUE days.       ;
*   - Milestones expected to end within this window are excluded.             ;
*-----------------------------------------------------------------------------;

%let next_n_days = %sysfunc(intnx(day, "&view_date."d,
                       &milestone_expected_end_dt_value.), date9.);

%put NOTE: Milestone exclusion threshold date=&next_n_days.;

*-----------------------------------------------------------------------------;
* MACRO GET_VAR_ATTRS                                                         ;
*   - Looks up a variable position and format on a dataset.                   ;
*   - DS: dataset name (positional, required).                                ;
*   - VAR: variable name (positional, required).                              ;
*   - VNUM_OUT: caller variable receiving position, 0 if absent.              ;
*   - FMT_OUT: caller variable receiving uppercase format, else blank.        ;
*   - Generates no text, so safe inside function-style macros.                ;
*-----------------------------------------------------------------------------;

%macro get_var_attrs(ds, var, vnum_out, fmt_out);
    %local dsid rc;
    %let &vnum_out. = 0;
    %let &fmt_out. =;
    %let dsid = %sysfunc(open(&ds.));

    %if &dsid. > 0 %then %do;
        %let &vnum_out. = %sysfunc(varnum(&dsid., &var.));
        %if &&&vnum_out. > 0 %then
            %let &fmt_out. = %upcase(%sysfunc(varfmt(&dsid., &&&vnum_out.)));
        %let rc = %sysfunc(close(&dsid.));
    %end;
%mend get_var_attrs;

*-----------------------------------------------------------------------------;
* MACRO DATE_EXPR                                                             ;
*   - Returns expression giving a SAS date from date or datetime.             ;
*   - DS: dataset holding the variable (positional, required).                ;
*   - VAR: variable name (positional, required, v4 N1).                       ;
*   - Output example: datepart(changed_date), for assignment right side.      ;
*   - Writes a WARNING when the variable has no format.                       ;
*-----------------------------------------------------------------------------;

%macro date_expr(ds, var);
    %*------------------------------------------------------------------------;
    %* Type decided once per table from variable format (M1).                 ;
    %*   - FMTINFO category DATETIME uses DATEPART.                           ;
    %*   - Any other format returns the variable unchanged.                   ;
    %*   - No format: value-range fallback, WARNING requests the DDL.         ;
    %*------------------------------------------------------------------------;

    %local vnum fmt fmt_name fmt_category;
    %let fmt_category =;
    %get_var_attrs(&ds., &var., vnum, fmt);

    %if %length(&fmt.) > 0 %then %do;
        %let fmt_name = %sysfunc(prxchange(s/[0-9.]+$//, 1, &fmt.));
        %let fmt_category = %upcase(%sysfunc(fmtinfo(&fmt_name., cat)));
    %end;

    %if &fmt_category. = DATETIME %then datepart(&var.);
    %else %if %length(&fmt.) > 0 %then &var.;
    %else %do;
        %put WARNING: [date_expr] &ds..&var. has no format.;
        %put WARNING- [date_expr] Date or datetime decided by value range.;
        %put WARNING- [date_expr] Confirm the DDL for &ds..&var..;
        ifn(&var. > 1e7, datepart(&var.), &var.)
    %end;
%mend date_expr;

*-----------------------------------------------------------------------------;
* MACRO VAR_EXISTS                                                            ;
*   - Returns 1 if variable exists on dataset, else 0.                        ;
*   - DS: dataset name (positional, required).                                ;
*   - VAR: variable name (positional, required).                              ;
*   - Output is text, for use in macro IF conditions.                         ;
*-----------------------------------------------------------------------------;

%macro var_exists(ds, var);
    %local vnum fmt;
    %get_var_attrs(&ds., &var., vnum, fmt);
    %eval(&vnum. > 0)
%mend var_exists;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_ROW_COUNT                                                      ;
*   - Checks a dataset row count without reading the data.                    ;
*   - DS: dataset name (required).                                            ;
*   - LABEL: name used in log messages (required).                            ;
*   - MIN: fewest rows allowed, default 1. Fewer cancels run.                 ;
*   - MAX: most rows expected, optional. More writes a WARNING.               ;
*-----------------------------------------------------------------------------;

%macro assert_row_count(ds=, label=, min=1, max=);
    %local dsid nobs rc;
    %let nobs = 0;
    %let dsid = %sysfunc(open(&ds.));

    %if &dsid. > 0 %then %do;
        %let nobs = %sysfunc(attrn(&dsid., nlobs));
        %let rc = %sysfunc(close(&dsid.));
    %end;

    %if &nobs. < &min. %then %do;
        %put ERROR: [assert_row_count] &label. has &nobs. row(s), minimum &min..;
        %put ERROR- [assert_row_count] Check the source data for &ds..;
        %abort cancel;
    %end;

    %if %length(&max.) > 0 %then %do;
        %if &nobs. > &max. %then %do;
            %put WARNING: [assert_row_count] &label. has &nobs. row(s), expected &max..;
        %end;
    %end;

    %put NOTE: [assert_row_count] &label. has &nobs. row(s).;
%mend assert_row_count;

*-----------------------------------------------------------------------------;
* MACRO TAX_BAND_STATEMENTS                                                   ;
*   - Generates FCMP statements that tax GROSS band by band.                  ;
*   - Reads TAX_BAND_COUNT, TAX_BAND_FLOOR_n and TAX_BAND_RATE_n.             ;
*   - Bands must be ordered from the highest floor down.                      ;
*   - Band rates are fixed as constants, so no lookups.                       ;
*-----------------------------------------------------------------------------;

%macro tax_band_statements();
    %local i;

    %do i = 1 %to &tax_band_count.;
        if gross > &&tax_band_floor_&i. then do;
            net = net + (1 - &&tax_band_rate_&i.) * (gross - &&tax_band_floor_&i.);
            gross = &&tax_band_floor_&i.;
        end;
    %end;
%mend tax_band_statements;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_JS_RATE_CODES                                                  ;
*   - Cancels the run unless all five household types have rates.             ;
*   - FMT_DATA: CNTLIN dataset the format was built from.                     ;
*   - LABEL: name used in log messages.                                       ;
*   - Writes a NOTE on success, an ERROR on failure.                          ;
*-----------------------------------------------------------------------------;

%macro assert_js_rate_codes(fmt_data=, label=);
    %*------------------------------------------------------------------------;
    %* Missing SRTET 003 to 008 rows go unnoticed (v5 H1).                    ;
    %*   - For example, rows not loaded for a new AGA year.                   ;
    %*   - JS minimum IRR is dropped for that household type.                 ;
    %*   - The pre-AGA counterfactual becomes 0.                              ;
    %*------------------------------------------------------------------------;

    %local n_codes;

    proc sql noprint;
        select count(distinct start)
            into :n_codes trimmed
            from &fmt_data.
            where start in ('HHTYPE1' 'HHTYPE2' 'HHTYPE3' 'HHTYPE4' 'HHTYPE5')
              and not missing(label)
              and strip(label) ne '.';
    quit;

    %if &n_codes. ne 5 %then %do;
        %put ERROR: [assert_js_rate_codes] &label. format has &n_codes. of 5;
        %put ERROR- [assert_js_rate_codes] household types.;
        %put ERROR- [assert_js_rate_codes] Check SRTET 003 004 005 007 008 in &fmt_data..;
        %abort cancel;
    %end;

    %put NOTE: [assert_js_rate_codes] &label. format holds all 5 household types.;
%mend assert_js_rate_codes;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_OLD_BELOW_NEW                                                  ;
*   - Cancels the run unless old thresholds are below current.                ;
*   - Traceability: Threshold FR-10, TC-17.                                   ;
*   - No parameters. Reads current and old tenant thresholds.                 ;
*   - Writes an ERROR to the log on failure.                                  ;
*-----------------------------------------------------------------------------;

%macro assert_old_below_new();
    %*------------------------------------------------------------------------;
    %* Missing new AGA year SRTET rows make old equal new.                    ;
    %*   - The run then stops.                                                ;
    %*   - Runbook F11: check the SRTET load before 1 April.                  ;
    %*------------------------------------------------------------------------;

    %if %sysevalf(&sole_tenant_old. >= &sole_tenant.)
        or %sysevalf(&other_tenant_old. >= &other_tenant.) %then %do;
        %put ERROR: [assert_old_below_new] Pre-AGA threshold is not lower;
        %put ERROR- [assert_old_below_new] than the current one.;
        %put ERROR- [assert_old_below_new] sole &sole_tenant_old. vs &sole_tenant.,;
        %put ERROR- [assert_old_below_new] other &other_tenant_old. vs &other_tenant..;
        %put ERROR- [assert_old_below_new] Check SRTET 046, 051 at &aga_effective_date..;
        %abort cancel;
    %end;
%mend assert_old_below_new;

************************************************************************************;
**** SECTION 2(A): TAX RATES                                                    ****;
**** - Loads Code G tax bands in effect at period end                           ****;
**** - Cancels the run if no tax bands are found                                ****;
**** - Defines TAX_M_WEEK net pay function, used in Section 5                   ****;
**** - Derives secondary tax rate TAX_RATE_S                                    ****;
**** - Derives net weekly pay for minimum wage earners                          ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Select Code G tax bands in effect at period end.                            ;
*   - Sorted from the highest barrier down.                                   ;
*   - Keeps only the barrier and rate columns.                                ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.tax out=tax_rates_now (keep=barrier taxrate);
    where %extswf(&view_date.)
      and taxstdt le "&end_period."d
      and (taxenddt is null or taxenddt gt "&end_period."d)
      and taxcde = 'G';
    by descending barrier;
run;

%assert_row_count(ds=tax_rates_now, label=Code G tax bands);

*-----------------------------------------------------------------------------;
* Load tax bands into macro variables for TAX_M_WEEK.                         ;
*   - TAX_BAND_FLOOR_n: band lower barrier, highest band first.               ;
*   - TAX_BAND_RATE_n: tax rate applied within that band.                     ;
*   - BEST32. keeps full precision of both values.                            ;
*-----------------------------------------------------------------------------;

proc sql noprint;
    select strip(put(barrier, best32.)), strip(put(taxrate, best32.))
        into :tax_band_floor_1-, :tax_band_rate_1-
        from tax_rates_now
        order by barrier desc;
quit;

%let tax_band_count = &sqlobs.;

%put NOTE: &=tax_band_count;

*-----------------------------------------------------------------------------;
* Define the TAX_M_WEEK function in WORK.FUNCS.                               ;
*   - Returns weekly net pay for a weekly gross AMOUNT.                       ;
*   - Applies each band rate, working down from the top.                      ;
*   - Band values are compiled in as constants.                               ;
*   - CMPLIB is appended to, keeping any site setting.                        ;
*-----------------------------------------------------------------------------;

options append=(cmplib=work.funcs);

proc fcmp outlib=work.funcs.taxmweek;
    function tax_M_week(amount);
        gross = amount;
        net = 0;

        %tax_band_statements();

        return(net);
    endsub;
run;

*-----------------------------------------------------------------------------;
* Derive the secondary tax rate TAX_RATE_S.                                   ;
*   - Tax code S rate converted from percent to decimal.                      ;
*   - Last row is used, WARNING when more than one.                           ;
*-----------------------------------------------------------------------------;

data _null_;
    set swffull.tax_code_mapping end=eof;
    where %extswfnm(&view_date.) and tax_code = 'S';

    if eof then do;
        call symputx('tax_rate_s', put(tax_rate / 100, 7.3), 'G');

        if _n_ > 1 then
            put 'WARNING: [tax_rate_s] ' _n_ 'tax code S rows, last row used.';
    end;
run;

%assert_numeric_macro(tax_rate_s);

%put NOTE: &=tax_rate_s;

*-----------------------------------------------------------------------------;
* Derive weekly net pay for minimum wage earners.                             ;
*   - MIN_WAGE_20_NET: net pay for 20 hours.                                  ;
*   - MIN_WAGE_30_NET: net pay for 30 hours.                                  ;
*-----------------------------------------------------------------------------;

data _null_;
    min_wage_20_net = tax_M_week(20 * &minimum_wage.);
    min_wage_30_net = tax_M_week(30 * &minimum_wage.);

    call symputx('min_wage_20_net', put(min_wage_20_net, 10.2), 'G');
    call symputx('min_wage_30_net', put(min_wage_30_net, 10.2), 'G');
run;

%put NOTE: &=min_wage_20_net &=min_wage_30_net;

************************************************************************************;
**** SECTION 2(B): FAMILY TAX CREDIT (FTC) RATE PARAMETERS                      ****;
**** - Current FTC rates in effect at period end                                ****;
**** - Pre-AGA rates: latest before the AGA effective date                      ****;
**** - Pre-AGA rates are the AGA FR-04 counterfactual                           ****;
**** - Cancels the run if any FTC rate is missing                               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Sort FTC rates effective on or before period end.                           ;
*   - Keeps only the date and rate columns.                                   ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.fsrtt out=fsrtt (keep=effectdt firch0015 subch0012);
    where %extswfnm(&view_date.) and effectdt <= "&end_period."d;
    by effectdt;
run;

*-----------------------------------------------------------------------------;
* Derive current and pre-AGA FTC rates in one pass.                           ;
*   - Current: latest effective record.                                       ;
*   - Pre-AGA: latest record before AGA effective date.                       ;
*   - Pre-AGA values are only set when such a record exists.                  ;
*-----------------------------------------------------------------------------;

data _null_;
    set fsrtt end=eof;
    retain pre_aga_found 0 pre_aga_first_0_15 pre_aga_second_0_12 .;

    if effectdt < "&aga_effective_date."d then do;
        pre_aga_found = 1;
        pre_aga_first_0_15 = firch0015;
        pre_aga_second_0_12 = subch0012;
    end;

    if eof then do;
        call symputx('ftc_first_0_15', put(firch0015, 7.2), 'G');
        call symputx('ftc_second_0_12', put(subch0012, 7.2), 'G');

        if pre_aga_found then do;
            call symputx('ftc_first_0_15_pre', put(pre_aga_first_0_15, 7.2), 'G');
            call symputx('ftc_second_0_12_pre', put(pre_aga_second_0_12, 7.2), 'G');
        end;
    end;
run;

%assert_numeric_macro(
    ftc_first_0_15 ftc_second_0_12 ftc_first_0_15_pre ftc_second_0_12_pre
);

%put NOTE: Current FTC First Child Rate (0-15)=&ftc_first_0_15.;
%put NOTE: Current FTC Second Child Rate (0-12)=&ftc_second_0_12.;
%put NOTE: Pre-AGA FTC First Child Rate (0-15)=&ftc_first_0_15_pre.;
%put NOTE: Pre-AGA FTC Second Child Rate (0-12)=&ftc_second_0_12_pre.;

************************************************************************************;
**** SECTION 2(C): HOUSEHOLD-TYPE RATE PARAMETERS                               ****;
**** - Rate codes 003, 004: single under 25, 25 plus                            ****;
**** - Rate codes 005, 007, 008: sole parent, couples                           ****;
**** - Rate codes 046, 051: other and sole tenant thresholds                    ****;
**** - Builds current and pre-AGA JS rate formats                               ****;
**** - Sets current and pre-AGA tenant threshold macro variables                ****;
**** - Old thresholds chosen by rate effective date (FR-10)                     ****;
**** - Cancels the run if rates are missing or inconsistent                     ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Sort SRTET rates effective on or before period end.                         ;
*   - Keeps only the columns used below and in Section 4(C).                  ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.srtet
          out=srtet_exmp (keep=srtecde reffecdt ratepw ratedec2 abrate);
    where %extswf(&view_date.) and reffecdt <= "&end_period."d;
    by srtecde reffecdt;
run;

*-----------------------------------------------------------------------------;
* Derive all household-type rate outputs in one pass.                         ;
*   - SRTET_FULL_RATE: latest record per code, used in Section 4(C).          ;
*   - Pre-AGA values: latest record before the AGA date.                      ;
*   - 051 sets SOLE_TENANT and SOLE_TENANT_OLD.                               ;
*   - 046 sets OTHER_TENANT and OTHER_TENANT_OLD.                             ;
*   - 003 maps to HHTYPE3: single under 25.                                   ;
*   - 004 maps to HHTYPE4: single 25 and over.                                ;
*   - 005 maps to HHTYPE5: sole parent.                                       ;
*   - 007 maps to HHTYPE2: couple with no children.                           ;
*   - 008 maps to HHTYPE1: couple with children.                              ;
*   - Writes current and pre-AGA JS rate CNTLIN datasets.                     ;
*-----------------------------------------------------------------------------;

data srtet_full_rate (keep=srtecde reffecdt ratepw ratedec2 abrate)
     current_js_rate_fmt (keep=fmtname type start label)
     pre_aga_js_fmt (keep=fmtname type start label);
    set srtet_exmp;
    by srtecde reffecdt;
    length fmtname $32 type $1 start $8 label $32;
    retain pre_aga_found pre_aga_ratepw pre_aga_abrate;

    if first.srtecde then do;
        pre_aga_found = 0;
        call missing(pre_aga_ratepw, pre_aga_abrate);
    end;

    if reffecdt < "&aga_effective_date."d then do;
        pre_aga_found = 1;
        pre_aga_ratepw = ratepw;
        pre_aga_abrate = abrate;
    end;

    if last.srtecde then do;
        output srtet_full_rate;

        select (srtecde);
            when ('051') do;
                call symputx('sole_tenant', put(abrate, 9.2), 'G');
                if pre_aga_found then
                    call symputx('sole_tenant_old', put(pre_aga_abrate, 9.2), 'G');
            end;
            when ('046') do;
                call symputx('other_tenant', put(abrate, 9.2), 'G');
                if pre_aga_found then
                    call symputx('other_tenant_old', put(pre_aga_abrate, 9.2), 'G');
            end;
            when ('003', '004', '005', '007', '008') do;
                select (srtecde);
                    when ('003') start = 'HHTYPE3';
                    when ('004') start = 'HHTYPE4';
                    when ('005') start = 'HHTYPE5';
                    when ('007') start = 'HHTYPE2';
                    when ('008') start = 'HHTYPE1';
                    otherwise;
                end;

                type = 'C';
                fmtname = 'household_type_to_js_rate';
                label = strip(put(ratepw, best32.));
                output current_js_rate_fmt;

                if pre_aga_found then do;
                    fmtname = 'hh_type_to_js_rate_pre';
                    label = strip(put(pre_aga_ratepw, best32.));
                    output pre_aga_js_fmt;
                end;
            end;
            otherwise;
        end;
    end;
run;

proc format cntlin=current_js_rate_fmt;
run;

proc format cntlin=pre_aga_js_fmt;
run;

%assert_js_rate_codes(fmt_data=current_js_rate_fmt, label=Current JS rate);
%assert_js_rate_codes(fmt_data=pre_aga_js_fmt, label=Pre-AGA JS rate);

%assert_numeric_macro(sole_tenant other_tenant sole_tenant_old other_tenant_old);

%assert_old_below_new();

%put NOTE: Current Sole Tenant Threshold=&sole_tenant.;
%put NOTE: Previous Sole Tenant Threshold=&sole_tenant_old.;
%put NOTE: Current Other Tenant Threshold=&other_tenant.;
%put NOTE: Previous Other Tenant Threshold=&other_tenant_old.;

************************************************************************************;
**** SECTION 3(A): HOUSEHOLD SPECIFIC CLIENT COHORTS                            ****;
**** - Selects tenancy and waitlist cases due this period                       ****;
**** - Excludes waitlist cases whose primary SWN is a tenant                    ****;
**** - Extracts applicant, partner, occupant, child, signatory participants     ****;
**** - Flags each primary SWN as Tenant, Waitlist or Both                       ****;
**** - Builds case, participant and SWN lookup formats                          ****;
**** - Lists extra household units with additional occupants                    ****;
**** - Lists non-UCB children for later FTC rules                               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Tenancy cohort.                                                             ;
*   - Tenancy start falls on a PERIOD-day cycle at period end.                ;
*   - Tenancy started on or before the period start.                          ;
*   - Current IRR is below market rent, or rent missing.                      ;
*-----------------------------------------------------------------------------;

proc sort data=hsgmart.tenancy_case_daily
          out=tenancy_case (keep=caseid num_of_children age_youngest
                                 householdtype incomerelatedrent)
          nodupkey;
    where mod("&end_period."d - pre_transfer_tenancystartdate, &period.) = 0
      and pre_transfer_tenancystartdate le "&start_period."d
      and (incomerelatedrent < marketrent or marketrent = .);
    by caseid;
run;

%use_fmt(tenancy_case, caseid, tenancy_case);

*-----------------------------------------------------------------------------;
* Waitlist cohort.                                                            ;
*   - Excludes cases whose primary SWN is a tenancy primary SWN.              ;
*   - Active waitlist entries only (MSDHWLES1).                               ;
*   - Same period cycle and rent rules as tenancy cohort.                     ;
*-----------------------------------------------------------------------------;

%use_fmt(hsgmart.tenancy_case_daily, swn, tenancy_swn);

proc sort data=hsgmart.register_case_daily
          out=waitlist_case (keep=caseid num_of_children age_youngest
                                  householdtype incomerelatedrent)
          nodupkey;
    where put(swn, tenancy_swn.) ne "Y"
      and msd_hsn_waitlist_entry_status = "MSDHWLES1"
      and mod("&end_period."d - waitlist_startdate, &period.) = 0
      and waitlist_startdate le "&start_period."d
      and (incomerelatedrent < marketrent or marketrent = .);
    by caseid;
run;

%use_fmt(waitlist_case, caseid, waitlist_case);

*-----------------------------------------------------------------------------;
* Case participants for both cohorts.                                         ;
*   - Applicant, partner, additional occupant, child and signatory.           ;
*   - Application roles MSDAPROLE1 to MSDAPROLE5.                             ;
*-----------------------------------------------------------------------------;

proc sort data=hsgmart.tenancy_caseparticipants_daily
          out=tenancy_caseparticipant (keep=caseid primary_swn caseparticipantroleid
                                            swn applicationrole role_householdunit
                                            serv srvst pnswn totaldaysincare
                                            outofweeks typeofpaymentortypeofchild age)
          nodupkey;
    where put(caseid, $tenancy_case.) = "Y"
      and applicationrole in ("MSDAPROLE1" "MSDAPROLE2" "MSDAPROLE3"
                              "MSDAPROLE4" "MSDAPROLE5");
    by caseid caseparticipantroleid;
run;

proc sort data=hsgmart.register_caseparticipants_daily
          out=waitlist_caseparticipant (keep=caseid primary_swn caseparticipantroleid
                                             swn applicationrole role_householdunit
                                             serv srvst pnswn totaldaysincare
                                             outofweeks typeofpaymentortypeofchild age)
          nodupkey;
    where put(caseid, $waitlist_case.) = "Y"
      and applicationrole in ("MSDAPROLE1" "MSDAPROLE2" "MSDAPROLE3"
                              "MSDAPROLE4" "MSDAPROLE5");
    by caseid caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* Flag each primary SWN as Tenant, Waitlist or Both.                          ;
*   - WAITLIST_SWN format holds active waitlist primary SWNs.                 ;
*-----------------------------------------------------------------------------;

%use_fmt(hsgmart.register_case_daily(where=(msd_hsn_waitlist_entry_status = "MSDHWLES1")),
         swn, waitlist_swn);

data all_caseparts_with_aprole;
    length caseid caseparticipantroleid $50;
    set tenancy_caseparticipant waitlist_caseparticipant;
    format primary_swn_type $8.;

    if put(primary_swn, waitlist_swn.) = "Y"
       and put(primary_swn, tenancy_swn.) = "Y" then primary_swn_type = "Both";
    else if put(primary_swn, tenancy_swn.) = "Y" then primary_swn_type = "Tenant";
    else if put(primary_swn, waitlist_swn.) = "Y" then primary_swn_type = "Waitlist";
run;

*-----------------------------------------------------------------------------;
* Exclude additional occupants and children.                                  ;
*   - Builds case, participant and SWN lookup formats.                        ;
*-----------------------------------------------------------------------------;

data all_caseparticipant;
    set all_caseparts_with_aprole;
    where applicationrole not in ("MSDAPROLE3" "MSDAPROLE4");
run;

%use_fmt(all_caseparticipant, caseid, all_case);
%use_fmt(all_caseparticipant, caseparticipantroleid, all_caseparticipant);
%use_fmt(all_caseparticipant, swn, all_swn);

*-----------------------------------------------------------------------------;
* Household units above HHUNIT1 with an additional occupant.                  ;
*   - One row per case and household unit.                                    ;
*-----------------------------------------------------------------------------;

proc sort data=all_caseparts_with_aprole
          out=additional_occupants (keep=caseid role_householdunit);
    where applicationrole = "MSDAPROLE3" and role_householdunit ne "HHUNIT1";
    by caseid role_householdunit;
run;

data additional_householdunit;
    set additional_occupants;
    by caseid role_householdunit;

    if first.role_householdunit;
run;

*-----------------------------------------------------------------------------;
* Non-UCB children in the cohort.                                             ;
*   - Child role MSDAPROLE4, excluding payment type TPCH02.                   ;
*   - DISTINCT removes duplicates from stacking both cohorts.                 ;
*   - Ordered by case and household unit for later steps.                     ;
*-----------------------------------------------------------------------------;

proc sql;
    create table caseparticipant_child as
        select distinct caseid,
                        applicationrole,
                        totaldaysincare,
                        outofweeks,
                        typeofpaymentortypeofchild,
                        role_householdunit,
                        age
            from all_caseparts_with_aprole
            where put(caseid, $all_case.) = 'Y'
              and applicationrole in ("MSDAPROLE4")
              and upcase(typeofpaymentortypeofchild) ne "TPCH02"
            order by caseid, role_householdunit;
quit;

************************************************************************************;
**** SECTION 3(B): FAMILY TAX CREDIT RATES BY HOUSEHOLD CUSTODY TYPE            ****;
**** - Classifies each child as full or shared custody                          ****;
**** - Full custody: in care at least 5 days weekly                             ****;
**** - Shared custody: more than 2, under 5 days weekly                         ****;
**** - Assigns each case one of four FTC scenarios                              ****;
**** - FTC_RATES: current and pre-AGA weekly FTC entitlement                    ****;
**** - Pre-AGA rate FTC_RATE_PRE supports AGA FR-04                             ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Classify custody type from weekly days in care.                             ;
*   - Children in care 2 days or fewer weekly are dropped.                    ;
*   - DIVIDE avoids division-by-zero notes when OUTOFWEEKS is 0.              ;
*   - Input is already in CASEID order, so no sort needed.                    ;
*-----------------------------------------------------------------------------;

data type_custody;
    set caseparticipant_child (where=(totaldaysincare > 0));
    length type_of_custody $6;

    wkly_days_in_care = divide(totaldaysincare, outofweeks);

    if 2 < wkly_days_in_care < 5 then type_of_custody = 'shared';
    else if wkly_days_in_care >= 5 then type_of_custody = 'full';

    if not missing(type_of_custody);
run;

*-----------------------------------------------------------------------------;
* Assign the FTC scenario for each case in one pass.                          ;
*   - First loop counts children differing from the first child.              ;
*   - Second loop flags and writes each child row.                            ;
*   - 1: all children in full custody.                                        ;
*   - 2: all shared custody, same days in care.                               ;
*   - 3: all shared custody, different days in care.                          ;
*   - 4: mix of full and shared custody.                                      ;
*-----------------------------------------------------------------------------;

data mixed_custody;
    length mixed_custody $1 diff_days $1 ftc_scenario 8;
    custody_variation_cnt = 0;
    day_variation_cnt = 0;

    do until (last.caseid);
        set type_custody;
        by caseid;

        if first.caseid then do;
            first_custody = type_of_custody;
            first_days = wkly_days_in_care;
        end;

        custody_variation_cnt = custody_variation_cnt
                                + (type_of_custody ne first_custody);
        day_variation_cnt = day_variation_cnt + (wkly_days_in_care ne first_days);
    end;

    mixed_custody = ifc(custody_variation_cnt > 0, 'Y', 'N');
    diff_days = ifc(day_variation_cnt > 0, 'Y', 'N');

    do until (last.caseid);
        set type_custody;
        by caseid;

        custody_flag = (type_of_custody ne first_custody);
        diff_day_flag = (wkly_days_in_care ne first_days);

        select;
            when (mixed_custody = 'N' and type_of_custody = 'full')
                ftc_scenario = 1;
            when (mixed_custody = 'N' and type_of_custody = 'shared' and diff_days = 'N')
                ftc_scenario = 2;
            when (mixed_custody = 'N' and type_of_custody = 'shared' and diff_days = 'Y')
                ftc_scenario = 3;
            when (mixed_custody = 'Y')
                ftc_scenario = 4;
            otherwise ftc_scenario = .;
        end;

        output;
    end;
run;

*-----------------------------------------------------------------------------;
* Order children for the first-child rate.                                    ;
*   - Child order matches production (v3 N1/M4).                              ;
*   - Full custody before shared, then oldest first.                          ;
*   - First-child rate goes to the oldest full-care child.                    ;
*   - Keep this SORT and the BY statement below identical.                    ;
*-----------------------------------------------------------------------------;

proc sort data=mixed_custody;
    by caseid mixed_custody type_of_custody descending age;
run;

*-----------------------------------------------------------------------------;
* Derive current and pre-AGA child FTC rates together.                        ;
*   - Index 1 uses current rates, index 2 pre-AGA rates.                      ;
*   - Scenarios 1 and 2: full weekly child rate.                              ;
*   - Scenario 3: daily rate times days in care.                              ;
*   - Scenario 4: shared children daily, full children weekly.                ;
*-----------------------------------------------------------------------------;

data ftc_calculation (drop=i);
    set mixed_custody;
    by caseid mixed_custody type_of_custody descending age;

    array child_rate[2] ftc_child_rate ftc_child_rate_pre;
    array child_wkly_rate[2] ftc_child_wkly_rate ftc_child_wkly_rate_pre;

    if first.caseid then do;
        ftc_child_rate = &ftc_first_0_15.;
        ftc_child_rate_pre = &ftc_first_0_15_pre.;
    end;
    else do;
        ftc_child_rate = &ftc_second_0_12.;
        ftc_child_rate_pre = &ftc_second_0_12_pre.;
    end;

    do i = 1 to 2;
        select (ftc_scenario);
            when (1, 2) child_wkly_rate[i] = child_rate[i];
            when (3) child_wkly_rate[i] = (child_rate[i] / 7) * wkly_days_in_care;
            when (4) do;
                if type_of_custody = 'shared' then
                    child_wkly_rate[i] = (child_rate[i] / 7) * wkly_days_in_care;
                else if type_of_custody = 'full' then
                    child_wkly_rate[i] = child_rate[i];
            end;
            otherwise;
        end;
    end;
run;

proc sql;
    create table household_ftc as
        select caseid,
               ftc_scenario,
               max(wkly_days_in_care) as wkly_days_in_care,
               sum(ftc_child_rate) as full_rate,
               sum(ftc_child_wkly_rate) as calculated_rate,
               sum(ftc_child_rate_pre) as full_rate_pre,
               sum(ftc_child_wkly_rate_pre) as calculated_rate_pre
            from ftc_calculation
            group by caseid, ftc_scenario
            order by caseid;
quit;

*-----------------------------------------------------------------------------;
* Derive weekly household FTC_RATE and FTC_RATE_PRE.                          ;
*   - Scenario 1: full rate.                                                  ;
*   - Scenario 2: daily full rate times days in care.                         ;
*   - Scenarios 3 and 4: calculated rate.                                     ;
*   - Each rate is capped at its first-child weekly rate.                     ;
*-----------------------------------------------------------------------------;

data ftc_rates (keep=caseid ftc_rate ftc_rate_pre);
    set household_ftc;

    array full[2] full_rate full_rate_pre;
    array calculated[2] calculated_rate calculated_rate_pre;
    array household_rate[2] ftc_rate ftc_rate_pre;
    array first_child_cap[2] _temporary_ (&ftc_first_0_15. &ftc_first_0_15_pre.);

    do i = 1 to 2;
        select (ftc_scenario);
            when (1) household_rate[i] = full[i];
            when (2) household_rate[i] = round((full[i] / 7) * wkly_days_in_care, 0.01);
            when (3, 4) household_rate[i] = round(calculated[i], 0.01);
            otherwise;
        end;

        if household_rate[i] > first_child_cap[i] then
            household_rate[i] = first_child_cap[i];
    end;
run;

************************************************************************************;
**** SECTION 3(C): FLAGS AND REFERENCE DATA FOR LATER SECTIONS                  ****;
**** - Flags children in care and threshold-eligible children                   ****;
**** - Combines case details with current and pre-AGA FTC                       ****;
**** - Flags households where both partners are signatories                     ****;
**** - Extracts cohort SBEN benefits and non-standard rate flags                ****;
**** - Extracts CLINT and INCM records for cohort clients                       ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Split children by household unit.                                           ;
*   - SINGLE_VS_OTHER_THRESHOLD: not in an additional household unit.         ;
*   - CASEPARTICIPANT_INCARE: in care at least 3 days weekly.                 ;
*-----------------------------------------------------------------------------;

data caseparticipant_incare single_vs_other_threshold;
    merge additional_householdunit (in=in_additional) caseparticipant_child;
    by caseid role_householdunit;

    if not in_additional then output single_vs_other_threshold;

    *-------------------------------------------------------------------------;
    * Children in care.                                                       ;
    *-------------------------------------------------------------------------;

    if divide(totaldaysincare, outofweeks) ge 3
       and typeofpaymentortypeofchild eq '' then output caseparticipant_incare;
run;

%use_fmt(single_vs_other_threshold, caseid, eligible_children);
%use_fmt(caseparticipant_incare, caseid, daysincare_case);

*-----------------------------------------------------------------------------;
* Combine both cohorts and flag cases with children in care.                  ;
*-----------------------------------------------------------------------------;

data case_ten_wait;
    length caseid $50;
    set tenancy_case waitlist_case;

    if put(caseid, $daysincare_case.) = 'Y' then total_day_incare = "Y";
    else total_day_incare = "N";
run;

proc sort data=case_ten_wait;
    by caseid;
run;

*-----------------------------------------------------------------------------;
* Add current and pre-AGA FTC rates to each case.                             ;
*-----------------------------------------------------------------------------;

data case_info;
    merge case_ten_wait (in=in_case) ftc_rates;
    by caseid;

    if in_case;
run;

proc sort data=case_info nodupkey;
    by caseid;
run;

*-----------------------------------------------------------------------------;
* Flag partners within a household who are both signatories.                  ;
*   - Non-applicant participants with a partner SWN.                          ;
*   - PARTNER_OF_PRIMARY: rows whose partner is the primary SWN.              ;
*-----------------------------------------------------------------------------;

data caseptner_sig;
    set all_caseparticipant (keep=caseid swn primary_swn pnswn applicationrole
                                  role_householdunit serv);
    where applicationrole not in ('MSDAPROLE1') and pnswn not in (. 0);
run;

proc sort data=caseptner_sig noduprecs;
    by caseid primary_swn applicationrole swn descending pnswn;
run;

data both_ptners_sign partner_of_primary;
    set caseptner_sig;
    by caseid primary_swn applicationrole;

    if primary_swn = pnswn then output partner_of_primary;
    else output both_ptners_sign;
run;

%use_fmt(partner_of_primary(where=(applicationrole = 'MSDAPROLE5')), swn, pn_swn);

data signatory;
    set both_ptners_sign;
    where put(pnswn, pn_swn.) = 'Y' and applicationrole = 'MSDAPROLE5';
run;

%use_fmt(signatory, primary_swn, primary_swn);

data sign_flag;
    set caseptner_sig;
    by caseid primary_swn;

    if put(primary_swn, primary_swn.) = 'Y' then partners_sign = 'Y';
run;

*-----------------------------------------------------------------------------;
* Extract cohort SBEN benefit records in one pass.                            ;
*   - Service status 1, 3, 4 or 5.                                            ;
*   - Excludes services 040, 340, 044 and 344.                                ;
*   - KEEP_NONSTANDARD: status 3, or status 4 with reason 071.                ;
*   - KEEP_NONSTANDARD also needs non-standard amount NSRT above zero.        ;
*-----------------------------------------------------------------------------;

data sben (drop=nonstandard)
     keep_nonstandard (keep=swn nonstandard nsrt serv srvst);
    set swffull.sben (keep=swn srvst serv additional_service_data rsncd dist
                           aport qlfyind srtet msrte nsrt comdt repdate filedate
                           maints freq);
    where %extswf(&view_date.)
      and put(swn, all_swn.) = 'Y'
      and srvst in ('1' '3' '4' '5')
      and serv not in ('040' '340' '044' '344');
    length nonstandard $1;

    output sben;

    if (srvst = '3' or (srvst = '4' and rsncd = '071')) and nsrt gt 0 then do;
        nonstandard = 'Y';
        output keep_nonstandard;
    end;
run;

%use_fmt(keep_nonstandard, swn, nonst_swn);

*-----------------------------------------------------------------------------;
* ACTIVE_SBEN: service status 3, 4 or 5 only.                                 ;
*-----------------------------------------------------------------------------;

proc sort data=sben (where=(srvst in ('3' '4' '5')))
          out=active_sben (drop=repdate filedate maints);
    by swn serv;
run;

*-----------------------------------------------------------------------------;
* Extract CLINT client and INCM income records.                               ;
*   - Both limited to cohort SWNs.                                            ;
*   - CLINT is only merged with ACTIVE_SBEN, a cohort subset.                 ;
*-----------------------------------------------------------------------------;

data clint (keep=swn pnswn sex);
    set swffull.clint (where=(%extswf(&view_date.) and put(swn, all_swn.) = 'Y'));
run;

data incm;
    set swffull.incm;
    where %extswf(&view_date.) and put(swn, all_swn.) = 'Y';
run;

************************************************************************************;
**** SECTION 4(A): DETERMINE POSSIBLE EXCEPTIONS                                ****;
**** - Flags child care cost exemptions from INCM                               ****;
**** - Flags SLP medical exemptions from INCM                                   ****;
**** - Flags WTF obligation failure sanctions from WAMI                         ****;
**** - Flags current warrants to arrest from WASP                               ****;
**** - Combines all exception types into one list per case                      ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Active SLP medical benefits.                                                ;
*   - Service 370 with PSMED service data.                                    ;
*   - Named SLP_BENEFITS, distinct from exception dataset ACTIVE_SLP.         ;
*-----------------------------------------------------------------------------;

data slp_benefits;
    set active_sben;
    where serv = '370' and additional_service_data =: 'PSMED';
run;

%use_fmt(slp_benefits, swn, slp_swn);

*-----------------------------------------------------------------------------;
* Child care and SLP exemptions from one INCM pass.                           ;
*   - Both need INCM filed and effective by period end.                       ;
*   - Child care: current at period end, child care costs.                    ;
*   - SLP: current at any time in the period, SLP client.                     ;
*-----------------------------------------------------------------------------;

data keep_incm_cce (keep=swn serv childcarecost)
     active_keep_incm_slp (keep=swn serv SLP_exemptions);
    set incm;
    where datepart(filedate) le "&end_period."d
      and effdt le "&end_period."d;

    if (repdate = . or datepart(repdate) ge "&end_period."d)
       and child_care_costs > 0 then do;
        childcarecost = 'Child Exemptions';
        output keep_incm_cce;
    end;

    if (repdate = . or datepart(repdate) ge "&start_period."d)
       and put(swn, slp_swn.) eq 'Y' then do;
        SLP_exemptions = 'SLP Exemptions';
        output active_keep_incm_slp;
    end;
run;

*-----------------------------------------------------------------------------;
* Child care exemptions kept only where the benefit is active.                ;
*-----------------------------------------------------------------------------;

proc sql;
    create table active_keep_incm_cce as
        select k.swn,
               k.childcarecost
            from keep_incm_cce as k
                 inner join active_sben as a
                 on k.swn = a.swn and k.serv = a.serv;
quit;

*-----------------------------------------------------------------------------;
* Benefits subject to work obligations.                                       ;
*   - Excludes services 180, 181 and 839.                                     ;
*   - Status 3, or status 4 with reason 071.                                  ;
*   - Youth payments under 603 take their service data code.                  ;
*-----------------------------------------------------------------------------;

data sben_obf;
    set active_sben;
    where serv not in ('180' '181' '839')
      and (srvst = '3' or (srvst = '4' and rsncd = '071'));

    if serv = '603' and additional_service_data in ('YP' 'YPP') then
        serv = additional_service_data;
run;

proc sort data=sben_obf;
    by swn;
run;

%use_fmt(sben_obf, swn, useswn);

*-----------------------------------------------------------------------------;
* Latest WAMI obligation record per client.                                   ;
*   - Keeps only the sort keys and sanction columns.                          ;
*   - WAMIDTA is a view, so latest rows are not stored.                       ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.wami (where=(%extswf(&view_date.) and put(swn, useswn.) = 'Y'))
          out=wami (keep=swn inpdt inptime sanctcd recompdt sanctdt sanctpct sanctamt);
    by swn inpdt inptime;
run;

data wamidta / view=wamidta;
    set wami;
    by swn inpdt inptime;

    if last.swn;
run;

*-----------------------------------------------------------------------------;
* Graduated sanctions for work test failure (WTF).                            ;
*   - Sanction applied, not yet recomplied by period end.                     ;
*   - Graduated percentage or rate reduction amount above zero.               ;
*-----------------------------------------------------------------------------;

data swiftt_wt_graduated_sanctions (keep=swn obligation_fail);
    merge sben_obf (in=in_sben) wamidta;
    by swn;

    if in_sben
       and sanctcd = 'WTF'
       and (recompdt gt "&end_period."d or recompdt eq .)
       and sanctdt gt .
       and (sanctpct gt 0 or sanctamt gt 0);

    obligation_fail = 'Sanctions';
run;

*-----------------------------------------------------------------------------;
* Active benefit SWNs for the warrant lookup.                                 ;
*   - Excludes service 839.                                                   ;
*-----------------------------------------------------------------------------;

%use_fmt(sben(where=(serv ne '839')), swn, actswn);

*-----------------------------------------------------------------------------;
* WASP warrant records current at 22:00 on the view date.                     ;
*   - WTA external system events for active benefit clients.                  ;
*-----------------------------------------------------------------------------;

data wasp_warrant;
    set waspfull.wasp;
    where filedate <= "&view_date.:22:00:00"dt
      and (repdate is null or repdate > "&view_date.:22:00:00"dt)
      and extsystem =: 'WTA'
      and put(clientswn, actswn.) = 'Y';
run;

%use_fmt(wasp_warrant, oid, wtaoid);

data wasp_warrant_status;
    set waspfull.waspstatus;
    where filedate <= "&view_date.:22:00:00"dt
      and (repdate is null or repdate > "&view_date.:22:00:00"dt)
      and datepart(statusdatetime) le "&view_date."d
      and put(wasp_oid, $wtaoid.) = 'Y';
run;

*-----------------------------------------------------------------------------;
* Attach warrant details to each status record, sorted.                       ;
*-----------------------------------------------------------------------------;

proc sql;
    create table wasp_warrant_status_det as
        select s.*,
               w.extsystem,
               w.externaleventdatetime,
               w.externallocation,
               w.clientswn
            from wasp_warrant_status as s
                 inner join wasp_warrant as w
                 on s.wasp_oid = w.oid
            order by w.clientswn, s.wasp_oid, s.statusdatetime;
quit;

*-----------------------------------------------------------------------------;
* One row per warrant with its first status date.                             ;
*   - Each row carries the warrant latest status.                             ;
*-----------------------------------------------------------------------------;

data wasp_warrant_case_status;
    set wasp_warrant_status_det;
    by clientswn wasp_oid statusdatetime;
    retain first_status_date .;
    format first_status_date date9.;

    if first.wasp_oid then first_status_date = datepart(statusdatetime);

    if last.wasp_oid then output;
run;

proc sort data=wasp_warrant_case_status;
    by clientswn first_status_date;
run;

*-----------------------------------------------------------------------------;
* Current unresolved warrant to arrest, latest per client.                    ;
*-----------------------------------------------------------------------------;

data warrant_to_arrest_current (keep=swn warrants);
    set wasp_warrant_case_status;
    where status not in ('CLEARED' 'WRONGMATCH' 'NOMATCH');
    by clientswn first_status_date;
    rename clientswn = swn;

    if last.clientswn;

    warrants = 'Warrant to Arrest';
run;

proc sort data=all_caseparticipant;
    by swn;
run;

*-----------------------------------------------------------------------------;
* MACRO EXCEPTIONS_INPUT                                                      ;
*   - Adds CASEID to one exception dataset.                                   ;
*   - INPUT: exception dataset, deduplicated by SWN in place.                 ;
*   - OUTPUT: one row per SWN and CASEID, sorted.                             ;
*   - Rows without a matching case keep a blank CASEID.                       ;
*-----------------------------------------------------------------------------;

%macro exceptions_input(input, output);
    proc sort data=&input. nodupkey;
        by swn;
    run;

    proc sql;
        create table &output. as
            select distinct e.*,
                            p.caseid
                from &input. as e
                     left join all_caseparticipant as p
                     on e.swn = p.swn
                order by e.swn, p.caseid;
    quit;
%mend exceptions_input;

%exceptions_input(active_keep_incm_cce, active_cce);
%exceptions_input(active_keep_incm_slp, active_slp);
%exceptions_input(warrant_to_arrest_current, active_wta);
%exceptions_input(swiftt_wt_graduated_sanctions, active_sanc);

*-----------------------------------------------------------------------------;
* Combine all exception types per client and case.                            ;
*   - Merged by SWN and CASEID, so repeats pair correctly.                    ;
*-----------------------------------------------------------------------------;

data possible_exceptions;
    merge active_cce active_slp active_wta active_sanc;
    by swn caseid;
run;

proc sort data=possible_exceptions out=case_exceptions;
    by caseid swn;
run;

data exceptions_type (keep=caseid exception_type);
    set case_exceptions;
    by caseid;
    length exception_type $200;
    retain exception_type;

    if first.caseid then exception_type = "";

    exception_type = catx(',', exception_type, childcarecost, SLP_exemptions,
                          warrants, obligation_fail);

    if last.caseid then output;
run;

************************************************************************************;
**** SECTION 4(B): INCOME ASSESSMENT FOR POSSIBLE EXCEPTIONS                    ****;
**** - Defines INCOME_ALL weekly income macro, also used later                  ****;
**** - Totals weekly income per client and benefit                              ****;
**** - Compares income with date-keyed entitlement thresholds                   ****;
**** - Under threshold: full benefit rate applies                               ****;
**** - Over threshold: case is listed as an exception                           ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Attach client details to active benefits.                                   ;
*-----------------------------------------------------------------------------;

proc sort data=clint nodupkey;
    by swn;
run;

data sbens;
    merge active_sben (in=in_sben) clint;
    by swn;

    if in_sben;
run;

*-----------------------------------------------------------------------------;
* Income sources shared by every INCOME_ALL call.                             ;
*   - Built once here, reused by the Section 5 call.                          ;
*   - INCM_ALL: current INCM, excluding services 040, 340, 044, 344.          ;
*   - INCMS: INCMS records at the view date, by INCNO.                        ;
*-----------------------------------------------------------------------------;

proc sort data=incm (where=(serv not in ('040' '340' '044' '344') and incst in ('1')))
          out=incm_all;
    by swn serv effdt filedate;
run;

proc sort data=swffull.incms (where=(%extswf(&view_date.)))
          out=incms (drop=repdate filedate maints);
    by incno;
run;

*-----------------------------------------------------------------------------;
* MACRO INCOME_ALL                                                            ;
*   - Derives weekly income per benefit from INCM and INCMS.                  ;
*   - DATAIN1: benefits sorted by SWN and SERV (required).                    ;
*   - DATAOUT: suffix of output dataset INCOME_DATAOUT (required).            ;
*   - INCOME_CDS: quoted income codes to include (required).                  ;
*   - Needs INCM_ALL and INCMS, built above.                                  ;
*   - Uses latest income record dated before the view date.                   ;
*   - Output is in SWN and SERV order.                                        ;
*-----------------------------------------------------------------------------;

%macro income_all(datain1=, dataout=, income_cds=);
    data nzincm (label='nz benefits - incm' drop=chswn);
        merge &datain1. (in=in_benefit)
              incm_all (in=in_income
                        rename=(filedate=incm_filedate repdate=incm_repdate));
        by swn serv;

        if in_benefit and in_income;
    run;

    proc sort data=nzincm;
        by incno;
    run;

    %*------------------------------------------------------------------------;
    %* Add pay cycle details from INCMS.                                      ;
    %*   - INCNO 0 means zero income was specified.                           ;
    %*   - DMAID-7569 CIF changes: populated FREQUENCY takes priority.        ;
    %*   - Then FREQUENCY and UNADJUSTED_AMOUNT replace FREQ and AMNT.        ;
    %*------------------------------------------------------------------------;

    data nzincms (label='pay cycle 2 bfts - incm/incms');
        merge nzincm (in=in_income) incms;
        by incno;

        if in_income;

        date = "&end_period."d;

        if frequency not in ('0', '') then do;
            freq = frequency;
            amnt = unadjusted_amount;
        end;
    run;

    proc sort data=nzincms;
        by swn serv descending effdt;
    run;

    %*------------------------------------------------------------------------;
    %* Keep the latest income dated before the view date.                     ;
    %*   - One effective date per client and benefit.                         ;
    %*   - Positive current amounts in requested income codes only.           ;
    %*   - Converts each amount to weekly using its FREQ code.                ;
    %*   - Private super before 1 April 1992 counts at 50 percent.            ;
    %*------------------------------------------------------------------------;

    data income_&dataout. (drop=output_flag latest_flag);
        retain latest_flag output_flag 'n';
        set nzincms;
        by swn serv descending effdt;

        if first.serv then do;
            output_flag = 'n';
            latest_flag = 'n';
        end;

        if first.effdt and effdt < "&view_date."d and latest_flag = 'n' then do;
            output_flag = 'y';
            latest_flag = 'y';
        end;

        if output_flag = 'y' and incno > 0 and amnt > 0 and incst = '1'
           and inccd in (&income_cds.) then do;
            if freq = "9" then weekinc = amnt / 52;
            else if freq = "8" then weekinc = (amnt * 2) / 52;
            else if freq = "7" then weekinc = (amnt * 3) / 52;
            else if freq = "6" then weekinc = (amnt * 4) / 52;
            else if freq = "5" then weekinc = (amnt * 6) / 52;
            else if freq = "4" then weekinc = amnt / 4;
            else if freq = "3" then weekinc = (amnt * 12) / 52;
            else if freq = "2" then weekinc = amnt / 2;
            else if freq = "1" then weekinc = amnt;

            if inccd = '05' then do;
                amnt = weekinc * .5;
                weekinc = amnt;
            end;

            output;
        end;

        if last.effdt then output_flag = 'n';
    run;
%mend income_all;

*-----------------------------------------------------------------------------;
* Income codes for the exception assessment.                                  ;
*   - Req 19.08: excludes type 26, boarders and renters.                      ;
*   - Req 19.09: includes type 27, rental properties.                         ;
*-----------------------------------------------------------------------------;

%income_all(datain1=sbens,
            dataout=excep,
            income_cds='01' '02' '03' '04' '05' '07' '08' '13' '14' '15'
                       '16' '18' '24' '25' '27');

*-----------------------------------------------------------------------------;
* Total weekly income per client and benefit.                                 ;
*   - Output stays in SWN order, so no sort is needed.                        ;
*-----------------------------------------------------------------------------;

data incmo (drop=weekinc inccd amnt);
    set income_excep;
    by swn serv;
    retain income 0;

    if first.serv then income = 0;

    income + weekinc;

    if last.serv then output;
run;

*-----------------------------------------------------------------------------;
* Entitlement thresholds for the view date (C1, standards §10.3).             ;
*   - From date-keyed formats THRSHLD_NOCOST and THRSHLD_COST.                ;
*   - Formats are built by hsg_initialise.sas.                                ;
*   - Looked up once and converted to numbers explicitly.                     ;
*   - Avoids implicit conversion NOTEs when comparing income.                 ;
*-----------------------------------------------------------------------------;

data _null_;
    view_dt = input("&view_date.", date9.);

    call symputx('thrshld_nocost_amt',
                 input(put(view_dt, thrshld_nocost.), best32.), 'G');
    call symputx('thrshld_cost_amt',
                 input(put(view_dt, thrshld_cost.), best32.), 'G');
run;

%assert_numeric_macro(thrshld_nocost_amt thrshld_cost_amt);

%put NOTE: Exception threshold, no child/SLP exemption=&thrshld_nocost_amt.;
%put NOTE: Exception threshold, child/SLP exemption=&thrshld_cost_amt.;

*-----------------------------------------------------------------------------;
* Compare income with the entitlement threshold.                              ;
*   - Under: full rate of benefit applies.                                    ;
*   - Over: client is an exception.                                           ;
*   - Higher threshold applies with a child or SLP exemption.                 ;
*   - No income record counts as under, by design.                            ;
*   - Left join keeps every exception row for every benefit.                  ;
*-----------------------------------------------------------------------------;

proc sql;
    create table income_entitlement as
        select e.*,
               i.income,
               case
                   when e.childcarecost = ' ' and e.SLP_exemptions = ' ' then
                       case when i.income le &thrshld_nocost_amt. then 'under'
                            else 'over'
                       end
                   else
                       case when i.income le &thrshld_cost_amt. then 'under'
                            else 'over'
                       end
               end as entitlement length=5
            from possible_exceptions as e
                 left join incmo as i
                 on e.swn = i.swn
            order by e.caseid;
quit;

%use_fmt(income_entitlement(where=(entitlement = "under")), swn, full_rate_swn);

*-----------------------------------------------------------------------------;
* Cases over the threshold, with their exception types.                       ;
*-----------------------------------------------------------------------------;

data exceptions (keep=caseid exception_type);
    merge income_entitlement (in=in_entitlement) exceptions_type;
    by caseid;

    if in_entitlement and entitlement = "over" then output;
run;

************************************************************************************;
**** SECTION 4(C): FULL BENEFIT RATE FOR UNDER-ENTITLEMENT CLIENTS              ****;
**** - Looks up full weekly rate for each benefit                               ****;
**** - Halves rate for married couples who both sign                            ****;
**** - Builds RATEPW_SWN lookup format of full-rate clients                     ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Full weekly rate and sign flag for under-entitlement clients.               ;
*   - Rate from SRTET_FULL_RATE by benefit rate code.                         ;
*   - PARTNERS_SIGN from SIGN_FLAG by SWN and SERV.                           ;
*-----------------------------------------------------------------------------;

proc sql;
    create table rate_swn as
        select s.swn,
               s.serv,
               r.srtecde,
               r.ratepw,
               f.partners_sign
            from active_sben as s
                 left join srtet_full_rate as r
                 on s.srtet = r.srtecde
                 left join sign_flag as f
                 on s.swn = f.swn and s.serv = f.serv
            where put(s.swn, full_rate_swn.) = 'Y';
quit;

*-----------------------------------------------------------------------------;
* Married and half-married rate code formats.                                 ;
*-----------------------------------------------------------------------------;

%use_fmt(srtet_full_rate(where=(upcase(ratedec2) contains 'MARRIED')),
         srtecde, marriedsrte);

%use_fmt(srtet_full_rate(where=(upcase(ratedec2) contains 'HALF MARRIED'
                                or upcase(ratedec2) contains 'HALF-MARRIED')),
         srtecde, halfsrte);

*-----------------------------------------------------------------------------;
* Halve the rate for married couples who both sign.                           ;
*   - Half-married rate codes are not halved.                                 ;
*-----------------------------------------------------------------------------;

data rate_srtet_sign;
    set rate_swn;

    if partners_sign = 'Y'
       and put(srtecde, marriedsrte.) = 'Y'
       and put(srtecde, halfsrte.) ne 'Y' then ratepw = ratepw / 2;
run;

%use_fmt(rate_srtet_sign, swn, ratepw_swn);

************************************************************************************;
**** SECTION 5(A): SWIFTT CCS INFORMATION                                       ****;
**** - Reads CCS once for inclusions and 5(E) exclusions                        ****;
**** - Swaps SWNs so the cohort client is always SWN                            ****;
**** - Keeps the latest current CCS record per client                           ****;
**** - Converts total CCS income to weekly net pay                              ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* CCS records where either SWN is in the cohort.                              ;
*   - Status 3, 4 or 5 and statement indicator C.                             ;
*   - Current at view date, or replaced since period start.                   ;
*   - ORDER keeps the original record sequence for tie-breaks.                ;
*   - Also feeds the 5(E) CCS exclusions.                                     ;
*-----------------------------------------------------------------------------;

data ccs_cohort;
    set swffull.ccs (keep=swn swn2 incmamt2 incmamt3 income srvst maints
                          filedate repdate effdt statsind);
    where (put(swn, all_swn.) = 'Y' or put(swn2, all_swn.) = 'Y')
      and srvst in ('3' '4' '5')
      and statsind in ('C')
      and (%extswf(&view_date.) or "&start_period."d le datepart(repdate));

    if put(swn, all_swn.) ne 'Y' then do;
        temp = swn;
        swn = swn2;
        swn2 = temp;
    end;

    order + 1;
run;

*-----------------------------------------------------------------------------;
* CCS records current at the view date.                                       ;
*-----------------------------------------------------------------------------;

proc sort data=ccs_cohort (where=(%extswf(&view_date.))) out=ccs_inclu;
    by swn descending effdt descending order;
run;

*-----------------------------------------------------------------------------;
* Latest CCS record per client, converted to weekly net pay.                  ;
*-----------------------------------------------------------------------------;

data inclusions_ccs;
    set ccs_inclu;
    by swn descending effdt descending order;

    if first.swn;

    ccs_income_all = sum(incmamt2, incmamt3, income);
    ccs_income = tax_M_week(ccs_income_all);
run;

************************************************************************************;
**** SECTION 5(B): SWIFTT SRTE INFORMATION                                      ****;
**** - Reads SRTE once for rates and 5(E) exclusions                            ****;
**** - Keeps all columns, including CHGTP, for AGA history                      ****;
**** - Takes the latest current SRTE record per benefit                         ****;
**** - Separates FTC paid (code 064) from other supplements                     ****;
**** - Uses the full rate where income is under entitlement                     ****;
**** - Sums net paid and FTC paid per client                                    ****;
************************************************************************************;

%use_fmt(active_sben, swn, findswn);

*-----------------------------------------------------------------------------;
* SRTE records for cohort clients, excluding listed services.                 ;
*   - SRTE: active benefits, not deleted or inactive, by period end.          ;
*   - SRTE_ALL_EXC: effective and entered since period start, for 5(E).       ;
*-----------------------------------------------------------------------------;

data srte (drop=repdate filedate maints)
     srte_all_exc (keep=effdt inpdt rsncd serv srvst swn inptime);
    set swffull.srte (where=(%extswf(&view_date.)
                             and put(swn, all_swn.) = 'Y'
                             and serv not in ('030' '330' '050' '350' '600' '601'
                                              '610' '115' '125' '040' '340' '044'
                                              '344' '366' '666' '367' '667')
                             and ((maints not in ('D', 'I')
                                   and put(swn, findswn.) = 'Y'
                                   and effdt <= "&end_period."d
                                   and inpdt <= "&end_period."d)
                                  or (effdt >= "&start_period."d
                                      and inpdt >= "&start_period."d))));

    if maints not in ('D', 'I')
       and put(swn, findswn.) = 'Y'
       and effdt <= "&end_period."d
       and inpdt <= "&end_period."d then output srte;

    if effdt >= "&start_period."d and inpdt >= "&start_period."d then
        output srte_all_exc;
run;

proc sort data=srte;
    by swn serv effdt inpdt inptime descending srvst;
run;

*-----------------------------------------------------------------------------;
* Latest current SRTE record per benefit.                                     ;
*   - FTCPAID: total of supplement code 064 amounts.                          ;
*   - Code 064 amounts are zeroed before summing SUPPAID.                     ;
*   - PAIDN: net amount paid.                                                 ;
*-----------------------------------------------------------------------------;

data psrteo (drop=i);
    merge active_sben (in=in_sben) srte (in=in_srte);
    by swn serv;
    array svcd{9} svcd1-svcd9;
    array amnt{9} svamt1-svamt9;

    if in_sben and in_srte;

    if last.serv and srvst in ('3' '4' '5') then do;
        ftcpaid = 0;

        do i = 1 to 9;
            if svcd{i} = '064' then do;
                ftcpaid + amnt{i};
                amnt{i} = 0;
            end;
        end;

        suppaid = sum(of svamt1-svamt9);
        paidn = pnett;
        output;
    end;
run;

*-----------------------------------------------------------------------------;
* Full rate replaces net paid for under-entitlement clients.                  ;
*-----------------------------------------------------------------------------;

data signatory_rate_under (keep=swn paidn ftcpaid serv srvst);
    merge psrteo (in=in_paid) rate_srtet_sign;
    by swn serv;

    if in_paid;

    if put(swn, ratepw_swn.) = "Y" then paidn = ratepw;
run;

*-----------------------------------------------------------------------------;
* Net paid and FTC paid per client.                                           ;
*   - NWAY output is already in SWN order.                                    ;
*-----------------------------------------------------------------------------;

proc summary data=signatory_rate_under nway missing;
    class swn;
    var paidn ftcpaid;
    output out=benefit_sum_now sum=;
run;

************************************************************************************;
**** SECTION 5(C): SWN BASED REPORTED INCOME                                    ****;
**** - Derives weekly benefit income with INCOME_ALL                            ****;
**** - Converts gross income to net by benefit type                             ****;
**** - Sums net income by income type per client                                ****;
**** - Adds 62 percent of TENTI board and rent (Req 19.04)                      ****;
**** - Adds non-accommodation payments in full (Req 19.09)                      ****;
************************************************************************************;

%income_all(datain1=active_sben,
            dataout=benefit,
            income_cds='01' '02' '03' '04' '05' '07' '08' '12' '13' '14'
                       '15' '16' '18' '24' '25' '27');

*-----------------------------------------------------------------------------;
* Convert weekly income to net.                                               ;
*   - Cash assets (code 12): weekly income is the asset amount.               ;
*   - Service 839: taxed with TAX_M_WEEK.                                     ;
*   - Other benefits: secondary tax rate, except 180 and 181.                 ;
*   - Assets and untaxed income keep the gross amount.                        ;
*   - Input is already in SWN and SERV order.                                 ;
*-----------------------------------------------------------------------------;

data all (drop=tax_rate_S);
    set income_benefit (keep=swn aport weekinc inccd dist serv
                             additional_service_data srtet qlfyind amnt);
    length tax_rate_S 8;

    if inccd = '12' then weekinc = amnt;

    tax_rate_S = &tax_rate_s.;

    if serv in ('839') and inccd ne '12' then
        weekinc_tax = tax_M_week(weekinc);
    else if serv not in ('180' '181' ' ') and weekinc ne . and inccd ne '12' then
        weekinc_tax = weekinc * (1 - tax_rate_S);
    else weekinc_tax = weekinc;
run;

*-----------------------------------------------------------------------------;
* Net weekly income per client by income type.                                ;
*   - Single pass over ALL.                                                   ;
*   - ALL: codes 01-02, 05, 07-08, 13-16, 18, 24-25, 27.                      ;
*   - ERN: 01-02, 14-15, 25. INT 03, DIV 04.                                  ;
*   - SUP 05, OTH 07, ACC 08, ASSET 12, OPE 13.                               ;
*   - RENPOR 27, CSREG 16, CSPRIV 18, CSPART 24.                              ;
*   - BEN_INCM: clients with any ALL income code.                             ;
*   - INT, DIV and ASSET datasets feed Section 9.                             ;
*   - Totals stay missing when every amount is missing.                       ;
*-----------------------------------------------------------------------------;

data ben_incm (keep=swn incomeg_NOW_ERN incomeg_NOW_SUP incomeg_NOW_OTH
                    incomeg_NOW_ACC incomeg_NOW_OPE incomeg_NOW_CSReg
                    incomeg_NOW_CSPriv incomeg_NOW_CSpart incomeg_NOW_RENPOR
                    incomeg_now_all new_incomeg_now_all)
     income_sum_now_int (keep=swn incomeg_NOW_INT)
     income_sum_now_div (keep=swn incomeg_NOW_DIV)
     income_sum_now_asset (keep=swn incomeg_NOW_ASSET);
    length incomeg_NOW_ERN incomeg_NOW_INT incomeg_NOW_DIV incomeg_NOW_SUP
           incomeg_NOW_OTH incomeg_NOW_ACC incomeg_NOW_ASSET incomeg_NOW_OPE
           incomeg_NOW_CSReg incomeg_NOW_CSPriv incomeg_NOW_CSpart
           incomeg_NOW_RENPOR 8;

    has_all = 0;
    has_int = 0;
    has_div = 0;
    has_asset = 0;

    do until (last.swn);
        set all (keep=swn inccd weekinc_tax);
        by swn;

        if inccd in ('01' '02' '05' '07' '08' '13' '14' '15' '16' '18' '24'
                     '25' '27') then has_all = 1;

        if inccd in ('01' '02' '14' '15' '25') then
            incomeg_NOW_ERN = sum(incomeg_NOW_ERN, weekinc_tax);

        select (inccd);
            when ('03') do;
                has_int = 1;
                incomeg_NOW_INT = sum(incomeg_NOW_INT, weekinc_tax);
            end;
            when ('04') do;
                has_div = 1;
                incomeg_NOW_DIV = sum(incomeg_NOW_DIV, weekinc_tax);
            end;
            when ('05') incomeg_NOW_SUP = sum(incomeg_NOW_SUP, weekinc_tax);
            when ('07') incomeg_NOW_OTH = sum(incomeg_NOW_OTH, weekinc_tax);
            when ('08') incomeg_NOW_ACC = sum(incomeg_NOW_ACC, weekinc_tax);
            when ('12') do;
                has_asset = 1;
                incomeg_NOW_ASSET = sum(incomeg_NOW_ASSET, weekinc_tax);
            end;
            when ('13') incomeg_NOW_OPE = sum(incomeg_NOW_OPE, weekinc_tax);
            when ('16') incomeg_NOW_CSReg = sum(incomeg_NOW_CSReg, weekinc_tax);
            when ('18') incomeg_NOW_CSPriv = sum(incomeg_NOW_CSPriv, weekinc_tax);
            when ('24') incomeg_NOW_CSpart = sum(incomeg_NOW_CSpart, weekinc_tax);
            when ('27') incomeg_NOW_RENPOR = sum(incomeg_NOW_RENPOR, weekinc_tax);
            otherwise;
        end;
    end;

    if has_int then output income_sum_now_int;
    if has_div then output income_sum_now_div;
    if has_asset then output income_sum_now_asset;

    if has_all then do;
        *---------------------------------------------------------------------;
        * Non-standard rate clients: other income set to zero.                ;
        * INCOMEG_NOW_ALL excludes rental properties.                         ;
        * NEW_INCOMEG_NOW_ALL adds rental properties, type 27 (Req 19.09).    ;
        *---------------------------------------------------------------------;

        if put(swn, nonst_swn.) = 'Y' then incomeg_NOW_OTH = 0;

        incomeg_now_all = sum(incomeg_NOW_ERN, incomeg_NOW_SUP, incomeg_NOW_OTH,
                              incomeg_NOW_ACC, incomeg_NOW_OPE, incomeg_NOW_CSReg,
                              incomeg_NOW_CSPriv, incomeg_NOW_CSpart);

        new_incomeg_now_all = sum(incomeg_now_all, incomeg_NOW_RENPOR);

        output ben_incm;
    end;
run;

*-----------------------------------------------------------------------------;
* Board and rent payments from the TENTI screen (Req 19.04).                  ;
*   - Types B (board) and R (rent) for cohort clients.                        ;
*   - Sorted for TENANT_COSTS, also used in Section 10.                       ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.tenant_cost_history
              (where=(%extswfnm(&view_date.)
                      and put(client_swn, all_swn.) = 'Y'
                      and type in ('B' 'R')))
          out=tenti_b_r (drop=frequency proportion_of_home repdate);
    by client_swn firstname tenant_id changed_date;
run;

*-----------------------------------------------------------------------------;
* Last cost record per client.                                                ;
*   - LAST.CLIENT_SWN means only one tenant row is kept.                      ;
*   - Known issue, awaiting a business decision. Leave as is.                 ;
*-----------------------------------------------------------------------------;

data tenant_costs;
    set tenti_b_r;
    by client_swn firstname tenant_id changed_date;

    if last.client_swn and last.firstname and last.changed_date then output;
run;

*-----------------------------------------------------------------------------;
* Total board and rent per client.                                            ;
*   - B_R_INCOME_62: 62 percent of the total counts as income.                ;
*-----------------------------------------------------------------------------;

data sum_b_r_amount (keep=client_swn b_r_income b_r_income_62
                     rename=(client_swn=swn));
    set tenant_costs;
    by client_swn;
    retain b_r_income 0 b_r_income_62;

    if first.client_swn then b_r_income = 0;

    b_r_income + amount;

    if last.client_swn then do;
        b_r_income_62 = b_r_income * 0.62;
        output;
    end;
run;

*-----------------------------------------------------------------------------;
* Non-accommodation payments, counted in full (Req 19.09).                    ;
*   - NON_ACCOMMODATION is also used in Section 10.                           ;
*   - Total is 0 when every amount is missing.                                ;
*-----------------------------------------------------------------------------;

data non_accommodation;
    set swffull.na_payments;
    where %extswf(&view_date.) and put(client_swn, all_swn.) = 'Y';
run;

proc sql;
    create table sum_nap as
        select client_swn as swn,
               coalesce(sum(amount), 0) as nap_income
            from non_accommodation
            group by client_swn
            order by swn;
quit;

************************************************************************************;
**** SECTION 5(D): SALS STUDENT REPORTED INCOME                                 ****;
**** - Selects current SALS study periods and applications                      ****;
**** - Derives current personal employment income as weekly net                 ****;
**** - Flags personal income changes within the period                          ****;
**** - Derives current approved Student Allowance assessments                   ****;
**** - Records every allowance start or rate change for AGA                     ****;
**** - Combines SALS income and allowance per case participant                  ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Current study period components for cohort clients.                         ;
*   - Type A, not ignored, ending on or after view date.                      ;
*-----------------------------------------------------------------------------;

data sals_study_period_components (keep=swn appl_seq stpc_seq sa_study_start
                                        sa_study_end efts prog_id intt_moe_id
                                        provider tertiary_ynu vos_status);
    set salsfull.study_period_components
        (where=(%extsals(&view_date.)
                and stpc_type = 'A'
                and ignore_programme_yn = 'N'
                and put(swn, all_swn.) = 'Y'
                and datepart(end_dt) >= "&view_date."d)
         keep=filedate repdate prsn_swn appl_seq start_date end_date vos_status
              stpc_type prog_id intt_moe_id tertiary_ynu student_id
              ignore_programme_yn efts withdrawal_dt seq
         rename=(prsn_swn=swn start_date=start_dt end_date=end_dt seq=stpc_seq));
    format sa_study_start sa_study_end date9.;

    sa_study_start = datepart(start_dt);
    sa_study_end = datepart(end_dt);
    provider = put(intt_moe_id, $l_pname.);
run;

%use_fmt(sals_study_period_components, swn, stpc, zeroobs=create);

*-----------------------------------------------------------------------------;
* Allowance applications for those clients.                                   ;
*   - AO: Allowance Only.                                                     ;
*   - AA: Allowance plus A-bursary.                                           ;
*   - AB: Allowance plus B-bursary.                                           ;
*   - Excludes incorrectly loaded and duplicate-person applications.          ;
*-----------------------------------------------------------------------------;

data sals_applications (keep=swn appl_seq appl_type closed_incorrectly_loaded_yn
                             appl_prsn_swn_dupl appl_rcpt_date);
    set salsfull.applications
        (where=(%extsals(&view_date.)
                and put(swn, stpc.) = "Y"
                and appl_type in ('AO', 'AA', 'AB')
                and closed_incorrectly_loaded_yn ^= "Y"
                and appl_prsn_swn_dupl = .)
         keep=filedate repdate prsn_swn seq appl_type appl_prsn_swn_dupl
              closed_incorrectly_loaded_yn closed_incomplete_yn appl_rcvd_date
         rename=(prsn_swn=swn seq=appl_seq));
    format appl_rcpt_date date9.;

    appl_rcpt_date = datepart(appl_rcvd_date);
run;

proc sort data=sals_study_period_components;
    by swn appl_seq;
run;

proc sort data=sals_applications;
    by swn appl_seq;
run;

*-----------------------------------------------------------------------------;
* Applications with a current study period.                                   ;
*-----------------------------------------------------------------------------;

data sals_current_apps;
    merge sals_applications (in=in_appl) sals_study_period_components (in=in_stpc);
    by swn appl_seq;

    if in_appl and in_stpc;
run;

%use_fmt(sals_current_apps, swn, curr_sal, zeroobs=create);

*-----------------------------------------------------------------------------;
* Personal income declared to SALS (income provider 1).                       ;
*   - Employment income only, other income can include FTC.                   ;
*-----------------------------------------------------------------------------;

data sals_income (keep=filedate repdate change_date swn income_provider income_1
                       income_2 i_start_date i_end_date employment_income);
    set salsfull.incomes
        (where=(put(swn, all_swn.) = "Y" and income_provider = "1")
         keep=filedate repdate prsn_swn income_provider income_1 income_2
              start_date end_date
         rename=(prsn_swn=swn start_date=i_start_dt end_date=i_end_dt));
    format i_start_date i_end_date change_date date9.;
    label employment_income = 'SALS Employment Income (Gross)';

    i_start_date = datepart(i_start_dt);
    i_end_date = datepart(i_end_dt);
    employment_income = income_1;
    change_date = datepart(filedate);
run;

proc sort data=sals_income;
    by swn change_date filedate i_start_date;
run;

*-----------------------------------------------------------------------------;
* Latest income per change date.                                              ;
*   - Excludes future declared incomes.                                       ;
*-----------------------------------------------------------------------------;

data sals_income_curr;
    set sals_income;
    where i_start_date <= "&view_date."d;
    by swn change_date filedate i_start_date;
    drop filedate repdate;

    if last.change_date;
run;

*-----------------------------------------------------------------------------;
* Flag each change in employment income per client.                           ;
*   - SALS_INCOME_CHANGES: every row, used in Section 10.                     ;
*   - SALS_INCOME_EXCL: changes since period start, for 5(E).                 ;
*-----------------------------------------------------------------------------;

data sals_income_changes sals_income_excl;
    set sals_income_curr;
    by swn;
    retain last_income;

    if first.swn then do;
        change = "Y";
        last_income = employment_income;
    end;

    if not first.swn then do;
        if last_income = employment_income then change = "N";
        else do;
            change = "Y";
            last_income = employment_income;
        end;
    end;

    output sals_income_changes;

    if change = "Y" and change_date >= "&start_period."d then
        output sals_income_excl;
run;

*-----------------------------------------------------------------------------;
* Current personal income as weekly net pay.                                  ;
*   - Latest record per client, still current at view date.                   ;
*-----------------------------------------------------------------------------;

data sals_income_curr_final;
    set sals_income_curr;
    by swn;
    attrib sals_personal_income length=8
           label='SALS: Personal Income Amount (Net)';

    if last.swn and i_end_date >= "&view_date."d;

    sals_personal_income = tax_M_week(employment_income);
run;

*-----------------------------------------------------------------------------;
* Student Allowance assessment periods for cohort clients.                    ;
*-----------------------------------------------------------------------------;

data sals_assessment_periods (keep=swn appl_seq assessment_date assessment_dt
                                   aspr_start_date aspr_end_date status
                                   quote_gross_rate quote_net_rate);
    set salsfull.assessment_periods
        (where=(%extsals(&view_date.) and put(swn, all_swn.) = "Y")
         keep=filedate repdate assm_appl_prsn_swn assm_appl_seq
              assm_assessment_date status quote_gross_rate quote_net_rate
              start_date end_date
         rename=(assm_appl_prsn_swn=swn assm_appl_seq=appl_seq
                 assm_assessment_date=assessment_dt start_date=aspr_start_dt
                 end_date=aspr_end_dt));
    format aspr_start_date aspr_end_date assessment_date date9.;

    aspr_start_date = datepart(aspr_start_dt);

    if aspr_end_dt ne . then aspr_end_date = datepart(aspr_end_dt);

    assessment_date = datepart(assessment_dt);
run;

proc sort data=sals_assessment_periods;
    by swn appl_seq assessment_date assessment_dt;
run;

*-----------------------------------------------------------------------------;
* Current approved assessments, in one pass.                                  ;
*   - Last assessment per application and assessment date.                    ;
*   - Current at its assessment date, no future assessments.                  ;
*   - Status A: Approved. Status R: Partially Approved.                       ;
*-----------------------------------------------------------------------------;

data sals_current_assessment_appr;
    set sals_assessment_periods;
    by swn appl_seq assessment_date assessment_dt;

    if last.assessment_date
       and aspr_end_date >= assessment_date
       and not (aspr_start_date > assessment_date)
       and status in ("A" "R");
run;

proc sort data=sals_current_assessment_appr;
    by swn assessment_date aspr_start_date;
run;

%let sals_rate_var = quote_net_rate;

%put NOTE: &=sals_rate_var;

*-----------------------------------------------------------------------------;
* Allowance start and rate change events (N3, v4/v5 review).                  ;
*   - CHANGE_DATE is set when an allowance starts or changes.                 ;
*   - A gap over 28 days counts as a new start.                               ;
*   - SALS_CURRENT_ASSESS_CHANGES: last assessment per SWN, for 5(E).         ;
*   - Last assessment may have no change date.                                ;
*   - Earlier changes would then be lost to AGA history.                      ;
*   - SALS_SA_CHANGE_EVENTS keeps every change, for Section 10(B).            ;
*   - This protects AGA acceptance criterion AC3.                             ;
*-----------------------------------------------------------------------------;

data sals_current_assess_changes
     sals_sa_change_events (keep=swn change_date);
    set sals_current_assessment_appr;
    by swn assessment_date aspr_start_date;
    retain old_end_date old_rate change_date;
    format change_date old_end_date date9.;

    if first.swn then do;
        change_date = assessment_date;
        old_end_date = aspr_end_date;
        old_rate = &sals_rate_var.;
    end;
    else if old_end_date < assessment_date - 28 then do;
        change_date = assessment_date;
        old_end_date = aspr_end_date;
        old_rate = &sals_rate_var.;
    end;
    else if old_rate ^= &sals_rate_var. then do;
        change_date = assessment_date;
        old_end_date = aspr_end_date;
        old_rate = &sals_rate_var.;
    end;
    else do;
        change_date = .;
        old_end_date = aspr_end_date;
        old_rate = &sals_rate_var.;
    end;

    if not missing(change_date) then output sals_sa_change_events;

    if last.swn then output sals_current_assess_changes;
run;

*-----------------------------------------------------------------------------;
* Current allowances, flagged unstable if changed this period.                ;
*   - SALS_CURRENT_SA_EXCL: allowances that changed this period.              ;
*-----------------------------------------------------------------------------;

data sals_current_sa_appr sals_current_sa_excl;
    set sals_current_assess_changes;
    length stable_sa $1;

    if aspr_end_date >= "&view_date."d;

    stable_sa = ifc(change_date <= "&start_period."d, 'Y', 'N');

    output sals_current_sa_appr;

    if stable_sa = "N" then output sals_current_sa_excl;
run;

*-----------------------------------------------------------------------------;
* SALS income and allowance per case participant.                             ;
*   - Both set to zero without a current application.                         ;
*-----------------------------------------------------------------------------;

data sals_final_output;
    merge all_caseparticipant (in=in_target keep=swn applicationrole)
          sals_income_curr_final (keep=swn sals_personal_income)
          sals_current_sa_appr (keep=swn &sals_rate_var.);
    by swn;
    attrib sals_current_app length=$1
           label='SALS: Current Allowance Application';
    attrib sals_allowance length=8
           label='SALS: Student Allowance Net Amount';

    if in_target;

    sals_current_app = ifc(put(swn, curr_sal.) = 'Y', 'Y', 'N');
    sals_allowance = &sals_rate_var.;

    if sals_current_app ne 'Y' then do;
        sals_personal_income = 0;
        sals_allowance = 0;
    end;
run;

************************************************************************************;
**** SECTION 5(E): SWN BASED EXCLUSIONS                                         ****;
**** - Unchanged: AGA decision D5 deferred                                      ****;
**** - AGA SRTE rows inside the window still exclude the case                   ****;
**** - Excludes CCS, SRTE or INCM changes this period                           ****;
**** - Excludes Residential Support Service (supp 830) clients                  ****;
**** - Excludes SALS income or allowance changes this period                    ****;
**** - Builds EXCLUDED_SWNS and SWN_EXC_CASEID formats                          ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* CCS changes this period, from the 5(A) CCS extract.                         ;
*   - Effective since period start, or replaced since period start.           ;
*-----------------------------------------------------------------------------;

data ccs_exclu (keep=swn swn2 srvst maints filedate repdate effdt statsind temp);
    set ccs_cohort;
    where (%extswf(&view_date.) and effdt ge "&start_period."d)
       or "&start_period."d le datepart(repdate);
run;

*-----------------------------------------------------------------------------;
* INCM changes effective since period start.                                  ;
*   - WORK INCM already holds view-date cohort records.                       ;
*-----------------------------------------------------------------------------;

data incm_now_exc;
    set incm (where=(serv not in ('040' '340' '044' '344')
                     and incst in ('1')
                     and effdt ge "&start_period."d));
run;

*-----------------------------------------------------------------------------;
* Residential Support Service (supplement 830) clients.                       ;
*   - Current, suspended or expired.                                          ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.ssup (where=(%extswf(&view_date.)
                                    and put(swn, all_swn.) = 'Y'
                                    and srvst in ('3' '4' '5')
                                    and supp = "830"))
          out=ssup (drop=repdate filedate maints);
    by swn serv;
run;

data prntsupo;
    merge active_sben (in=in_sben) ssup (in=in_ssup);
    by swn serv;

    if in_sben and in_ssup;
run;

*-----------------------------------------------------------------------------;
* All excluded SWNs and their cases.                                          ;
*   - SRTE_ALL_EXC comes from the 5(B) SRTE pass.                             ;
*   - SALS_INCOME_EXCL: SALS personal income changes.                         ;
*   - SALS_CURRENT_SA_EXCL: SALS Student Allowance changes.                   ;
*-----------------------------------------------------------------------------;

data exclusions_swn;
    set ccs_exclu (keep=swn)
        srte_all_exc (keep=swn)
        incm_now_exc (keep=swn)
        prntsupo (keep=swn)
        sals_income_excl (keep=swn)
        sals_current_sa_excl (keep=swn);
run;

%use_fmt(exclusions_swn, swn, excluded_swns);
%use_fmt(all_caseparticipant(where=(put(swn, excluded_swns.) = "Y")),
         caseid, swn_exc_caseid);

************************************************************************************;
**** SECTION 5(F): CIRP CLIENTS                                                 ****;
**** - Selects current CIRP supplement 835 records for the cohort               ****;
**** - Pay reason codes 548 to 551 only                                         ****;
**** - Weekly rate WKLYRT is renamed to CIRP                                    ****;
************************************************************************************;

data cirp_supp_details (rename=(wklyrt=cirp));
    set %extract_replica(swffull, ssup, &view_date.,
                         keep=filedate repdate maints swn srvst serv supp chgdt
                              wklyrt payrsncde,
                         where=%str(and srvst = "3"
                                    and put(swn, all_swn.) = 'Y'
                                    and (supp = "835"
                                         and payrsncde in ("548", "549", "550",
                                                           "551"))));
run;

proc sort data=cirp_supp_details;
    by swn;
run;

************************************************************************************;
**** SECTION 6(A): EXTRACT INCOME FROM CMS EVIDENCE DET TABLES                  ****;
**** - Reads five CMS evidence tables for cohort participants                   ****;
**** - INCOME_DET_ALL: active evidence, also used for AGA history               ****;
**** - Keeps the latest piece per succession, current at period end             ****;
**** - Asset, other income, wages: weekly totals per participant                ****;
**** - FTC and MFTC: latest piece per participant                               ****;
**** - EXCLUSIONS_DET: participants whose income amount changed recently        ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* MACRO EXTRACT_CMS_EVIDENCES                                                 ;
*   - Loops over DET6, DET15, DET37, DET38 and DET39 tables.                  ;
*   - DET is the short table name, for example D6_ASSET.                      ;
*   - INCOME_DET_ALL: evidence active at the view date.                       ;
*   - INCOME_DET_SUMMED: weekly totals for D6, D15 and D37.                   ;
*   - INCOME_DET_LAST: latest piece for D38 and D39.                          ;
*   - EXCLUSIONS_DET: income amount changed since period start.               ;
*   - Each source table is read twice per run.                                ;
*   - No parameters. Replaces several WORK datasets per table.                ;
*-----------------------------------------------------------------------------;

%macro extract_cms_evidences;
    %local table1 table2 table3 table4 table5
           short_name_table1 short_name_table2 short_name_table3
           short_name_table4 short_name_table5
           income_variable1 income_variable2 income_variable3
           income_variable4 income_variable5 income_variable1_1
           freq_variable1 freq_variable2 freq_variable3
           loop_counter tbl short inc_var freq_var;

    %*------------------------------------------------------------------------;
    %* Source tables, short names, income and frequency columns.              ;
    %*   - D6 assets also sum ASSETSVALUE alongside weekly income.            ;
    %*   - Only D6, D15 and D37 have a frequency column.                      ;
    %*------------------------------------------------------------------------;

    %let table1 = DET6_P_ASSET_CMS;
    %let table2 = DET15_P_OTHER_INCOME_CMS;
    %let table3 = DET37_P_WAGES_AND_SALARY_CMS;
    %let table4 = DET38_P_FAM_TAX_CREDIT_CMS;
    %let table5 = DET39_P_MIN_FAMTAX_CREDIT_CMS;

    %let short_name_table1 = D6_ASSET;
    %let short_name_table2 = D15_OTHER_INCOME;
    %let short_name_table3 = D37_WAGES_SALARY;
    %let short_name_table4 = D38_FTC;
    %let short_name_table5 = D39_MFTC;

    %let income_variable1 = weeklyincome;
    %let income_variable1_1 = assetsvalue;
    %let income_variable2 = otherincome;
    %let income_variable3 = wagesorsalary;
    %let income_variable4 = amountofftcreceived;
    %let income_variable5 = minimumftc;

    %let freq_variable1 = assetincomefrequency;
    %let freq_variable2 = otherincomefrequency;
    %let freq_variable3 = wagesorsalaryfrequency;

    %do loop_counter = 1 %to 5;
        %let tbl = &&table&loop_counter.;
        %let short = &&short_name_table&loop_counter.;
        %let inc_var = &&income_variable&loop_counter.;

        %put NOTE: [extract_cms_evidences] Executing &loop_counter.: &tbl. (&short.);

        %*--------------------------------------------------------------------;
        %* Latest active evidence income details for all participants.        ;
        %*   - First piece of evidence has a blank EFFECTIVEFROM date.        ;
        %*   - Its evidence start date is used instead.                       ;
        %*   - Source read 1 of 2.                                            ;
        %*--------------------------------------------------------------------;

        data income_&short._all;
            set ipvwaifa.&tbl.;
            where datepart(effective_datetime) <= "&view_date."d
              and datepart(expiry_datetime) >= "&view_date."d
              and upcase(statuscode) = "EDS1"
              and put(caseparticipantroleid, $all_caseparticipant.) = 'Y';

            if evidence_effectivefrom = . then
                evidence_effectivefrom = evidence_start_date;
        run;

        proc sort data=income_&short._all;
            by caseparticipantroleid successionid evidence_effectivefrom
               evidence_start_date;
        run;

        %*--------------------------------------------------------------------;
        %* Latest piece of evidence per succession.                           ;
        %*   - Excludes successions that ended before period end.             ;
        %*   - 08AUG2015 migration work-around (Craig Dixon).                 ;
        %*   - Output stays in participant order.                             ;
        %*--------------------------------------------------------------------;

        data income_&short. (drop=evidenceid evidencetype evidence_start_date
                                  evidence_end_date evidenceactivationdate
                                  receiveddate statuscode participantid
                                  effective_datetime expiry_datetime
                                  audit_update_datetime audit_update_id
                                  audit_insert_datetime audit_insert_id);
            set income_&short._all;
            by caseparticipantroleid successionid evidence_effectivefrom
               evidence_start_date;

            if last.successionid
               and evidence_end_date >= "&end_period."d
               and evidence_effectivefrom > "08aug2015"d;
        run;

        %if &loop_counter. <= 3 %then %do;
            %let freq_var = &&freq_variable&loop_counter.;

            %*----------------------------------------------------------------;
            %* D6, D15 and D37 can have several active pieces.                ;
            %*   - Each amount is standardised to weekly, then summed.        ;
            %*   - INPF1 weekly, INPF2 fortnightly, INPF3 monthly.            ;
            %*   - INPF4 annual, INPF5 quarterly.                             ;
            %*   - Missing frequency is treated as weekly.                    ;
            %*   - Input is already in participant order, so no sort.         ;
            %*----------------------------------------------------------------;

            data income_&short._summed;
                retain &inc_var._summed
                       %if &loop_counter. = 1 %then %do; &income_variable1_1._summed %end;
                       ;
                set income_&short.;
                by caseparticipantroleid;

                select (upcase(&freq_var.));
                    when ('INPF1') &inc_var._standard = &inc_var.;
                    when ('INPF2') &inc_var._standard = &inc_var. / 2;
                    when ('INPF3') &inc_var._standard = &inc_var. / 4.33;
                    when ('INPF4') &inc_var._standard = &inc_var. / 52;
                    when ('INPF5') &inc_var._standard = &inc_var. / 13;
                    when ('') &inc_var._standard = &inc_var.;
                    otherwise;
                end;

                if first.caseparticipantroleid then do;
                    &inc_var._summed = &inc_var._standard;
                    %if &loop_counter. = 1 %then %do;
                        &income_variable1_1._summed = &income_variable1_1.;
                    %end;
                end;
                else do;
                    &inc_var._summed + &inc_var._standard;
                    %if &loop_counter. = 1 %then %do;
                        &income_variable1_1._summed + &income_variable1_1.;
                    %end;
                end;

                if last.caseparticipantroleid then output;
            run;
        %end;

        %if &loop_counter. >= 4 %then %do;
            %*----------------------------------------------------------------;
            %* FTC and MFTC: keep only the last piece per participant.        ;
            %*----------------------------------------------------------------;

            proc sort data=income_&short.;
                by caseparticipantroleid evidence_effectivefrom;
            run;

            data income_&short._last;
                set income_&short.;
                by caseparticipantroleid evidence_effectivefrom;

                if last.caseparticipantroleid then output;
            run;
        %end;

        %*--------------------------------------------------------------------;
        %* Participants with an evidence change in the last N weeks.          ;
        %*   - Effective since period start and still active.                 ;
        %*   - WHERE filters during the read. Source read 2 of 2.             ;
        %*--------------------------------------------------------------------;

        data exclusion_&short. (drop=caseid evidenceid evidencetype
                                     evidence_start_date evidence_end_date
                                     evidenceactivationdate receiveddate
                                     evidence_effectivefrom statuscode
                                     correctionsetid participantid
                                     effective_datetime expiry_datetime
                                     audit_update_datetime audit_update_id
                                     audit_insert_datetime audit_insert_id);
            set ipvwaifa.&tbl.;
            where coalesce(evidence_effectivefrom, evidence_start_date)
                      >= "&start_period."d
              and datepart(expiry_datetime) >= "&view_date."d
              and upcase(statuscode) = "EDS1"
              and put(caseparticipantroleid, $all_caseparticipant.) = 'Y';
        run;

        %*--------------------------------------------------------------------;
        %* Only exclude where the income amount itself changed.               ;
        %*   - A description-only change does not exclude.                    ;
        %*   - Checks active pieces from INCOME_DET_ALL, already sorted.      ;
        %*   - Flags any piece differing from the previous one.               ;
        %*--------------------------------------------------------------------;

        %use_fmt(exclusion_&short., caseparticipantroleid, caseparticipantroleid_one);
        %use_fmt(exclusion_&short., successionid, successionid_one);

        data exc_check_&short.;
            set income_&short._all
                (where=(put(caseparticipantroleid, $caseparticipantroleid_one.) = 'Y'
                        and put(successionid, $successionid_one.) = 'Y'));
            by caseparticipantroleid successionid evidence_effectivefrom;

            change_flag = 0;
            lag_&inc_var. = lag(&inc_var.);

            if not first.successionid and lag_&inc_var. ne &inc_var. then
                change_flag = 1;
        run;

        %use_fmt(exc_check_&short.(where=(change_flag = 1)),
                 caseparticipantroleid, caseparticipantroleid_three);

        data exclusions_&short.;
            set exclusion_&short.;
            where put(caseparticipantroleid, $caseparticipantroleid_three.) = 'Y';
        run;
    %end;
%mend extract_cms_evidences;

%extract_cms_evidences;

************************************************************************************;
**** SECTION 6(B): CASEPARTICIPANTROLEID BASED EXCLUSIONS                       ****;
**** - Combines all evidence exclusions into one participant list               ****;
**** - Builds EXCLUDED_CASEPARTICIPANTS and CP_EXC_CASEID formats               ****;
**** - Splits other income into SAL, CIRP and remaining                         ****;
**** - CIRP other income is saved to HSGDAY                                     ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* All participants excluded by an evidence change.                            ;
*-----------------------------------------------------------------------------;

data exclusions_cp;
    set exclusions_d15_other_income (keep=caseparticipantroleid)
        exclusions_d37_wages_salary (keep=caseparticipantroleid)
        exclusions_d38_ftc (keep=caseparticipantroleid)
        exclusions_d39_mftc (keep=caseparticipantroleid)
        exclusions_d6_asset (keep=caseparticipantroleid);
run;

%use_fmt(exclusions_cp, caseparticipantroleid, excluded_caseparticipants);
%use_fmt(all_caseparticipant(where=(put(caseparticipantroleid,
                                        $excluded_caseparticipants.) = "Y")),
         caseid, cp_exc_caseid);

%put NOTE: SAL_Regex=%superq(sal_regex);

*-----------------------------------------------------------------------------;
* Remove SAL and CIRP from CMS other income evidence.                         ;
*   - SAL: details match the SAL_REGEX pattern.                               ;
*   - Pattern is compiled once, on the first row.                             ;
*   - CIRP: details mention income relief, CIRP or IRP.                       ;
*   - Remaining other income goes to INCOME_D15_OTHER_INCOME_MIN.             ;
*-----------------------------------------------------------------------------;

data income_d15_other_income_min
     income_d15_oth_inc_sals
     hsgday.income_d15_oth_inc_cirp;
    set income_d15_other_income_summed;
    retain regex;
    drop regex flag_sal flag_cirp;

    if _n_ = 1 then regex = prxparse("/&sal_regex./io");

    flag_sal = prxmatch(regex, otherincomedetails);

    flag_cirp = (index(upcase(otherincomedetails), 'INCOME RELIEF') > 0
                 or index(upcase(otherincomedetails), 'CIRP') > 0
                 or index(otherincomedetails, 'IRP') > 0);

    if flag_sal then output income_d15_oth_inc_sals;
    else if flag_cirp = 1 then output hsgday.income_d15_oth_inc_cirp;
    else output income_d15_other_income_min;
run;

************************************************************************************;
**** SECTION 7(A): BOARDER INCOME                                               ****;
**** - Reads DET16 board payment evidence once for the cohort                   ****;
**** - Excludes cases with boarder evidence changes this period                 ****;
**** - Keeps the latest current piece per succession                            ****;
**** - Sums all board income per case                                           ****;
**** - Board income at 62 percent, excluding two largest payments               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* DET16 board payment evidence for cohort cases, read once.                   ;
*   - Active (EDS1) and not expired at the view date.                         ;
*   - Either changed since period start, or effective by view date.           ;
*   - Blank EFFECTIVEFROM takes the evidence start date.                      ;
*-----------------------------------------------------------------------------;

data det16_cohort;
    set ipvwaifa.det16_p_board_payment_cms;
    where upcase(statuscode) = "EDS1"
      and put(caseid, $all_case.) = 'Y'
      and datepart(expiry_datetime) >= "&view_date."d
      and (coalesce(evidence_effectivefrom, evidence_start_date) >= "&start_period."d
           or datepart(effective_datetime) <= "&view_date."d);

    if evidence_effectivefrom = . then
        evidence_effectivefrom = evidence_start_date;
run;

*-----------------------------------------------------------------------------;
* Cases with a boarder evidence change this period.                           ;
*-----------------------------------------------------------------------------;

data exclusions_boarders;
    set det16_cohort;
    where evidence_effectivefrom >= "&start_period."d;
run;

%use_fmt(exclusions_boarders, caseid, excluded_boarders);

*-----------------------------------------------------------------------------;
* Board payment evidence effective at the view date.                          ;
*   - Cohort cases without a boarder exclusion.                               ;
*   - BOARDERS_ALL is also used in Section 10.                                ;
*-----------------------------------------------------------------------------;

proc sort data=det16_cohort (where=(datepart(effective_datetime) <= "&view_date."d
                                    and put(caseid, $excluded_boarders.) ne 'Y'))
          out=boarders_all;
    by caseid successionid evidence_effectivefrom evidence_start_date;
run;

*-----------------------------------------------------------------------------;
* Latest piece per succession, still current at period end.                   ;
*-----------------------------------------------------------------------------;

data boarders (drop=evidenceid evidencetype evidence_start_date evidence_end_date
                    evidenceactivationdate receiveddate evidence_effectivefrom
                    statuscode correctionsetid participantid effective_datetime
                    expiry_datetime audit_update_datetime audit_update_id
                    audit_insert_datetime audit_insert_id);
    set boarders_all;
    by caseid successionid evidence_effectivefrom evidence_start_date;

    if last.successionid and evidence_end_date >= "&end_period."d;
run;

proc sort data=boarders;
    by caseid descending amountpaid;
run;

*-----------------------------------------------------------------------------;
* Board income per case.                                                      ;
*   - ALL_BOARD_INCOME: all board income summed.                              ;
*   - SUM_BOARD_INCOME_62: 62 percent, excluding two largest payments.        ;
*   - A2 (v6 log): production retained a misspelt variable name.              ;
*   - VARINITCHK=ERROR stopped the step, so it was removed.                   ;
*   - SUM_BOARD_INCOME_62 is recalculated per row, no RETAIN needed.          ;
*   - Output is in CASEID order.                                              ;
*-----------------------------------------------------------------------------;

data boarders_income (drop=amountpaid count sum_except_first_two);
    set boarders;
    by caseid descending amountpaid;
    retain all_board_income sum_except_first_two;

    count + 1;
    all_board_income = sum(all_board_income, amountpaid);

    if first.caseid then do;
        count = 1;
        all_board_income = amountpaid;
        sum_except_first_two = 0;
    end;

    if count > 2 then sum_except_first_two = sum_except_first_two + amountpaid;

    sum_board_income_62 = sum_except_first_two * 0.62;

    if last.caseid then output;
run;

************************************************************************************;
**** SECTION 7(A1): RENT PAYMENT (Req 19.03)                                    ****;
**** - Links MSDDET44 rent evidence to cohort cases and SWNs                    ****;
**** - Keeps the latest rent evidence version per participant                   ****;
**** - Converts character rent amounts, counting non-numeric values             ****;
**** - Combines board and rent income per case                                  ****;
**** - Board and rent income counted at 62 percent                              ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* MSDDET44 rent evidence at the extract date.                                 ;
*-----------------------------------------------------------------------------;

data rental_prty;
    set curcfull.msddet44;
    where %extcurc(&extdate.);
run;

%use_hash(dataset=rental_prty, functionname=use_evidenceid,
          varname=evidenceid, charnum=$);

*-----------------------------------------------------------------------------;
* Evidence descriptors for that rent evidence, cohort cases only.             ;
*   - Limiting to the cohort shrinks every later lookup.                      ;
*   - Section 10 drops non-cohort rows, so results are unchanged.             ;
*   - H3: v5 renamed FILEDATE here, but KEEP= dropped it.                     ;
*   - The rename only raised a WARNING (review L12).                          ;
*   - Removed, because DKROCOND=ERROR would stop the step.                    ;
*-----------------------------------------------------------------------------;

data evidencedescriptor_te (keep=effectivefrom evidenceactivationdate
                                 receiveddate relatedid caseid correctionsetid
                                 participantid statuscode successionid);
    set curcfull.evidencedescriptor;
    where %extcurc(&extdate.)
      and evidencetype = 'MSDDET44'
      and put(caseid, $all_case.) = 'Y';

    if use_evidenceid(relatedid) = 0;
run;

%use_hash(dataset=evidencedescriptor_te, functionname=use_caseid,
          varname=caseid, charnum=$);

*-----------------------------------------------------------------------------;
* Primary case participant roles for those cases.                             ;
*-----------------------------------------------------------------------------;

data caseparticipantrole_te;
    set curcfull.caseparticipantrole;
    where %extcurc(&extdate.)
      and upcase(typecode) in ('PRI')
      and upcase(recordstatus) = 'RST1';
    keep caseparticipantroleid caseid typecode participantroleid;

    if use_caseid(caseid) = 0;
run;

%use_hash(dataset=caseparticipantrole_te, functionname=use_roleid,
          varname=participantroleid, charnum=$);

*-----------------------------------------------------------------------------;
* SWN for each concern role.                                                  ;
*   - SWN set only when the alternate ID is all digits.                       ;
*-----------------------------------------------------------------------------;

data concernrole_te;
    set curcfull.concernrole;
    where %extcurc(&extdate.);
    keep swn concernroleid;

    if use_roleid(concernroleid) = 0;

    primaryalternateid = compress(primaryalternateid, '-');

    if anyalpha(primaryalternateid) = 0 then
        swn = input(primaryalternateid, 18.);
run;

*-----------------------------------------------------------------------------;
* Rent evidence with case, participant role and SWN.                          ;
*   - Active evidence (EDS1) only.                                            ;
*   - RENTAL_PROPERTIES is also used in Section 10.                           ;
*-----------------------------------------------------------------------------;

proc sql;
    create table rental_properties as
        select rep.*,
               evid.relatedid,
               evid.caseid,
               evid.effectivefrom,
               evid.evidenceactivationdate,
               evid.receiveddate,
               evid.correctionsetid,
               evid.participantid,
               evid.statuscode,
               evid.successionid,
               cppr.caseparticipantroleid,
               cppr.participantroleid,
               role.swn,
               role.concernroleid
            from rental_prty as rep
                 left join evidencedescriptor_te as evid
                 on rep.evidenceid = evid.relatedid
                 left join caseparticipantrole_te as cppr
                 on cppr.caseid = evid.caseid
                 left join concernrole_te as role
                 on role.concernroleid = cppr.participantroleid
            where statuscode = 'EDS1';
quit;

proc sort data=rental_properties;
    by swn participantid caseid descending versionno;
run;

*-----------------------------------------------------------------------------;
* Latest rent evidence version per SWN and participant.                       ;
*   - Cohort cases only.                                                      ;
*-----------------------------------------------------------------------------;

data rent_income_cms;
    set rental_properties;
    by swn participantid caseid descending versionno;

    if first.participantid and put(caseid, $all_case.) = 'Y';
run;

proc sort data=rent_income_cms;
    by caseid caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* Combine board and rent income per case.                                     ;
*   - New rule for boarder payments, 02MAR2026.                               ;
*   - Known issue: may give several rows per case.                            ;
*   - Awaiting a business decision. Leave as is.                              ;
*   - B1 (v6 log): CASEID lengths differ between DET16 and descriptors.       ;
*   - LENGTH sets CASEID to 50, as used elsewhere.                            ;
*   - Both inputs are 50 or shorter, clearing the BY warning.                 ;
*   - C2 (v6 log, standards §10.3): AMOUNTPAID_ is character.                 ;
*   - Converted explicitly. Non-numeric values become missing.                ;
*   - Non-numeric values are counted as data quality issues.                  ;
*   - First 20 are written to the log as WARNINGs.                            ;
*-----------------------------------------------------------------------------;

%global rent_amt_invalid_cnt;
%let rent_amt_invalid_cnt = 0;

data merge_b_r (drop=amountpaid_ rent_amt_invalid_cnt);
    length caseid $50;
    merge boarders_income (keep=caseid all_board_income)
          rent_income_cms (keep=caseid amountpaid_)
          end=last_row;
    by caseid;

    all_rent_income = input(amountpaid_, ?? best32.);

    if not missing(amountpaid_) and missing(all_rent_income) then do;
        rent_amt_invalid_cnt + 1;

        if rent_amt_invalid_cnt <= 20 then
            put 'WARNING: DQ - CMS rent amount is not numeric, treated as missing: '
                caseid= amountpaid_=;
    end;

    sum_board_rent = sum(all_board_income, all_rent_income);
    sum_board_rent_62 = sum_board_rent * 0.62;

    if last_row then
        call symputx('rent_amt_invalid_cnt', rent_amt_invalid_cnt, 'G');
run;

%put NOTE: C2 - CMS rent amounts not numeric (treated as missing): &=rent_amt_invalid_cnt;

************************************************************************************;
**** SECTION 7(B): APPLY EXCLUSION RULES                                        ****;
**** - Milestones ended this period, or ending soon                             ****;
**** - Register eligibility checked this period                                 ****;
**** - IRR amount or calculation reason changed this period                     ****;
**** - Builds EXCLUDED_IRR_CHANGEREASON format                                  ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Milestones ending in or near the period.                                    ;
*   - Actual end within the last N weeks.                                     ;
*   - Or expected end within X days of the report.                            ;
*-----------------------------------------------------------------------------;

data exclusions_milestone;
    set curcfull.milestonedelivery;
    where put(caseid, $all_case.) = 'Y'
      and ("&start_period."d le datepart(actualenddate) le "&view_date."d
           or "&view_date."d le datepart(expectedenddate) le "&next_n_days."d);
run;

*-----------------------------------------------------------------------------;
* Check Eligibility (Register) applied in the N week period.                  ;
*   - Latest decision per case, filed within the period.                      ;
*-----------------------------------------------------------------------------;

proc sort data=curcfull.casedecision (where=(%extcurc(&end_period.)
                                             and put(caseid, $all_case.) = 'Y'
                                             and upcase(initreasoncode) = "CDIR1"))
          out=casedecisions_all;
    by caseid filedate;
run;

data exclusions_reg_eligibility (keep=caseid casedecisionid filedate);
    set casedecisions_all;
    by caseid filedate;

    if last.caseid
       and "&start_period."d le datepart(filedate) le "&end_period."d;
run;

*-----------------------------------------------------------------------------;
* IRR amount evidence changed within the N week period.                       ;
*   - WHERE filters during the read, only CASEID is kept.                     ;
*-----------------------------------------------------------------------------;

data exclusions_irr_amount (keep=caseid);
    set ipvwaifa.det26_c_inc_rel_rent_cms (keep=caseid evidence_effectivefrom
                                                evidence_start_date
                                                effective_datetime
                                                expiry_datetime statuscode);
    where coalesce(evidence_effectivefrom, evidence_start_date) >= "&start_period."d
      and datepart(effective_datetime) le "&view_date."d
      and datepart(expiry_datetime) >= "&view_date."d
      and upcase(statuscode) = "EDS1"
      and put(caseid, $all_case.) = 'Y';
run;

*-----------------------------------------------------------------------------;
* IRR calculation reason changed within the N week period.                    ;
*   - WHERE filters during the read, only CASEID is kept.                     ;
*-----------------------------------------------------------------------------;

data exclusions_irr_cal_reason (keep=caseid);
    set ipvwaifa.det41_c_irr_calc_reason_cms (keep=caseid evidence_effectivefrom
                                                   evidence_start_date
                                                   effective_datetime
                                                   expiry_datetime statuscode);
    where coalesce(evidence_effectivefrom, evidence_start_date) >= "&start_period."d
      and datepart(effective_datetime) le "&view_date."d
      and datepart(expiry_datetime) >= "&view_date."d
      and upcase(statuscode) = "EDS1"
      and put(caseid, $all_case.) = 'Y';
run;

%use_fmt(exclusions_irr_cal_reason, caseid, excluded_irr_changereason);

************************************************************************************;
**** SECTION 7(C): CASEID BASED EXCLUSIONS                                      ****;
**** - Combines all case-level exclusions into one list                         ****;
**** - Builds EXC_CASEID format                                                 ****;
************************************************************************************;

data exclusions_caseid;
    set exclusions_boarders (keep=caseid)
        exclusions_milestone (keep=caseid)
        exclusions_reg_eligibility (keep=caseid)
        exclusions_irr_amount (keep=caseid)
        exclusions_irr_cal_reason (keep=caseid);
run;

%use_fmt(exclusions_caseid, caseid, exc_caseid);

************************************************************************************;
**** SECTION 8(A): MERGE INCOME INTO CASE AND APPLY HIERARCHY RULES             ****;
**** - Removes participants in excluded cases                                   ****;
**** - Combines all SWIFTT income sources per SWN                               ****;
**** - Adds CMS evidence income per case participant                            ****;
**** - Benefit recipients: SWIFTT income kept, CMS income zeroed                ****;
**** - Others: CMS income kept, SWIFTT income zeroed                            ****;
**** - SWIFTT FTC preferred, CCS only without other income                      ****;
**** - Sums income per case and primary SWN                                     ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* SWIFTT, SALS, CIRP, TENTI and NAP income per SWN.                           ;
*   - Participants in cases not excluded by any rule.                         ;
*   - SWN, case participant and case-level exclusions.                        ;
*   - ALL_CASEPARTICIPANT is already sorted by SWN (Section 4).               ;
*-----------------------------------------------------------------------------;

data all_swn_income;
    merge all_caseparticipant (in=in_participant
                               where=(put(caseid, $swn_exc_caseid.) ne "Y"
                                      and put(caseid, $cp_exc_caseid.) ne "Y"
                                      and put(caseid, $exc_caseid.) ne "Y"))
          inclusions_ccs (keep=swn ccs_income)
          benefit_sum_now (keep=swn paidn ftcpaid)
          ben_incm (keep=swn incomeg_now_all new_incomeg_now_all incomeg_now_ern
                         incomeg_now_sup incomeg_now_oth incomeg_now_acc
                         incomeg_now_ope incomeg_now_csreg incomeg_now_cspriv
                         incomeg_now_cspart incomeg_now_renpor)
          income_sum_now_int (keep=swn incomeg_now_int)
          income_sum_now_div (keep=swn incomeg_now_div)
          income_sum_now_asset (keep=swn incomeg_now_asset)
          sals_final_output (keep=swn sals_personal_income sals_allowance
                                  sals_current_app)
          cirp_supp_details (keep=swn cirp)
          sum_b_r_amount (keep=swn b_r_income b_r_income_62)
          sum_nap (keep=swn nap_income);
    by swn;

    if in_participant;
run;

proc sort data=all_swn_income;
    by caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* Add CMS evidence income per case participant.                               ;
*-----------------------------------------------------------------------------;

data all_swn_cp_income;
    merge all_swn_income (in=in_participant)
          income_d6_asset_summed (keep=caseparticipantroleid weeklyincome_summed
                                       assetsvalue_summed)
          income_d15_other_income_min (keep=caseparticipantroleid
                                            otherincome_summed)
          income_d37_wages_salary_summed (keep=caseparticipantroleid
                                               wagesorsalary_summed)
          income_d38_ftc_last (keep=caseparticipantroleid amountofftcreceived)
          income_d39_mftc_last (keep=caseparticipantroleid minimumftc);
    by caseparticipantroleid;

    if in_participant;

    *-------------------------------------------------------------------------;
    * Income source hierarchy.                                                ;
    *   - Signatories, applicants and partners on a current benefit.          ;
    *   - Benefit not a listed service, NZS, VP or missing.                   ;
    *   - Those take SWIFTT income, and CMS income is zeroed.                 ;
    *   - Everyone else takes CMS income, SWIFTT income zeroed.               ;
    *-------------------------------------------------------------------------;

    if applicationrole in ("MSDAPROLE5", "MSDAPROLE1", "MSDAPROLE2")
       and serv not in ('030' '330' '050' '350' '600' '601' '610' '115' '125'
                        '040' '340' '044' '344' '366' '666' '367' '667' '180'
                        '181' '')
       and srvst in ('3' '4' '5') then do;
        weeklyincome_summed = 0;
        otherincome_summed = 0;
        wagesorsalary_summed = 0;
        assetsvalue_summed = 0;
    end;
    else do;
        incomeg_now_all = 0;
        new_incomeg_now_all = 0;
        incomeg_now_ern = 0;
        incomeg_now_int = 0;
        incomeg_now_div = 0;
        incomeg_now_sup = 0;
        incomeg_now_oth = 0;
        incomeg_now_acc = 0;
        incomeg_now_ope = 0;
        incomeg_now_asset = 0;
        incomeg_now_csreg = 0;
        incomeg_now_cspriv = 0;
        incomeg_now_cspart = 0;
        incomeg_now_renpor = 0;
    end;

    *-------------------------------------------------------------------------;
    * Prefer SWIFTT FTC over CMS FTC.                                         ;
    *-------------------------------------------------------------------------;

    if ftcpaid not in (. 0) then amountofftcreceived = 0;

    *-------------------------------------------------------------------------;
    * CCS income counts only when there is no other income.                   ;
    *-------------------------------------------------------------------------;

    if sum(paidn, new_incomeg_now_all, otherincome_summed, wagesorsalary_summed) > 0
        then ccs_income = 0;
run;

*-----------------------------------------------------------------------------;
* Total income per case and primary SWN.                                      ;
*-----------------------------------------------------------------------------;

proc summary data=work.all_swn_cp_income chartype nway;
    class caseid primary_swn primary_swn_type / order=unformatted ascending;
    var ccs_income cirp paidn ftcpaid incomeg_now_all new_incomeg_now_all
        incomeg_now_ern incomeg_now_int incomeg_now_div incomeg_now_sup
        incomeg_now_oth incomeg_now_renpor incomeg_now_acc incomeg_now_ope
        incomeg_now_csreg incomeg_now_cspriv incomeg_now_cspart
        incomeg_now_asset sals_personal_income sals_allowance
        weeklyincome_summed assetsvalue_summed otherincome_summed
        wagesorsalary_summed amountofftcreceived minimumftc b_r_income
        b_r_income_62 nap_income;
    output out=total_swn_cp_income (drop=_:) sum()= / ways inherit;
run;

*-----------------------------------------------------------------------------;
* Add case details and board income.                                          ;
*   - Missing summary totals are set to zero first.                           ;
*   - Then assess asset income and build the income baskets.                  ;
*-----------------------------------------------------------------------------;

data all_income (drop=i);
    merge total_swn_cp_income (in=in_total)
          case_info
          boarders_income (keep=caseid all_board_income sum_board_income_62)
          merge_b_r (keep=caseid sum_board_rent sum_board_rent_62);
    by caseid;

    array summary_vars{*} primary_swn ccs_income cirp paidn ftcpaid
                          incomeg_now_all new_incomeg_now_all incomeg_now_ern
                          incomeg_now_int incomeg_now_div incomeg_now_sup
                          incomeg_now_oth incomeg_now_renpor incomeg_now_acc
                          incomeg_now_ope incomeg_now_csreg incomeg_now_cspriv
                          incomeg_now_cspart incomeg_now_asset
                          sals_personal_income sals_allowance
                          weeklyincome_summed assetsvalue_summed
                          otherincome_summed wagesorsalary_summed
                          amountofftcreceived minimumftc b_r_income
                          b_r_income_62 nap_income;

    if in_total;

    *-------------------------------------------------------------------------;
    * Missing summary totals become zero.                                     ;
    *   - Only summary variables, not case or board fields.                   ;
    *   - PRIMARY_SWN is included, matching the previous zero-fill.           ;
    *-------------------------------------------------------------------------;

    do i = 1 to dim(summary_vars);
        if summary_vars{i} = . then summary_vars{i} = 0;
    end;

    ********************************************************************************;
    **** SECTION 8(B): ASSET INCOME ASSESSMENT                                  ****;
    **** - Asset threshold depends on household type                            ****;
    **** - Assets above threshold earn the higher of actual or deemed           ****;
    **** - Builds old and new boarder rule income baskets                       ****;
    **** - SWIFTT board and rent preferred over CMS                             ****;
    ********************************************************************************;

    *-------------------------------------------------------------------------;
    * Asset threshold by household type.                                      ;
    *   - Single households (HHTYPE3, HHTYPE4): sole tenant threshold.        ;
    *   - Other households: other tenant threshold.                           ;
    *-------------------------------------------------------------------------;

    if householdtype in ("HHTYPE3" "HHTYPE4") then
        asset_threshold = &sole_tenant_asset_threshold.;
    else asset_threshold = &other_tenant_asset_threshold.;

    *-------------------------------------------------------------------------;
    * Asset income, lettered as in the specification.                         ;
    *   - G: total asset value, SWIFTT plus CMS.                              ;
    *   - H: assets above the threshold.                                      ;
    *   - B: annual SWIFTT interest and dividend income.                      ;
    *   - C: annual income per dollar of SWIFTT assets.                       ;
    *   - D: SWIFTT assets above the threshold.                               ;
    *   - E and F: weekly SWIFTT income on assets above threshold.            ;
    *   - I and J: deemed weekly income at 2.84 percent yearly.               ;
    *   - Asset income is the higher of actual and deemed.                    ;
    *-------------------------------------------------------------------------;

    asset_value = sum(incomeg_now_asset, assetsvalue_summed);

    if asset_value gt asset_threshold then do;
        asset_minus_threshold = sum(asset_value, -asset_threshold);
        annual_income_asset = sum(incomeg_now_int, incomeg_now_div) * 52;

        if incomeg_now_asset = 0 and annual_income_asset = 0 then
            swf_weekly_inc = 0;

        *---------------------------------------------------------------------;
        * Skip C to F when there are no SWIFTT assets.                        ;
        *   - Avoids division by zero, result unchanged.                      ;
        *   - SWF_WEEKLY_INC stays missing, as before.                        ;
        *---------------------------------------------------------------------;

        if annual_income_asset ne 0 and incomeg_now_asset ne 0 then do;
            inc_per_asset = annual_income_asset / incomeg_now_asset;
            swf_asset_minus_threshold = sum(incomeg_now_asset, -asset_threshold);
            swf_weekly_inc = (inc_per_asset * swf_asset_minus_threshold) / 52;
        end;

        weekly_inc = sum(swf_weekly_inc, weeklyincome_summed);
        est_asset_inc = (asset_minus_threshold * 0.0284) / 52;
        asset_income = max(weekly_inc, est_asset_inc);
    end;
    else asset_income = 0;

    *-------------------------------------------------------------------------;
    * Old boarder rule income basket (OT/OB).                                 ;
    *-------------------------------------------------------------------------;

    all_income = sum(paidn, incomeg_now_all, ccs_income, cirp, otherincome_summed,
                     wagesorsalary_summed, sum_board_income_62, asset_income,
                     sals_personal_income, sals_allowance);

    *-------------------------------------------------------------------------;
    * New boarder rule income basket (NT/NB, OT/NB).                          ;
    *   - Req 19.09 adds rental property and NAP income.                      ;
    *-------------------------------------------------------------------------;

    all_income_new = sum(paidn, new_incomeg_now_all, ccs_income, cirp,
                         otherincome_summed, wagesorsalary_summed, asset_income,
                         sals_personal_income, sals_allowance, nap_income);

    *-------------------------------------------------------------------------;
    * Board as the only income counts in full.                                ;
    *-------------------------------------------------------------------------;

    if all_income = sum_board_income_62 then all_income = all_board_income;

    *-------------------------------------------------------------------------;
    * One FTC source has already been set to zero.                            ;
    *-------------------------------------------------------------------------;

    ftc_income = sum(ftcpaid, amountofftcreceived);

    *-------------------------------------------------------------------------;
    * SWIFTT is the source of truth for board and rent.                       ;
    *   - CMS board and rent is used when SWIFTT has none.                    ;
    *-------------------------------------------------------------------------;

    b_r_income_62_2 = ifn(b_r_income_62 = 0, ., b_r_income_62);
    board_rent_final_62 = coalesce(b_r_income_62_2, sum_board_rent_62);
run;

************************************************************************************;
**** SECTION 9(A): CALCULATE ESTIMATED INCOME RELATED RENT (IRR)                ****;
**** - Three estimated IRRs (Threshold spec FR-01, FR-02)                       ****;
**** - NT/NB: new threshold, new boarder rule (recommended, FR-06)              ****;
**** - OT/NB: old threshold, new boarder rule, rolls each AGA                   ****;
**** - OT/OB: old threshold, old boarder rule, retires at cutoff                ****;
**** - Pre-AGA JS counterfactual: pre-AGA rates, current household (FR-04)      ****;
**** - Old-IRR comparison removed, BA decision 30OCT2026                        ****;
**** - IRR and 9(B) MFTC top-up run in one step                                 ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* MACRO HH_IRR                                                                ;
*   - Generates DATA step code for household-income IRR (FR-01).              ;
*   - INCOME: household weekly income variable (required).                    ;
*   - THRESHOLD: income threshold variable (required).                        ;
*   - BOARD: board and rent variable, blank for old rule.                     ;
*   - OUT: result variable (required).                                        ;
*   - OUT is missing when income or threshold is not positive.                ;
*   - Uses IRR_FTC from the calling step.                                     ;
*-----------------------------------------------------------------------------;

%macro hh_irr(income=, threshold=, board=, out=);
    %*------------------------------------------------------------------------;
    %* Income up to the threshold at 25 percent.                              ;
    %*   - Income above the threshold at 50 percent.                          ;
    %*   - Plus the FTC portion.                                              ;
    %*   - New boarder rule adds 62 percent of board and rent.                ;
    %*   - One final round after the 0.01 nudge, as production.               ;
    %*   - The arithmetic must not change.                                    ;
    %*------------------------------------------------------------------------;

    %local board_term;
    %let board_term =;
    %if %length(&board.) %then %let board_term = , &board.;

    if &income. > 0 and &threshold. > 0 then do;
        if &income. <= &threshold. then
            &out. = round(sum(0.25 * &income., irr_ftc &board_term., 0.01), 0.01);
        else
            &out. = round(sum(0.25 * &threshold.,
                              0.50 * (&income. - &threshold.),
                              irr_ftc &board_term., 0.01), 0.01);
    end;
%mend hh_irr;

*-----------------------------------------------------------------------------;
* MACRO EST_IRR                                                               ;
*   - Generates DATA step code for the estimated IRR (FR-02).                 ;
*   - Larger of income and JS IRR, floored to whole dollars.                  ;
*   - INC: income IRR variable, or a period for none (required).              ;
*   - JS: JS IRR variable (required).                                         ;
*   - OUT: result variable (required).                                        ;
*   - Missing becomes 0.                                                      ;
*   - Non-zero values below IRR_MINIMUM become IRR_MINIMUM.                   ;
*-----------------------------------------------------------------------------;

%macro est_irr(inc=, js=, out=);
    &out. = floor(max(&inc., &js.));

    if missing(&out.) then &out. = 0;

    if 0 < &out. < &irr_minimum. then &out. = &irr_minimum.;
%mend est_irr;

*-----------------------------------------------------------------------------;
* Couples for the 9(B) 30 hour earnings test.                                 ;
*   - Partner, additional occupant and signatory roles only.                  ;
*   - Couple: more than one distinct adult SWN per household unit.            ;
*   - DISTINCT stops stacked tenancy and register rows double counting.       ;
*-----------------------------------------------------------------------------;

proc sql;
    create table single_vs_couple as
        select caseid,
               role_householdunit,
               count(distinct swn) as householdunit_count
            from all_caseparts_with_aprole
            where upcase(applicationrole) in ('MSDAPROLE2', 'MSDAPROLE3',
                                              'MSDAPROLE5')
            group by caseid, role_householdunit
            having calculated householdunit_count > 1;
quit;

%use_fmt(single_vs_couple, caseid, single_vs_couple_caseid);
%use_fmt(income_d39_mftc_last, caseid, mftc_caseid);

*-----------------------------------------------------------------------------;
* H1: count of cases with no household type JS rate.                          ;
*   - Stays 0 when ALL_INCOME is empty.                                       ;
*-----------------------------------------------------------------------------;

%global js_rate_missing_cnt;
%let js_rate_missing_cnt = 0;

*-----------------------------------------------------------------------------;
* Estimated IRRs and MFTC top-up, one row per case.                           ;
*   - Output stays in CASEID order for the Section 10 merge.                  ;
*-----------------------------------------------------------------------------;

data calculated_mftc_final (drop=js_rate_25 js_rate_25_pre js_rate_missing_cnt
                                 i earnings);
    length mftc_eligible mftc_topped_nt_nb 8;
    array est{3} irr_calculated_new irr_calculated_ot_nb irr_calculated;
    length income_threshold income_threshold_old js_rate js_rate_pre 8;
    set all_income end=last_case;

    *-------------------------------------------------------------------------;
    * FTC portion, current and pre-AGA.                                       ;
    *   - Applies with children in care.                                      ;
    *   - FTC income is capped at the entitlement.                            ;
    *-------------------------------------------------------------------------;

    irr_ftc = 0;
    irr_ftc_pre = 0;

    if total_day_incare = 'Y' and num_of_children > 0 then do;
        if ftc_income > 0 then do;
            irr_ftc = 0.25 * min(ftc_income, ftc_rate);
            irr_ftc_pre = 0.25 * min(ftc_income, ftc_rate_pre);
        end;
        else do;
            irr_ftc = 0.25 * ftc_rate;
            irr_ftc_pre = 0.25 * ftc_rate_pre;
        end;
    end;

    *-------------------------------------------------------------------------;
    * Jobseeker-equivalent (minimum) IRR.                                     ;
    *   - IRR_JS_RATE: old boarder rule (OT/OB).                              ;
    *   - IRR_JS_RATE_NEW: new boarder rule (NT/NB, OT/NB).                   ;
    *   - IRR_JS_RATE_PRE_AGA: AGA FR-04 counterfactual.                      ;
    *   - H1 (standards §10.3): the ?? modifier is deliberate.                ;
    *   - Household types outside HHTYPE1-5 have no JS rate.                  ;
    *   - Every miss is counted, first 20 logged as WARNINGs.                 ;
    *-------------------------------------------------------------------------;

    if not missing(householdtype) then do;
        js_rate = input(put(householdtype, $household_type_to_js_rate.), ?? 32.);
        js_rate_pre = input(put(householdtype, $hh_type_to_js_rate_pre.), ?? 32.);

        if missing(js_rate) or missing(js_rate_pre) then do;
            js_rate_missing_cnt + 1;

            if js_rate_missing_cnt <= 20 then
                put 'WARNING: DQ - no JS rate for household type ' caseid=
                    householdtype= js_rate= js_rate_pre=;
        end;
    end;

    if js_rate > 0 then js_rate_25 = 0.25 * js_rate;
    if js_rate_pre > 0 then js_rate_25_pre = 0.25 * js_rate_pre;

    irr_js_rate = round(sum(js_rate_25, irr_ftc), 0.01);
    irr_js_rate_new = round(sum(js_rate_25, irr_ftc, board_rent_final_62), 0.01);
    irr_js_rate_pre_aga = round(sum(js_rate_25_pre, irr_ftc_pre,
                                    board_rent_final_62), 0.01);

    *-------------------------------------------------------------------------;
    * Sole tenant or other tenant threshold, new and old.                     ;
    *   - Sole: single households, or sole parent without eligible children.  ;
    *-------------------------------------------------------------------------;

    if householdtype in ('HHTYPE3', 'HHTYPE4')
       or (householdtype = 'HHTYPE5' and put(caseid, $eligible_children.) ne 'Y')
       then do;
        income_threshold = &sole_tenant.;
        income_threshold_old = &sole_tenant_old.;
    end;
    else do;
        income_threshold = &other_tenant.;
        income_threshold_old = &other_tenant_old.;
    end;

    *-------------------------------------------------------------------------;
    * Household-income IRR three ways (FR-01).                                ;
    *-------------------------------------------------------------------------;

    %hh_irr(income=all_income_new, threshold=income_threshold,
            board=board_rent_final_62, out=irr_income_new);
    %hh_irr(income=all_income_new, threshold=income_threshold_old,
            board=board_rent_final_62, out=irr_income_ot_nb);
    %hh_irr(income=all_income, threshold=income_threshold_old,
            board=, out=irr_income);

    *-------------------------------------------------------------------------;
    * Estimated IRR three ways, each with its JS IRR (FR-02).                 ;
    *-------------------------------------------------------------------------;

    %est_irr(inc=irr_income_new, js=irr_js_rate_new, out=irr_calculated_new);
    %est_irr(inc=irr_income_ot_nb, js=irr_js_rate_new, out=irr_calculated_ot_nb);
    %est_irr(inc=irr_income, js=irr_js_rate, out=irr_calculated);

    *-------------------------------------------------------------------------;
    * AGA FR-04 counterfactual.                                               ;
    *   - JS_DRIVEN: recommended NT/NB estimate set by the JS IRR.            ;
    *-------------------------------------------------------------------------;

    js_driven = (irr_js_rate_new > coalesce(irr_income_new, 0));

    %est_irr(inc=., js=irr_js_rate_pre_aga, out=irr_calculated_pre_aga_js);

    ********************************************************************************;
    **** SECTION 9(B): MINIMUM FAMILY TAX CREDIT (MFTC) IRR TOP-UP              ****;
    **** - Eligible with MFTC evidence, or child plus enough earnings           ****;
    **** - Earnings test: 20 hours if single, 30 if couple                      ****;
    **** - Eligibility decided once per case                                    ****;
    **** - Top-up applied separately to each of three estimates (FR-03)         ****;
    **** - Pre-AGA counterfactual is not topped up (runbook F4)                 ****;
    ********************************************************************************;

    *-------------------------------------------------------------------------;
    * MFTC eligibility and top-up.                                            ;
    *   - A: MFTC evidence exists.                                            ;
    *   - B: no evidence, child under 18 and enough earnings.                 ;
    *   - Earnings at or over net minimum wage for the hours.                 ;
    *   - Top-up raises each estimate to the MFTC IRR floor.                  ;
    *   - Pre-AGA counterfactual is not topped up.                            ;
    *   - Current rates could make it match wrongly.                          ;
    *   - Not topping up errs towards raising a task.                         ;
    *-------------------------------------------------------------------------;

    mftc_eligible = 0;
    mftc_topped_nt_nb = 0;

    if put(caseid, $mftc_caseid.) = 'Y' then mftc_eligible = 1;
    else if age_youngest ne .
            and age_youngest < 18
            and (incomeg_now_ern not in (., 0)
                 or ccs_income not in (., 0)
                 or wagesorsalary_summed not in (., 0)) then do;
        earnings = round(sum(incomeg_now_ern, ccs_income, wagesorsalary_summed),
                         0.01);

        if put(caseid, $single_vs_couple_caseid.) = 'Y' then
            mftc_eligible = (earnings >= &min_wage_30_net.);
        else mftc_eligible = (earnings >= &min_wage_20_net.);
    end;

    if mftc_eligible then do i = 1 to dim(est);
        if est{i} < (&mftc_irr_threshold. + irr_ftc) then do;
            if i = 1 then mftc_topped_nt_nb = 1;
            est{i} = floor(&mftc_irr_threshold. + irr_ftc);
        end;
    end;

    if last_case then
        call symputx('js_rate_missing_cnt', js_rate_missing_cnt, 'G');
run;

%put NOTE: H1 - cases with no JS rate for their household type: &=js_rate_missing_cnt;

************************************************************************************;
**** SECTION 10: REVIEW COHORT, THRESHOLD SUPPRESSION AND AGA SUPPRESSION       ****;
**** - 10(A): latest active IRR change reason per case                          ****;
**** - 10(B): household income-change event history (AGA FR-02)                 ****;
**** - 10(C): income-path AGA flag (AGA FR-03)                                  ****;
**** - 10(D): threshold suppression (Threshold FR-04, FR-05)                    ****;
**** - 10(D): then AGA flag on remaining material differences                   ****;
**** - Materiality window parameters come from Section 1 (M-2)                  ****;
************************************************************************************;

************************************************************************************;
**** 10(A): MOST RECENT ACTIVE IRR CHANGE REASON                                ****;
**** - Active DET41 IRR calculation reasons for cohort cases                    ****;
**** - Excludes cases with a reason change this period                          ****;
**** - Keeps the latest reason per case                                         ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Active IRR calculation reasons at the view date.                            ;
*   - First piece of evidence has no EFFECTIVEFROM date.                      ;
*   - Its evidence start date is used instead.                                ;
*   - A view, so filtered rows are not stored before sorting.                 ;
*-----------------------------------------------------------------------------;

data det41_irr_reason_all (keep=caseid irrchange_effective_date irrchangereason)
     / view=det41_irr_reason_all;
    set ipvwaifa.det41_c_irr_calc_reason_cms;
    where put(caseid, $all_case.) = 'Y'
      and put(caseid, $excluded_irr_changereason.) ne 'Y'
      and statuscode = 'EDS1'
      and datepart(effective_datetime) le "&view_date."d
      and datepart(expiry_datetime) gt "&view_date."d;
    format irrchange_effective_date date9.;

    irrchange_effective_date = coalesce(evidence_effectivefrom, evidence_start_date);
run;

*-----------------------------------------------------------------------------;
* Latest reason per case.                                                     ;
*   - Stable sort keeps source order for same-date ties.                      ;
*-----------------------------------------------------------------------------;

proc sort data=det41_irr_reason_all out=det41_irr_reason_sorted;
    by caseid irrchange_effective_date;
run;

data irr_reason;
    set det41_irr_reason_sorted;
    by caseid irrchange_effective_date;

    if last.caseid;
run;

************************************************************************************;
**** 10(B): HOUSEHOLD INCOME-CHANGE EVENT HISTORY (AGA FR-02)                   ****;
**** - Every household income source is an event source                         ****;
**** - SWIFTT SRTE is AGA when CHGTP is an AGA code                             ****;
**** - CMS FTC and MFTC: AGA only on AGA date (D3)                              ****;
**** - All other sources are non-AGA                                            ****;
**** - SALS, SA, NAP, CIRP, rental added (review B4, runbook F1)                ****;
**** - Genuine changes are never hidden behind AGA SRTE rows (N6)               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Map each SWN and participant to its cases.                                  ;
*-----------------------------------------------------------------------------;

proc sort data=all_caseparticipant (keep=caseid swn caseparticipantroleid)
          out=member_map nodupkey;
    by swn caseid caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* MACRO BUILD_INCOME_CHANGE_EVENTS                                            ;
*   - Builds dated income-change events, each AGA or non-AGA.                 ;
*   - No parameters. Reads AGA_CHGTP and AGA_EFFECTIVE_DATE.                  ;
*   - Also reads END_PERIOD and NAP_DATE_VAR.                                 ;
*   - INCOME_EVENTS_SWIFTT: events by SWN.                                    ;
*   - INCOME_EVENTS_CMS: events by case participant.                          ;
*   - INCOME_EVENTS_CASE: events by case.                                     ;
*   - Missing NAP date column: one WARNING DQ line if rows.                   ;
*   - Otherwise a NOTE is written instead.                                    ;
*-----------------------------------------------------------------------------;

%macro build_income_change_events();
    %*------------------------------------------------------------------------;
    %* AGA events.                                                            ;
    %*   - SWIFTT SRTE with a CHGTP in the AGA code list.                     ;
    %*   - CMS FTC or MFTC effective on the AGA date (D3).                    ;
    %* Every other source is non-AGA.                                         ;
    %*   - INCM, CCS, TENTI, NAP, CIRP and SALS income.                       ;
    %*   - Student Allowance, every start or rate change (N3).                ;
    %*   - CMS evidence, boarders and rental (F1, decided 02NOV2026).         ;
    %* NAP date (B2, v6 log).                                                 ;
    %*   - NA_PAYMENTS START_DATE by default.                                 ;
    %*   - Without it, NAP clients get an event at period end.                ;
    %*   - So a NAP change is never hidden.                                   ;
    %*   - That fallback is a documented data quality case.                   ;
    %*------------------------------------------------------------------------;

    %local nap_has_date nap_rows;
    %let nap_has_date = %var_exists(non_accommodation, &nap_date_var.);

    %if &nap_has_date. = 0 %then %do;
        proc sql noprint;
            select count(*) into :nap_rows trimmed
                from non_accommodation;
        quit;

        %if &nap_rows. > 0 %then %do;
            %put WARNING: DQ - NAP date &nap_date_var. missing,;
            %put WARNING- DQ - &nap_rows. row(s) at &end_period..;
            %put NOTE: [build_income_change_events] non_accommodation has no column;
            %put NOTE: [build_income_change_events] &nap_date_var. (nap_date_var).;
            %put NOTE: [build_income_change_events] Each NAP client gets a non-AGA;
            %put NOTE: [build_income_change_events] event at the period end instead.;
        %end;
        %else %do;
            %put NOTE: [build_income_change_events] non_accommodation has no column;
            %put NOTE: [build_income_change_events] &nap_date_var. (nap_date_var),;
            %put NOTE: [build_income_change_events] but there are no NAP rows.;
        %end;
    %end;

    %*------------------------------------------------------------------------;
    %* SWIFTT, SALS, CIRP and NAP events, by SWN.                             ;
    %*   - Blank CHGTP counts as non-AGA.                                     ;
    %*------------------------------------------------------------------------;

    data income_events_swiftt (keep=swn change_date is_aga aga_flag source);
        length source $16 aga_flag $1;
        format change_date date9.;

        set srte (in=in_srte keep=swn effdt chgtp)
            incm (in=in_incm keep=swn effdt incst where=(incst = '1'))
            ccs_inclu (in=in_ccs keep=swn effdt)
            tenti_b_r (in=in_tenti keep=client_swn changed_date
                       rename=(client_swn=swn))
            sals_income_changes (in=in_sals keep=swn change_date change
                                 where=(change = 'Y')
                                 rename=(change_date=sals_chg_date))
            sals_sa_change_events (in=in_sa keep=swn change_date
                                   rename=(change_date=sa_chg_date))
            cirp_supp_details (in=in_cirp keep=swn chgdt)
            %if &nap_has_date. %then %do;
                non_accommodation (in=in_nap keep=client_swn &nap_date_var.
                                   rename=(client_swn=swn))
            %end;
            %else %do;
                non_accommodation (in=in_nap keep=client_swn
                                   rename=(client_swn=swn))
            %end;
            ;

        is_aga = 0;

        if in_srte then do;
            source = 'SWIFTT SRTE';
            change_date = effdt;
            is_aga = (strip(chgtp) in (&aga_chgtp.));
        end;
        else if in_incm then do;
            source = 'SWIFTT INCM';
            change_date = effdt;
        end;
        else if in_ccs then do;
            source = 'SWIFTT CCS';
            change_date = effdt;
        end;
        else if in_tenti then do;
            source = 'SWIFTT TENTI';
            change_date = %date_expr(tenti_b_r, changed_date);
        end;
        else if in_sals then do;
            source = 'SALS INCOME';
            change_date = sals_chg_date;
        end;
        else if in_sa then do;
            source = 'SALS SA';
            change_date = sa_chg_date;
        end;
        else if in_cirp then do;
            source = 'SWIFTT CIRP';
            change_date = %date_expr(cirp_supp_details, chgdt);
        end;
        else if in_nap then do;
            source = 'SWIFTT NAP';
            %if &nap_has_date. %then %do;
                change_date = %date_expr(non_accommodation, &nap_date_var.);
            %end;
            %else %do;
                change_date = "&end_period."d;
            %end;
        end;

        aga_flag = ifc(is_aga, 'Y', 'N');

        if not missing(change_date) and change_date <= "&end_period."d;
    run;

    %*------------------------------------------------------------------------;
    %* CMS evidence events, by case participant.                              ;
    %*   - D3: FTC or MFTC on the AGA date is AGA.                            ;
    %*------------------------------------------------------------------------;

    data income_events_cms (keep=caseparticipantroleid change_date is_aga
                                 aga_flag source);
        length source $16 aga_flag $1;
        format change_date date9.;

        set income_d6_asset_all (in=d6 keep=caseparticipantroleid
                                            evidence_effectivefrom)
            income_d15_other_income_all (in=d15 keep=caseparticipantroleid
                                                     evidence_effectivefrom)
            income_d37_wages_salary_all (in=d37 keep=caseparticipantroleid
                                                     evidence_effectivefrom)
            income_d38_ftc_all (in=d38 keep=caseparticipantroleid
                                             evidence_effectivefrom)
            income_d39_mftc_all (in=d39 keep=caseparticipantroleid
                                              evidence_effectivefrom);

        change_date = evidence_effectivefrom;
        source = ifc(d38 or d39, 'CMS FTC', 'CMS EVIDENCE');
        is_aga = ((d38 or d39) and change_date = "&aga_effective_date."d);
        aga_flag = ifc(is_aga, 'Y', 'N');

        if not missing(change_date) and change_date <= "&end_period."d;
    run;

    %*------------------------------------------------------------------------;
    %* CMS boarder and rental events, by case.                                ;
    %*   - Rental rows outside the cohort are dropped.                        ;
    %*------------------------------------------------------------------------;

    data income_events_case (keep=caseid change_date is_aga aga_flag source);
        length caseid $50 source $16 aga_flag $1;
        format change_date date9.;

        set boarders_all (in=in_brd keep=caseid evidence_effectivefrom)
            rental_properties (in=in_rnt keep=caseid effectivefrom
                               where=(not missing(caseid)));

        if in_rnt and put(caseid, $all_case.) ne 'Y' then delete;

        is_aga = 0;
        aga_flag = 'N';

        if in_brd then do;
            source = 'CMS BOARDERS';
            change_date = evidence_effectivefrom;
        end;
        else do;
            source = 'CMS RENTAL';
            change_date = %date_expr(rental_properties, effectivefrom);
        end;

        if not missing(change_date) and change_date <= "&end_period."d;
    run;
%mend build_income_change_events;

%build_income_change_events();

*-----------------------------------------------------------------------------;
* One event timeline per case (FR-02).                                        ;
*   - Same-day ties: non-AGA sorts last.                                      ;
*   - So non-AGA is treated as the later event.                               ;
*   - UNION removes duplicate rows, so no DISTINCT is needed.                 ;
*-----------------------------------------------------------------------------;

proc sql;
    create table income_change_events as
        select m.caseid, e.change_date, e.is_aga, e.aga_flag, e.source
            from income_events_swiftt as e
                 inner join member_map as m
                 on e.swn = m.swn
        union
        select m.caseid, c.change_date, c.is_aga, c.aga_flag, c.source
            from income_events_cms as c
                 inner join member_map as m
                 on c.caseparticipantroleid = m.caseparticipantroleid
        union
        select caseid, change_date, is_aga, aga_flag, source
            from income_events_case
        order by caseid, change_date, is_aga desc;
quit;

************************************************************************************;
**** 10(C): INCOME-PATH AGA FLAG (AGA FR-03)                                    ****;
**** - SINCE_LAST_IRR (agreed, D1): events after the last IRR change            ****;
**** - Flag Y when at least one such event, all AGA                             ****;
**** - LAST_EVENT (fallback only): no non-AGA event in window                   ****;
**** - LAST_EVENT also needs the most recent event to be AGA                    ****;
************************************************************************************;

data aga_income_flag (keep=caseid aga_income_flag last_income_change_date
                           last_income_change_aga);
    merge income_change_events (in=in_event)
          irr_reason (keep=caseid irrchange_effective_date);
    by caseid;
    retain n_since n_non_aga_since n_non_aga_window;
    length aga_income_flag last_income_change_aga $1;
    format last_income_change_date date9.;

    if in_event;

    if first.caseid then do;
        n_since = 0;
        n_non_aga_since = 0;
        n_non_aga_window = 0;
    end;

    *-------------------------------------------------------------------------;
    * Events after the last IRR change.                                       ;
    *   - A missing IRR change date means every event counts.                 ;
    *-------------------------------------------------------------------------;

    if change_date > irrchange_effective_date then do;
        n_since + 1;
        n_non_aga_since + (aga_flag = 'N');
    end;

    if "&start_period."d <= change_date <= "&end_period."d and aga_flag = 'N' then
        n_non_aga_window + 1;

    if last.caseid then do;
        last_income_change_date = change_date;
        last_income_change_aga = aga_flag;

        if upcase("&aga_income_scope.") = 'LAST_EVENT' then
            aga_income_flag = ifc(n_non_aga_window = 0 and aga_flag = 'Y', 'Y', 'N');
        else aga_income_flag = ifc(n_since > 0 and n_non_aga_since = 0, 'Y', 'N');

        output;
    end;
run;

************************************************************************************;
**** 10(D): MATERIAL DIFFERENCES, THRESHOLD SUPPRESSION AND AGA FLAG            ****;
**** - Review cohort: waitlist, or IRR change before period start               ****;
**** - Threshold FR-05: no task when any difference is in window                ****;
**** - Suppressed rows go to CHK_SUPPRESSED with a reason                       ****;
**** - AGA flag only on rows still material (FR-05, TC-A16)                     ****;
**** - AGA-only rows also recorded unless AGA_ROWS_TO_S2P is Y                  ****;
**** - Logs suppression counts by reason                                        ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Compare estimated and current IRR (H2, standards §17, SR-FR-01).            ;
*   - Every suppressed row goes to CHK_SUPPRESSED with its reason.            ;
*   - Threshold rows carry a 0/1 match flag per variant.                      ;
*   - Plus the first matching variant: NT_NB, OT_NB or OT_OB.                 ;
*   - That is the evidence Threshold AC3 needs.                               ;
*   - AGA-only rows held from S2P carry reason AGA.                           ;
*   - They also carry the flag from each AGA path.                            ;
*   - COMPARE_IRR needs an explicit OUTPUT at the end.                        ;
*-----------------------------------------------------------------------------;

data compare_irr
     chk_suppressed (keep=caseid primary_swn primary_swn_type period_ending_date
                          incomerelatedrent irrchangereason
                          irrchange_effective_date irr_calculated_new
                          irr_calculated_ot_nb irr_calculated irr_difference_new
                          irr_difference_ot_nb irr_difference match_nt_nb
                          match_ot_nb match_ot_ob suppress_reason aga_income_path
                          aga_js_path);
    length period_ending_date irr_difference_new irr_difference_ot_nb
           irr_difference match_nt_nb match_ot_nb match_ot_ob 8
           suppress_reason $5
           aga_js_flag IRR_Changes_Due_Solely_to_AGA check aga_income_path
           aga_js_path $1;
    format period_ending_date date9.;
    merge calculated_mftc_final (in=in_calc) irr_reason exceptions aga_income_flag;
    by caseid;

    if in_calc;

    *-------------------------------------------------------------------------;
    * Existing review cohort.                                                 ;
    *   - Waitlist cases, or IRR change effective before period start.        ;
    *   - Excludes MSDCALREA5: did not apply for IRR.                         ;
    *   - Excludes MSDCALREA6: did not provide verification.                  ;
    *-------------------------------------------------------------------------;

    if primary_swn_type = 'Waitlist'
       or (irrchange_effective_date < "&start_period."d
           and irrchangereason ne 'MSDCALREA5'
           and irrchangereason ne 'MSDCALREA6');

    *-------------------------------------------------------------------------;
    * Reason code to description, after its last use.                         ;
    *   - PUT, not FORMAT: the format name exceeds 30 characters.             ;
    *   - Suppressed rows of both kinds carry the description.                ;
    *-------------------------------------------------------------------------;

    irrchangereason = put(irrchangereason, $curam_msdirrcalculationreason.);

    period_ending_date = input("&end_period.", date9.);

    *-------------------------------------------------------------------------;
    * Threshold FR-04: differences between estimated and current IRR.         ;
    *-------------------------------------------------------------------------;

    irr_difference_new = irr_calculated_new - incomerelatedrent;
    irr_difference_ot_nb = irr_calculated_ot_nb - incomerelatedrent;
    irr_difference = irr_calculated - incomerelatedrent;

    *-------------------------------------------------------------------------;
    * Threshold FR-05: no task if ANY active difference matches.              ;
    *   - A missing difference never matches.                                 ;
    *   - Replaces the 19.05 and 19.06 rules.                                 ;
    *-------------------------------------------------------------------------;

    match_nt_nb = (&irr_tolerance_lower. <= irr_difference_new
                   <= &irr_tolerance_upper.);
    match_ot_nb = (&ot_active.
                   and &irr_tolerance_lower. <= irr_difference_ot_nb
                       <= &irr_tolerance_upper.);
    match_ot_ob = (&ob_active. and &ot_active.
                   and &irr_tolerance_lower. <= irr_difference
                       <= &irr_tolerance_upper.);

    if match_nt_nb or match_ot_nb or match_ot_ob then do;
        if match_nt_nb then suppress_reason = 'NT_NB';
        else if match_ot_nb then suppress_reason = 'OT_NB';
        else suppress_reason = 'OT_OB';

        output chk_suppressed;
        delete;
    end;

    *-------------------------------------------------------------------------;
    * AGA flag, only on rows still material (AGA FR-05, TC-A16).              ;
    *-------------------------------------------------------------------------;

    aga_js_flag = 'N';

    *-------------------------------------------------------------------------;
    * AGA FR-04: JS-driven, positive material difference.                     ;
    *   - IRR set before the AGA date, with a known date.                     ;
    *   - No MFTC top-up on NT/NB.                                            ;
    *   - Pre-AGA estimate within the materiality window.                     ;
    *-------------------------------------------------------------------------;

    if js_driven
       and not mftc_topped_nt_nb
       and irr_difference_new > &irr_tolerance_upper.
       and not missing(irrchange_effective_date)
       and irrchange_effective_date < "&aga_effective_date."d
       and &irr_tolerance_lower. <= (irr_calculated_pre_aga_js - incomerelatedrent)
           <= &irr_tolerance_upper. then aga_js_flag = 'Y';

    IRR_Changes_Due_Solely_to_AGA = ifc(aga_income_flag = 'Y' or aga_js_flag = 'Y',
                                        'Y', 'N');

    *-------------------------------------------------------------------------;
    * SR-FR-01: AGA-only rows held from S2P are also suppressed.              ;
    *   - Same rule as Section 11.                                            ;
    *   - With AGA_ROWS_TO_S2P = Y the row goes to S2P.                       ;
    *   - It is then not suppressed, and not recorded here.                   ;
    *-------------------------------------------------------------------------;

    if IRR_Changes_Due_Solely_to_AGA = 'Y' and "%upcase(&aga_rows_to_s2p.)" ne 'Y'
       then do;
        suppress_reason = 'AGA';
        aga_income_path = coalescec(aga_income_flag, 'N');
        aga_js_path = aga_js_flag;
        output chk_suppressed;
    end;

    *-------------------------------------------------------------------------;
    * Validation check kept for S2P layout continuity, always N.              ;
    *-------------------------------------------------------------------------;

    check = 'N';

    output compare_irr;
run;

*-----------------------------------------------------------------------------;
* MACRO LOG_SUPPRESSION_COUNTS                                                ;
*   - Logs rows suppressed this period, by reason.                            ;
*   - Threshold (FR-05) and AGA (SR-FR-01).                                   ;
*   - Also logs threshold rows matched only by old-threshold variants.        ;
*   - That figure is reconciled in the Threshold AC3 parallel run.            ;
*   - No parameters. Writes NOTE lines.                                       ;
*   - Sets global N_SUPP_AGA, checked by LOG_ROW_COUNTS.                      ;
*-----------------------------------------------------------------------------;

%macro log_suppression_counts();
    %local n_total n_thr n_nt_nb n_ot_nb n_ot_ob n_old_only;
    %global n_supp_aga;

    proc sql noprint;
        select count(*),
               coalesce(sum(suppress_reason ne 'AGA'), 0),
               coalesce(sum(suppress_reason = 'NT_NB'), 0),
               coalesce(sum(suppress_reason = 'OT_NB'), 0),
               coalesce(sum(suppress_reason = 'OT_OB'), 0),
               coalesce(sum(suppress_reason ne 'AGA' and match_nt_nb = 0), 0),
               coalesce(sum(suppress_reason = 'AGA'), 0)
            into :n_total trimmed,
                 :n_thr trimmed,
                 :n_nt_nb trimmed,
                 :n_ot_nb trimmed,
                 :n_ot_ob trimmed,
                 :n_old_only trimmed,
                 :n_supp_aga trimmed
            from chk_suppressed;
    quit;

    %put NOTE: [log_suppression_counts] &n_total. row(s) suppressed for &end_period..;
    %put NOTE: [log_suppression_counts] Threshold (FR-05)=&n_thr., by first match:;
    %put NOTE: [log_suppression_counts] NT_NB=&n_nt_nb. OT_NB=&n_ot_nb. OT_OB=&n_ot_ob..;
    %put NOTE: [log_suppression_counts] Threshold, old-threshold variant only;
    %put NOTE: [log_suppression_counts] (no NT/NB match): &n_old_only..;
    %put NOTE: [log_suppression_counts] AGA-only, held back from S2P: AGA=&n_supp_aga..;
%mend log_suppression_counts;

%log_suppression_counts();

************************************************************************************;
**** SECTION 11: OUTPUT EXTRACT, HISTORY TABLE AND S2P FEED                     ****;
**** - Column rules: ALL always, OT while old threshold active                  ****;
**** - OB columns retire at the boarder rule cutoff (FR-07)                     ****;
**** - New columns use exact FR-08 and AGA FR-06 titles                         ****;
**** - Existing columns keep production titles, S2P mapping unchanged           ****;
**** - New column groups replace the columns they supersede                     ****;
**** - AGA column sits right of Last IRR Change Reason (TC-A17)                 ****;
**** - Checks S2P titles, stopping on any new breach (FR-09)                    ****;
**** - Writes history table, S2P feed and suppressed-records file               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Output column specification for the main extract.                           ;
*   - One record per column: order, name, title, rule, new flag.              ;
*   - Column name case here sets the output column name case.                 ;
*   - MAX_S2P_LABEL_LENGTH (FR-09) comes from Section 1 (M-2).                ;
*   - Keep each record on its own line, terminator alone.                     ;
*-----------------------------------------------------------------------------;

data column_spec;
    infile datalines dlm='|' truncover;
    length var $32 label $200 rule $3;
    input col_order var $ label $ rule $ is_new;
    datalines;
1|period_ending_date|Period Ending Date|ALL|0
2|primary_swn|Primary Client SWN|ALL|0
3|primary_swn_type|Primary Client Type|ALL|0
4|irr_calculated_new|Estimated IRR New Boarder Rule New Threshold|ALL|1
5|irr_calculated_ot_nb|Estimated IRR New Boarder Rule Old Threshold|OT|1
6|irr_calculated|Estimated IRR Old Boarder Rule Old Threshold|OB|1
7|incomerelatedrent|Current IRR in CMS|ALL|0
8|irr_difference_new|IRR Difference New Boarder Rule New Threshold|ALL|1
9|irr_difference_ot_nb|IRR Difference New Boarder Rule Old Threshold|OT|1
10|irr_difference|IRR Difference Old Boarder Rule Old Threshold|OB|1
11|irrchangereason|Last IRR Change Reason|ALL|0
12|IRR_Changes_Due_Solely_to_AGA|IRR Changes Due Solely to AGA|ALL|1
13|all_income_new|Household Weekly Income|ALL|0
14|all_income|OLD Household Weekly Income|OB|0
15|paidn|SWIFTT Benefit Payment|ALL|0
16|incomeg_NOW_ERN|SWIFTT INCMH: Earnings|ALL|0
17|cirp|SWIFTT CIRP: Income|ALL|0
18|ccs_income|SWIFTT CCS: Income|ALL|0
19|wagesorsalary_summed|CMS Evidence: Salary and Wages|ALL|0
20|incomeg_NOW_ACC|SWIFTT Income: ACC|ALL|0
21|incomeg_NOW_SUP|SWIFTT Income: Super|ALL|0
22|incomeg_NOW_OPE|SWIFTT Income: Overseas Pension direct deduction|ALL|0
23|incomeg_NOW_OTH|SWIFTT Income: Other Income|ALL|0
24|INCOMEG_NOW_RENPOR|SWIFTT Income: Rental Properties|ALL|0
25|b_r_income|SWIFTT TENTI:Boarders/Renters(Full Amount)|ALL|0
26|b_r_income_62_2|SWIFTT TENTI:Boarders/Renters (62% including all)|ALL|0
27|nap_income|SWIFTT TENTI:Non Accommodation Payment|ALL|0
28|Otherincome_summed|CMS Evidence: Other Income|ALL|0
29|assetsvalue_summed|CMS Evidence: Assets Value|ALL|0
30|weeklyincome_summed|CMS Evidence: Income from Assets|ALL|0
31|ftcpaid|SWIFTT FTC|ALL|0
32|ftc_income|CMS Evidence: FTC|ALL|0
33|all_board_income|CMS Evidence: Boarders (Full Amount)|ALL|0
34|sum_board_income_62|CMS Evidence: Boarders (62% excluding highest two)|ALL|0
35|sum_board_rent|CMS Evidence: Boarders & Renters (Full Amount)|ALL|0
36|sum_board_rent_62|CMS Evidence: Boarders & Renters (62% including all)|ALL|0
37|minimumftc|CMS Evidence: Minimum FTC|ALL|0
38|asset_income|Asset Assessable Income|ALL|0
39|incomeg_NOW_ASSET|SWIFTT Income: Cash Assets|ALL|0
40|incomeg_NOW_INT|SWIFTT Income: Interest|ALL|0
41|incomeg_NOW_DIV|SWIFTT Income: Dividends|ALL|0
42|sals_personal_income|SALS Personal Income|ALL|0
43|sals_allowance|SALS Allowance|ALL|0
44|irr_ftc|FTC portion|ALL|0
45|irr_js_rate_new|Total rate assessed using Jobseeker Support Rate|ALL|0
46|irr_js_rate|OLD Total rate assessed using Jobseeker Support Rate|OB|0
47|irr_income_new|Total rate assessed using total household income New Boarder Rule New Threshold|ALL|1
48|irr_income_ot_nb|Total rate assessed using total household income New Boarder Rule Old Threshold|OT|1
49|irr_income|Total rate assessed using total household income Old Boarder Rule Old Threshold|OB|1
50|householdtype|CMS Evidence: Household Type|ALL|0
51|num_of_children|Number of Children|ALL|0
52|exception_type|Exception Type|ALL|0
53|incomeg_NOW_CSREG|SWIFTT: Child Support Regular|ALL|0
54|incomeg_NOW_CSPRIV|SWIFTT: Private Child Support|ALL|0
55|incomeg_NOW_CSPART|SWIFTT: Partner's Child Support|ALL|0
56|check|ValidationCheck|ALL|0
;
run;

*-----------------------------------------------------------------------------;
* MACRO FILTER_ACTIVE_COLUMNS                                                 ;
*   - Keeps the columns whose rule is active this run.                        ;
*   - ALL always, OT while old thresholds are active.                         ;
*   - OB only while both old rules are active.                                ;
*   - SPEC_IN: column specification dataset (required).                       ;
*   - SPEC_OUT: active column specification dataset (required).               ;
*-----------------------------------------------------------------------------;

%macro filter_active_columns(spec_in=, spec_out=);
    data &spec_out.;
        set &spec_in.;

        select (rule);
            when ('ALL') output;
            when ('OT') if &ot_active. then output;
            when ('OB') if &ot_active. and &ob_active. then output;
            otherwise;
        end;
    run;
%mend filter_active_columns;

*-----------------------------------------------------------------------------;
* MACRO BUILD_COLUMN_LISTS                                                    ;
*   - Builds column and label lists in specification order.                   ;
*   - SPEC: active column specification dataset (required).                   ;
*   - COLS_MVAR: global macro variable for column names (required).           ;
*   - LABELS_MVAR: global macro variable for LABEL text (required).           ;
*   - Both global macro variables must be declared before the call.           ;
*-----------------------------------------------------------------------------;

%macro build_column_lists(spec=, cols_mvar=, labels_mvar=);
    proc sql noprint;
        select var,
               cats(var, '="', label, '"')
            into :&cols_mvar. separated by ' ',
                 :&labels_mvar. separated by ' '
            from &spec.
            order by col_order;
    quit;
%mend build_column_lists;

%filter_active_columns(spec_in=column_spec, spec_out=column_spec_active);

*-----------------------------------------------------------------------------;
* SR-FR-01: column specification for the suppressed-records file.             ;
*   - Same rules as above, OB columns retire at the cutoff.                   ;
*   - All titles are new, so every one must pass.                             ;
*   - Keep each record on its own line, terminator alone.                     ;
*-----------------------------------------------------------------------------;

data supp_column_spec;
    infile datalines dlm='|' truncover;
    length var $32 label $200 rule $3;
    input col_order var $ label $ rule $ is_new;
    datalines;
1|period_ending_date|Period Ending Date|ALL|1
2|caseid|CMS Case ID|ALL|1
3|primary_swn|Primary Client SWN|ALL|1
4|primary_swn_type|Primary Client Type|ALL|1
5|suppress_reason|Suppression Reason|ALL|1
6|incomerelatedrent|Current IRR in CMS|ALL|1
7|irrchangereason|Last IRR Change Reason|ALL|1
8|irrchange_effective_date|Last IRR Change Date|ALL|1
9|irr_calculated_new|Estimated IRR New Boarder Rule New Threshold|ALL|1
10|irr_calculated_ot_nb|Estimated IRR New Boarder Rule Old Threshold|OT|1
11|irr_calculated|Estimated IRR Old Boarder Rule Old Threshold|OB|1
12|irr_difference_new|IRR Difference New Boarder Rule New Threshold|ALL|1
13|irr_difference_ot_nb|IRR Difference New Boarder Rule Old Threshold|OT|1
14|irr_difference|IRR Difference Old Boarder Rule Old Threshold|OB|1
15|match_nt_nb|Within Window New Boarder Rule New Threshold|ALL|1
16|match_ot_nb|Within Window New Boarder Rule Old Threshold|OT|1
17|match_ot_ob|Within Window Old Boarder Rule Old Threshold|OB|1
18|aga_income_path|AGA Income Change Path Flag|ALL|1
19|aga_js_path|AGAMinimumIRRPathFlag|ALL|1
;
run;

%filter_active_columns(spec_in=supp_column_spec, spec_out=supp_column_spec_active);

*-----------------------------------------------------------------------------;
* Threshold FR-09: S2P naming rule.                                           ;
*   - Under the maximum length, default 120 characters.                       ;
*   - Letters, digits, spaces and underscores only.                           ;
*   - A new column that breaks it stops the run.                              ;
*   - Existing production titles already load into S2P.                       ;
*   - They may use colons, ampersands or percent signs.                       ;
*   - B3 (v6 log, standards §15): those are accepted.                         ;
*   - Logged as one WARNING DQ line, then 20 NOTEs.                           ;
*-----------------------------------------------------------------------------;

data s2p_name_check (keep=var label is_new);
    set column_spec_active supp_column_spec_active;

    if length(label) >= &max_s2p_label_length.
       or prxmatch('/[^A-Za-z0-9 _]/', strip(label));
run;

%global s2p_name_errors s2p_name_existing;

proc sql noprint;
    select coalesce(sum(is_new = 1), 0),
           coalesce(sum(is_new ne 1), 0)
        into :s2p_name_errors trimmed,
             :s2p_name_existing trimmed
        from s2p_name_check;
quit;

*-----------------------------------------------------------------------------;
* MACRO LOG_S2P_NAME_CHECK                                                    ;
*   - Logs the S2P naming check (Threshold FR-09).                            ;
*   - An ERROR for each new title that breaks the rule.                       ;
*   - One WARNING DQ summary for existing titles that do.                     ;
*   - Up to 20 NOTE lines listing those existing titles.                      ;
*   - No parameters. Does not stop the run.                                   ;
*-----------------------------------------------------------------------------;

%macro log_s2p_name_check();
    %if &s2p_name_existing. > 0 %then %do;
        %put WARNING: DQ - &s2p_name_existing. existing S2P titles break FR-09 (accepted).;

        %if &s2p_name_existing. > 20 %then
            %put NOTE: [log_s2p_name_check] First 20 of &s2p_name_existing. titles listed.;
    %end;

    data _null_;
        set s2p_name_check;

        if is_new = 1 then
            put 'ERROR: New column breaches the S2P naming standard: ' var= label=;
        else do;
            n_existing + 1;

            if n_existing <= 20 then
                put 'NOTE: S2P naming (existing title, unchanged): ' var= label=;
        end;
    run;
%mend log_s2p_name_check;

%log_s2p_name_check();

*-----------------------------------------------------------------------------;
* MACRO STOP_ON_NAME_ERRORS                                                   ;
*   - Stops the run when a new title breaks FR-09.                            ;
*   - Runs before any output is written.                                      ;
*   - No parameters. Reads S2P_NAME_ERRORS.                                   ;
*-----------------------------------------------------------------------------;

%macro stop_on_name_errors();
    %if &s2p_name_errors. > 0 %then %do;
        %put ERROR: [stop_on_name_errors] &s2p_name_errors. new column title(s) breach FR-09.;
        %put ERROR: [stop_on_name_errors] Stopping before any output is written.;
        %abort cancel;
    %end;
%mend stop_on_name_errors;

%stop_on_name_errors();

*-----------------------------------------------------------------------------;
* Column and label lists, in specification order.                             ;
*-----------------------------------------------------------------------------;

%global final_var_list label_list supp_var_list supp_label_list;

%build_column_lists(spec=column_spec_active,
                    cols_mvar=final_var_list,
                    labels_mvar=label_list);

%put NOTE: Active output columns=&final_var_list.;

%build_column_lists(spec=supp_column_spec_active,
                    cols_mvar=supp_var_list,
                    labels_mvar=supp_label_list);

%put NOTE: Suppressed-records file columns=&supp_var_list.;

*-----------------------------------------------------------------------------;
* Final extract and S2P feed in one pass.                                     ;
*   - RETAIN before SET fixes the column order to the spec.                   ;
*   - Y and N rows both go to history (AGA FR-05).                            ;
*   - AGA-only rows held from S2P unless AGA_ROWS_TO_S2P is Y (D4).           ;
*   - STHP_TRANSFORM stages S2P as STHPSTAG.D, name, 6-digit date.            ;
*   - For example DHSG_TEN_INCOME_CHG_S2P261026 for 26OCT2026.                ;
*   - SAS names are at most 32 characters.                                    ;
*   - Dataset name at most 25 characters, staged total 29.                    ;
*-----------------------------------------------------------------------------;

data hsg_tenancy_income_change (keep=&final_var_list.)
     hsg_ten_income_chg_s2p (keep=&final_var_list.);
    retain &final_var_list.;
    set compare_irr;
    format period_ending_date date9.;
    label &label_list.;

    output hsg_tenancy_income_change;

    if IRR_Changes_Due_Solely_to_AGA ne 'Y'
       or "%upcase(&aga_rows_to_s2p.)" = 'Y' then output hsg_ten_income_chg_s2p;
run;

*-----------------------------------------------------------------------------;
* SR-FR-01: suppressed-records file.                                          ;
*   - Every row suppressed this period, with its reason.                      ;
*   - Column order and titles from SUPP_COLUMN_SPEC.                          ;
*-----------------------------------------------------------------------------;

data hsg_irr_suppressed (keep=&supp_var_list.);
    retain &supp_var_list.;
    set chk_suppressed;
    format period_ending_date irrchange_effective_date date9.;
    label &supp_label_list.;
run;

*-----------------------------------------------------------------------------;
* MACRO LOG_ROW_COUNTS                                                        ;
*   - Logs rows to HSGDAY, to S2P and held as AGA-only.                       ;
*   - Checks held-back rows against the suppressed-records file.              ;
*   - No parameters. Reads N_SUPP_AGA from LOG_SUPPRESSION_COUNTS.            ;
*   - WARNING when the two counts differ (SR-FR-01).                          ;
*   - Row counts come from table metadata, not a data read.                   ;
*-----------------------------------------------------------------------------;

%macro log_row_counts();
    %local n_all n_s2p n_held dsid rc;

    %let dsid = %sysfunc(open(hsg_tenancy_income_change));
    %let n_all = %sysfunc(attrn(&dsid., nlobs));
    %let rc = %sysfunc(close(&dsid.));

    %let dsid = %sysfunc(open(hsg_ten_income_chg_s2p));
    %let n_s2p = %sysfunc(attrn(&dsid., nlobs));
    %let rc = %sysfunc(close(&dsid.));

    %let n_held = %eval(&n_all. - &n_s2p.);

    %put NOTE: [log_row_counts] Rows to HSGDAY=&n_all., rows to S2P=&n_s2p.,;
    %put NOTE: [log_row_counts] held back as AGA-only=&n_held..;

    %if &n_held. ne &n_supp_aga. %then %do;
        %put WARNING: [log_row_counts] &n_held. row(s) held back from S2P but &n_supp_aga.;
        %put WARNING: [log_row_counts] AGA row(s) in the suppressed-records file - investigate.;
    %end;
%mend log_row_counts;

%log_row_counts();

*-----------------------------------------------------------------------------;
* MACRO DAILY_UPDATE                                                          ;
*   - Daily snapshot history, replacing the current period for reruns.        ;
*   - LIBNAME: library of the history table (positional, required).           ;
*   - TABLE_NAME: WORK table and history table name (required).               ;
*   - Creates the history table on the first run.                             ;
*-----------------------------------------------------------------------------;

%macro daily_update(libname, table_name);
    %if %sysfunc(exist(&libname..&table_name.)) %then %do;
        data &libname..&table_name.;
            set &libname..&table_name. (where=(period_ending_date ne "&end_period."d))
                &table_name.;
        run;
    %end;
    %else %do;
        %put NOTE: Data set &libname..&table_name. does not exist. Creating it for 1st time;

        data &libname..&table_name.;
            set &table_name.;
        run;
    %end;
%mend daily_update;

*-----------------------------------------------------------------------------;
* MACRO CHECK_JOB_STATUS                                                      ;
*   - Stops before history update and S2P email on failure.                   ;
*   - Failure means SYSCC above 4 (standards §14.3).                          ;
*   - Warnings, SYSCC of 4, do not stop the run.                              ;
*   - No parameters. Writes an ERROR and cancels on failure.                  ;
*-----------------------------------------------------------------------------;

%macro check_job_status();
    %if &syscc. > 4 %then %do;
        %put ERROR: [check_job_status] A step failed (&=syscc.). HSGDAY history and the S2P;
        %put ERROR: [check_job_status] email are NOT updated for &end_period..;
        %abort cancel;
    %end;

    %put NOTE: [check_job_status] &=syscc. - writing history and sending the S2P file.;
%mend check_job_status;

%check_job_status();

%daily_update(hsgday, hsg_tenancy_income_change);

*-----------------------------------------------------------------------------;
* Email the S2P extract to the S2P inbox.                                     ;
*-----------------------------------------------------------------------------;

%sthp_transform(input_table=hsg_ten_income_chg_s2p,
                extract_date=&end_period.,
                subject_header=Housing IRR Income Report,
                primary_email_address=&emstp_prim.,
                additional_recipients=&emstp_add.,
                csv_filename=&out_file_name.,
                from=&emstp_from.,
                replyto=&emstp_from.,
                body=Report for &end_period.,
                body_nodata=No data for &end_period.);

*-----------------------------------------------------------------------------;
* MACRO SEND_SUPPRESSED_FILE                                                  ;
*   - Emails the suppressed-records file to its own mailbox.                  ;
*   - Never to the S2P task inbox (SR-FR-01).                                 ;
*   - No parameters. Reads the SUPP_ settings and EMSTP_PRIM.                 ;
*   - Also reads EMSTP_FROM and END_PERIOD.                                   ;
*   - NOTE when switched off.                                                 ;
*   - WARNING when no mailbox, or the S2P task mailbox.                       ;
*   - ERROR if an earlier step failed. Never cancels the run.                 ;
*-----------------------------------------------------------------------------;

%macro send_suppressed_file();
    %if %upcase(&supp_to_s2p.) ne Y %then %do;
        %put NOTE: [send_suppressed_file] supp_to_s2p=&supp_to_s2p.: file not sent.;
    %end;
    %else %if %length(%superq(supp_emstp_prim)) = 0 %then %do;
        %put WARNING: [send_suppressed_file] supp_emstp_prim is not set in the control table.;
        %put WARNING: [send_suppressed_file] Suppressed-records file NOT sent for &end_period..;
    %end;
    %else %if %qupcase(%superq(supp_emstp_prim))
              = %qupcase(%superq(emstp_prim)) %then %do;
        %*--------------------------------------------------------------------;
        %* S2P raises a task for every task inbox row.                        ;
        %*   - So the file must never go there (SR-D1).                       ;
        %*--------------------------------------------------------------------;

        %put WARNING: [send_suppressed_file] supp_emstp_prim is the S2P task mailbox.;
        %put WARNING: [send_suppressed_file] Suppressed-records file NOT sent for &end_period..;
    %end;
    %else %if &syscc. > 4 %then %do;
        %put ERROR: [send_suppressed_file] A step failed (&=syscc.).;
        %put ERROR: [send_suppressed_file] Suppressed-records file NOT sent for &end_period..;
    %end;
    %else %do;
        %sthp_transform(input_table=hsg_irr_suppressed,
                        extract_date=&end_period.,
                        subject_header=Housing IRR Suppressed Records,
                        primary_email_address=&supp_emstp_prim.,
                        additional_recipients=&supp_emstp_add.,
                        csv_filename=&supp_out_file_name.,
                        from=&emstp_from.,
                        replyto=&emstp_from.,
                        body=Suppressed records for &end_period.,
                        body_nodata=No suppressed records for &end_period.);

        %put NOTE: [send_suppressed_file] Suppressed-records file sent for &end_period..;
    %end;
%mend send_suppressed_file;

%send_suppressed_file();

************************************************************************************;
**** END OF JOB                                                                 ****;
************************************************************************************;

%put NOTE: Job completed with &=syscc.;
