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
**** 20DEC2026  Rob Rangi      DMAID-16587                                      ****;
****            v11: names now say what they hold. No change to any             ****;
****              calculation, to which rows are suppressed or to any output.   ****;
****              Columns, macro variables, datasets, macros and formats        ****;
****                renamed. Output column names, titles and order unchanged.   ****;
****              Source columns are renamed after they are read.               ****;
****              Internal names are mapped to the output names once, when      ****;
****                each output is built (Section 11).                          ****;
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
*   - DEFAULT_AGA_EFFECTIVE_DATE: latest 1 April on or before period end      ;
*     (FR-10).                                                                ;
*   - DEFAULT_STRICT_OPTIONS: Y in all environments except PROD (H3).         ;
*   - Switch strict options on in DEV first.                                  ;
*-----------------------------------------------------------------------------;

data _null_;
    period_end_date = input("&odate.", yymmdd8.);
    aga_date = mdy(4, 1, year(period_end_date) - (month(period_end_date) < 4));

    call symputx('default_aga_effective_date', put(aga_date, date9.), 'G');
    call symputx('default_strict_options', ifc(upcase("&env.") = 'PROD', 'N', 'Y'),
        'G');
run;

*-----------------------------------------------------------------------------;
* AGA processing parameter defaults.                                          ;
*   - Applied only where the control table gave no value.                     ;
*   - AGA_EFFECTIVE_DATE defaults to the derived 1 April.                     ;
*   - NAP_DATE_VAR: NA_PAYMENTS effective date column (B2).                   ;
*-----------------------------------------------------------------------------;

%default_param(aga_effective_date, &default_aga_effective_date.);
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
%default_param(strict_options, &default_strict_options.);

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
* MACRO CHECK_NUMERIC_PARAMETERS                                              ;
*   - Checks listed macro variables exist and are numeric.                    ;
*   - PARAMETER_NAMES: space-separated names (positional, required).          ;
*   - Logs an ERROR for every failure, does not stop.                         ;
*   - Adds failures to the caller ERROR_COUNT local variable.                 ;
*   - Caller must declare and initialise ERROR_COUNT first.                   ;
*-----------------------------------------------------------------------------;

%macro check_numeric_parameters(parameter_names);
    %local i parameter_name;

    %do i = 1 %to %sysfunc(countw(&parameter_names., %str( )));
        %let parameter_name = %scan(&parameter_names., &i., %str( ));

        %if not %symexist(&parameter_name.) %then %do;
            %put ERROR: Required macro variable &parameter_name. was not created.;
            %let error_count = %eval(&error_count. + 1);
        %end;
        %else %if %length(%superq(&parameter_name.)) = 0 %then %do;
            %put ERROR: Macro variable &parameter_name. is blank.;
            %let error_count = %eval(&error_count. + 1);
        %end;
        %else %if %sysfunc(inputn(%superq(&parameter_name.), best32.)) = . %then %do;
            %put ERROR: Macro variable &parameter_name. is non-numeric.;
            %put ERROR- Current value=%superq(&parameter_name.);
            %let error_count = %eval(&error_count. + 1);
        %end;
    %end;
%mend check_numeric_parameters;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_NUMERIC_PARAMETERS                                             ;
*   - Cancels the run if a listed macro variable is unusable.                 ;
*   - Fails when missing, blank or not numeric.                               ;
*   - PARAMETER_NAMES: space-separated names (positional, required).          ;
*   - Positional to match all existing calls (§13.2, v4 N1).                  ;
*   - Reports every failing variable before cancelling the run.               ;
*-----------------------------------------------------------------------------;

%macro assert_numeric_parameters(parameter_names);
    %local error_count;
    %let error_count = 0;

    %check_numeric_parameters(&parameter_names.);

    %if &error_count. > 0 %then %do;
        %put ERROR: [assert_numeric_parameters] &error_count. check(s) failed - stopping.;
        %abort cancel;
    %end;
%mend assert_numeric_parameters;

*-----------------------------------------------------------------------------;
* MACRO CHECK_YES_NO_PARAMETER                                                ;
*   - Checks a switch macro variable holds Y or N.                            ;
*   - NAME: macro variable name (positional, required).                       ;
*   - Adds failures to the caller ERROR_COUNT local variable.                 ;
*-----------------------------------------------------------------------------;

%macro check_yes_no_parameter(name);
    %if %qupcase(%superq(&name.)) ne Y
        and %qupcase(%superq(&name.)) ne N %then %do;
        %put ERROR: [check_yes_no_parameter] &name. must be Y or N.;
        %put ERROR- [check_yes_no_parameter] Value found: %superq(&name.);
        %let error_count = %eval(&error_count. + 1);
    %end;
%mend check_yes_no_parameter;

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

    %check_yes_no_parameter(strict_options);
    %check_yes_no_parameter(supp_to_s2p);

    %check_numeric_parameters(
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
*   - REPORT_PERIOD_END: the order date ODATE.                                ;
*   - REPORT_PERIOD_START: first day of the PERIOD-day window.                ;
*   - Both stored as DATE9. global macro variables.                           ;
*   - OLD_BOARDER_RULE_ACTIVE: OT/OB old boarder rule, before cutoff only     ;
*     (FR-07).                                                                ;
*   - OLD_THRESHOLD_ACTIVE: OT/NB old threshold, new boarder rule, permanent. ;
*-----------------------------------------------------------------------------;

data _null_;
    period_end_date = input("&odate.", yymmdd8.);
    period_start_date = period_end_date - (&period. - 1);
    old_boarder_rule_active = (period_end_date < "&boarder_rule_cutoff."d);

    call symputx('report_period_end', put(period_end_date, date9.), 'G');
    call symputx('report_period_start', put(period_start_date, date9.), 'G');
    call symputx('old_boarder_rule_active', old_boarder_rule_active, 'G');
run;

%let old_threshold_active = 1;

%put NOTE: &=report_period_start &=report_period_end;

*-----------------------------------------------------------------------------;
* Derive report view date from the tenancy mart.                              ;
*   - Read after validation so bad parameters fail first.                     ;
*   - Reads first row of HSGMART.TENANCY_CASE_DAILY only.                     ;
*   - Stores DATA_EXTRACTED_DATE in global macro MART_EXTRACT_DATE.           ;
*   - Value formatted as DATE9. for date literal use.                         ;
*   - Normally equals the reporting period end date.                          ;
*   - Reruns may be later, capturing backdated evidence.                      ;
*-----------------------------------------------------------------------------;

data _null_;
    set hsgmart.tenancy_case_daily (obs=1 keep=data_extracted_date);
    call symputx('mart_extract_date', put(data_extracted_date, date9.), 'G');
run;

%put NOTE: &=mart_extract_date;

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
    %put NOTE: &=old_boarder_rule_active;
    %put NOTE: &=old_threshold_active;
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
*   - MILESTONE_WINDOW_END: MART_EXTRACT_DATE plus                            ;
*     MILESTONE_EXPECTED_END_DT_VALUE days.                                   ;
*   - Milestones expected to end within this window are excluded.             ;
*-----------------------------------------------------------------------------;

%let milestone_window_end = %sysfunc(intnx(day, "&mart_extract_date."d,
                       &milestone_expected_end_dt_value.), date9.);

%put NOTE: Milestone exclusion threshold date=&milestone_window_end.;

*-----------------------------------------------------------------------------;
* MACRO GET_COLUMN_ATTRIBUTES                                                 ;
*   - Looks up a variable position and format on a dataset.                   ;
*   - DS: dataset name (positional, required).                                ;
*   - VAR: variable name (positional, required).                              ;
*   - POSITION_OUT: caller variable receiving position, 0 if absent.          ;
*   - FORMAT_OUT: caller variable receiving uppercase format, else blank.     ;
*   - Generates no text, so safe inside function-style macros.                ;
*-----------------------------------------------------------------------------;

%macro get_column_attributes(ds, var, position_out, format_out);
    %local dsid rc;
    %let &position_out. = 0;
    %let &format_out. =;
    %let dsid = %sysfunc(open(&ds.));

    %if &dsid. > 0 %then %do;
        %let &position_out. = %sysfunc(varnum(&dsid., &var.));
        %if &&&position_out. > 0 %then
            %let &format_out. = %upcase(%sysfunc(varfmt(&dsid., &&&position_out.)));
        %let rc = %sysfunc(close(&dsid.));
    %end;
%mend get_column_attributes;

*-----------------------------------------------------------------------------;
* MACRO SAS_DATE_EXPRESSION                                                   ;
*   - Returns expression giving a SAS date from date or datetime.             ;
*   - DS: dataset holding the variable (positional, required).                ;
*   - VAR: variable name (positional, required, v4 N1).                       ;
*   - Output example: datepart(changed_date), for assignment right side.      ;
*   - Writes a WARNING when the variable has no format.                       ;
*-----------------------------------------------------------------------------;

%macro sas_date_expression(ds, var);
    %*------------------------------------------------------------------------;
    %* Type decided once per table from variable format (M1).                 ;
    %*   - FMTINFO category DATETIME uses DATEPART.                           ;
    %*   - Any other format returns the variable unchanged.                   ;
    %*   - No format: value-range fallback, WARNING requests the DDL.         ;
    %*------------------------------------------------------------------------;

    %local column_position column_format format_name format_category;
    %let format_category =;
    %get_column_attributes(&ds., &var., column_position, column_format);

    %if %length(&column_format.) > 0 %then %do;
        %let format_name = %sysfunc(prxchange(s/[0-9.]+$//, 1, &column_format.));
        %let format_category = %upcase(%sysfunc(fmtinfo(&format_name., cat)));
    %end;

    %if &format_category. = DATETIME %then datepart(&var.);
    %else %if %length(&column_format.) > 0 %then &var.;
    %else %do;
        %put WARNING: [sas_date_expression] &ds..&var. has no format.;
        %put WARNING- [sas_date_expression] Date or datetime decided by value range.;
        %put WARNING- [sas_date_expression] Confirm the DDL for &ds..&var..;
        ifn(&var. > 1e7, datepart(&var.), &var.)
    %end;
%mend sas_date_expression;

*-----------------------------------------------------------------------------;
* MACRO COLUMN_EXISTS                                                         ;
*   - Returns 1 if variable exists on dataset, else 0.                        ;
*   - DS: dataset name (positional, required).                                ;
*   - VAR: variable name (positional, required).                              ;
*   - Output is text, for use in macro IF conditions.                         ;
*-----------------------------------------------------------------------------;

%macro column_exists(ds, var);
    %local column_position column_format;
    %get_column_attributes(&ds., &var., column_position, column_format);
    %eval(&column_position. > 0)
%mend column_exists;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_ROW_COUNT                                                      ;
*   - Checks a dataset row count without reading the data.                    ;
*   - DS: dataset name (required).                                            ;
*   - LABEL: name used in log messages (required).                            ;
*   - MIN: fewest rows allowed, default 1. Fewer cancels run.                 ;
*   - MAX: most rows expected, optional. More writes a WARNING.               ;
*-----------------------------------------------------------------------------;

%macro assert_row_count(ds=, label=, min=1, max=);
    %local dsid row_count rc;
    %let row_count = 0;
    %let dsid = %sysfunc(open(&ds.));

    %if &dsid. > 0 %then %do;
        %let row_count = %sysfunc(attrn(&dsid., nlobs));
        %let rc = %sysfunc(close(&dsid.));
    %end;

    %if &row_count. < &min. %then %do;
        %put ERROR: [assert_row_count] &label. has &row_count. row(s), minimum &min..;
        %put ERROR- [assert_row_count] Check the source data for &ds..;
        %abort cancel;
    %end;

    %if %length(&max.) > 0 %then %do;
        %if &row_count. > &max. %then %do;
            %put WARNING: [assert_row_count] &label. has &row_count. row(s), expected &max..;
        %end;
    %end;

    %put NOTE: [assert_row_count] &label. has &row_count. row(s).;
%mend assert_row_count;

*-----------------------------------------------------------------------------;
* MACRO TAX_BAND_STATEMENTS                                                   ;
*   - Generates FCMP statements that tax UNTAXED_AMOUNT band by band.         ;
*   - Reads TAX_BAND_COUNT, TAX_BAND_FLOOR_n and TAX_BAND_RATE_n.             ;
*   - Bands must be ordered from the highest floor down.                      ;
*   - Band rates are fixed as constants, so no lookups.                       ;
*-----------------------------------------------------------------------------;

%macro tax_band_statements();
    %local i;

    %do i = 1 %to &tax_band_count.;
        if untaxed_amount > &&tax_band_floor_&i. then do;
            net_amount = net_amount + (1 - &&tax_band_rate_&i.) * (untaxed_amount
                - &&tax_band_floor_&i.);
            untaxed_amount = &&tax_band_floor_&i.;
        end;
    %end;
%mend tax_band_statements;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_JS_RATE_CODES                                                  ;
*   - Cancels the run unless all five household types have rates.             ;
*   - FORMAT_DATA: CNTLIN dataset the format was built from.                  ;
*   - LABEL: name used in log messages.                                       ;
*   - Writes a NOTE on success, an ERROR on failure.                          ;
*-----------------------------------------------------------------------------;

%macro assert_js_rate_codes(format_data=, label=);
    %*------------------------------------------------------------------------;
    %* Missing SRTET 003 to 008 rows go unnoticed (v5 H1).                    ;
    %*   - For example, rows not loaded for a new AGA year.                   ;
    %*   - JS minimum IRR is dropped for that household type.                 ;
    %*   - The pre-AGA counterfactual becomes 0.                              ;
    %*------------------------------------------------------------------------;

    %local household_types_found;

    proc sql noprint;
        select count(distinct start)
            into :household_types_found trimmed
            from &format_data.
            where start in ('HHTYPE1' 'HHTYPE2' 'HHTYPE3' 'HHTYPE4' 'HHTYPE5')
              and not missing(label)
              and strip(label) ne '.';
    quit;

    %if &household_types_found. ne 5 %then %do;
        %put ERROR: [assert_js_rate_codes] &label. format has &household_types_found. of 5;
        %put ERROR- [assert_js_rate_codes] household types.;
        %put ERROR- [assert_js_rate_codes] Check SRTET 003 004 005 007 008 in &format_data..;
        %abort cancel;
    %end;

    %put NOTE: [assert_js_rate_codes] &label. format holds all 5 household types.;
%mend assert_js_rate_codes;

*-----------------------------------------------------------------------------;
* MACRO ASSERT_OLD_THRESHOLD_BELOW_NEW                                        ;
*   - Cancels the run unless old thresholds are below current.                ;
*   - Traceability: Threshold FR-10, TC-17.                                   ;
*   - No parameters. Reads current and old tenant thresholds.                 ;
*   - Writes an ERROR to the log on failure.                                  ;
*-----------------------------------------------------------------------------;

%macro assert_old_threshold_below_new();
    %*------------------------------------------------------------------------;
    %* Missing new AGA year SRTET rows make old equal new.                    ;
    %*   - The run then stops.                                                ;
    %*   - Runbook F11: check the SRTET load before 1 April.                  ;
    %*------------------------------------------------------------------------;

    %if %sysevalf(&sole_tenant_old_threshold. >= &sole_tenant_new_threshold.)
        or %sysevalf(&other_tenant_old_threshold. >= &other_tenant_new_threshold.)
        %then %do;
        %put ERROR: [assert_old_threshold_below_new] Pre-AGA threshold is not lower;
        %put ERROR- [assert_old_threshold_below_new] than the current one.;
        %put ERROR- [assert_old_threshold_below_new] sole &sole_tenant_old_threshold. vs &sole_tenant_new_threshold.,;
        %put ERROR- [assert_old_threshold_below_new] other &other_tenant_old_threshold. vs &other_tenant_new_threshold..;
        %put ERROR- [assert_old_threshold_below_new] Check SRTET 046, 051 at &aga_effective_date..;
        %abort cancel;
    %end;
%mend assert_old_threshold_below_new;

************************************************************************************;
**** SECTION 2(A): TAX RATES                                                    ****;
**** - Loads Code G tax bands in effect at period end                           ****;
**** - Cancels the run if no tax bands are found                                ****;
**** - Defines NET_WEEKLY_PAY net pay function, used in Section 5               ****;
**** - Derives secondary tax rate SECONDARY_TAX_RATE                            ****;
**** - Derives net weekly pay for minimum wage earners                          ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Select Code G tax bands in effect at period end.                            ;
*   - Sorted from the highest barrier down.                                   ;
*   - Keeps only the barrier and rate columns.                                ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.tax out=current_tax_bands (keep=barrier taxrate);
    where %extswf(&mart_extract_date.)
      and taxstdt le "&report_period_end."d
      and (taxenddt is null or taxenddt gt "&report_period_end."d)
      and taxcde = 'G';
    by descending barrier;
run;

%assert_row_count(ds=current_tax_bands, label=Code G tax bands);

*-----------------------------------------------------------------------------;
* Load tax bands into macro variables for NET_WEEKLY_PAY.                     ;
*   - TAX_BAND_FLOOR_n: band lower barrier, highest band first.               ;
*   - TAX_BAND_RATE_n: tax rate applied within that band.                     ;
*   - BEST32. keeps full precision of both values.                            ;
*-----------------------------------------------------------------------------;

proc sql noprint;
    select strip(put(barrier, best32.)), strip(put(taxrate, best32.))
        into :tax_band_floor_1-, :tax_band_rate_1-
        from current_tax_bands
        order by barrier desc;
quit;

%let tax_band_count = &sqlobs.;

%put NOTE: &=tax_band_count;

*-----------------------------------------------------------------------------;
* Define the NET_WEEKLY_PAY function in WORK.FUNCS.                           ;
*   - Returns weekly net pay for a weekly gross AMOUNT.                       ;
*   - Applies each band rate, working down from the top.                      ;
*   - Band values are compiled in as constants.                               ;
*   - CMPLIB is appended to, keeping any site setting.                        ;
*-----------------------------------------------------------------------------;

options append=(cmplib=work.funcs);

proc fcmp outlib=work.funcs.taxmweek;
    function net_weekly_pay(amount);
        untaxed_amount = amount;
        net_amount = 0;

        %tax_band_statements();

        return(net_amount);
    endsub;
run;

*-----------------------------------------------------------------------------;
* Derive the secondary tax rate SECONDARY_TAX_RATE.                           ;
*   - Tax code S rate converted from percent to decimal.                      ;
*   - Last row is used, WARNING when more than one.                           ;
*-----------------------------------------------------------------------------;

data _null_;
    set swffull.tax_code_mapping end=eof;
    where %extswfnm(&mart_extract_date.) and tax_code = 'S';

    if eof then do;
        call symputx('secondary_tax_rate', put(tax_rate / 100, 7.3), 'G');

        if _n_ > 1 then
            put 'WARNING: [secondary_tax_rate] ' _n_ 'tax code S rows, last row used.';
    end;
run;

%assert_numeric_parameters(secondary_tax_rate);

%put NOTE: &=secondary_tax_rate;

*-----------------------------------------------------------------------------;
* Derive weekly net pay for minimum wage earners.                             ;
*   - MINIMUM_WAGE_NET_PAY_20_HOURS: net pay for 20 hours.                    ;
*   - MINIMUM_WAGE_NET_PAY_30_HOURS: net pay for 30 hours.                    ;
*-----------------------------------------------------------------------------;

data _null_;
    minimum_wage_net_pay_20_hours = net_weekly_pay(20 * &minimum_wage.);
    minimum_wage_net_pay_30_hours = net_weekly_pay(30 * &minimum_wage.);

    call symputx('minimum_wage_net_pay_20_hours',
        put(minimum_wage_net_pay_20_hours, 10.2), 'G');
    call symputx('minimum_wage_net_pay_30_hours',
        put(minimum_wage_net_pay_30_hours, 10.2), 'G');
run;

%put NOTE: &=minimum_wage_net_pay_20_hours &=minimum_wage_net_pay_30_hours;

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

proc sort data=swffull.fsrtt out=ftc_rate_history (keep=effectdt firch0015 subch0012);
    where %extswfnm(&mart_extract_date.) and effectdt <= "&report_period_end."d;
    by effectdt;
run;

*-----------------------------------------------------------------------------;
* Derive current and pre-AGA FTC rates in one pass.                           ;
*   - Current: latest effective record.                                       ;
*   - Pre-AGA: latest record before AGA effective date.                       ;
*   - Pre-AGA values are only set when such a record exists.                  ;
*-----------------------------------------------------------------------------;

data _null_;
    set ftc_rate_history end=eof;
    retain rate_before_aga_found 0 first_child_rate_before_aga
        other_child_rate_before_aga .;

    if effectdt < "&aga_effective_date."d then do;
        rate_before_aga_found = 1;
        first_child_rate_before_aga = firch0015;
        other_child_rate_before_aga = subch0012;
    end;

    if eof then do;
        call symputx('ftc_first_child_rate', put(firch0015, 7.2), 'G');
        call symputx('ftc_other_child_rate', put(subch0012, 7.2), 'G');

        if rate_before_aga_found then do;
            call symputx('ftc_first_child_rate_before_aga',
                put(first_child_rate_before_aga, 7.2), 'G');
            call symputx('ftc_other_child_rate_before_aga',
                put(other_child_rate_before_aga, 7.2), 'G');
        end;
    end;
run;

%assert_numeric_parameters(
    ftc_first_child_rate ftc_other_child_rate ftc_first_child_rate_before_aga
    ftc_other_child_rate_before_aga
);

%put NOTE: Current FTC First Child Rate (0-15)=&ftc_first_child_rate.;
%put NOTE: Current FTC Second Child Rate (0-12)=&ftc_other_child_rate.;
%put NOTE: Pre-AGA FTC First Child Rate (0-15)=&ftc_first_child_rate_before_aga.;
%put NOTE: Pre-AGA FTC Second Child Rate (0-12)=&ftc_other_child_rate_before_aga.;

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
          out=benefit_rate_history (keep=srtecde reffecdt ratepw ratedec2 abrate
                             rename=(srtecde=benefit_rate_code
                                     reffecdt=rate_effective_date
                                     ratepw=weekly_rate
                                     ratedec2=rate_description
                                     abrate=threshold_amount));
    where %extswf(&mart_extract_date.) and reffecdt <= "&report_period_end."d;
    by srtecde reffecdt;
run;

*-----------------------------------------------------------------------------;
* Derive all household-type rate outputs in one pass.                         ;
*   - LATEST_BENEFIT_RATES: latest record per code, used in Section 4(C).     ;
*   - Pre-AGA values: latest record before the AGA date.                      ;
*   - 051 sets SOLE_TENANT_NEW_THRESHOLD and SOLE_TENANT_OLD_THRESHOLD.       ;
*   - 046 sets OTHER_TENANT_NEW_THRESHOLD and OTHER_TENANT_OLD_THRESHOLD.     ;
*   - 003 maps to HHTYPE3: single under 25.                                   ;
*   - 004 maps to HHTYPE4: single 25 and over.                                ;
*   - 005 maps to HHTYPE5: sole parent.                                       ;
*   - 007 maps to HHTYPE2: couple with no children.                           ;
*   - 008 maps to HHTYPE1: couple with children.                              ;
*   - Writes current and pre-AGA JS rate CNTLIN datasets.                     ;
*-----------------------------------------------------------------------------;

data latest_benefit_rates (keep=benefit_rate_code rate_effective_date weekly_rate
     rate_description threshold_amount)
     js_rate_format_data (keep=fmtname type start label)
     js_rate_before_aga_format_data (keep=fmtname type start label);
    set benefit_rate_history;
    by benefit_rate_code rate_effective_date;
    length fmtname $32 type $1 start $8 label $32;
    retain rate_before_aga_found weekly_rate_before_aga threshold_amount_before_aga;

    if first.benefit_rate_code then do;
        rate_before_aga_found = 0;
        call missing(weekly_rate_before_aga, threshold_amount_before_aga);
    end;

    if rate_effective_date < "&aga_effective_date."d then do;
        rate_before_aga_found = 1;
        weekly_rate_before_aga = weekly_rate;
        threshold_amount_before_aga = threshold_amount;
    end;

    if last.benefit_rate_code then do;
        output latest_benefit_rates;

        select (benefit_rate_code);
            when ('051') do;
                call symputx('sole_tenant_new_threshold', put(threshold_amount, 9.2),
                    'G');
                if rate_before_aga_found then
                    call symputx('sole_tenant_old_threshold',
                        put(threshold_amount_before_aga, 9.2), 'G');
            end;
            when ('046') do;
                call symputx('other_tenant_new_threshold', put(threshold_amount, 9.2),
                    'G');
                if rate_before_aga_found then
                    call symputx('other_tenant_old_threshold',
                        put(threshold_amount_before_aga, 9.2), 'G');
            end;
            when ('003', '004', '005', '007', '008') do;
                select (benefit_rate_code);
                    when ('003') start = 'HHTYPE3';
                    when ('004') start = 'HHTYPE4';
                    when ('005') start = 'HHTYPE5';
                    when ('007') start = 'HHTYPE2';
                    when ('008') start = 'HHTYPE1';
                    otherwise;
                end;

                type = 'C';
                fmtname = 'household_type_js_rate';
                label = strip(put(weekly_rate, best32.));
                output js_rate_format_data;

                if rate_before_aga_found then do;
                    fmtname = 'hh_type_js_rate_before_aga';
                    label = strip(put(weekly_rate_before_aga, best32.));
                    output js_rate_before_aga_format_data;
                end;
            end;
            otherwise;
        end;
    end;
run;

proc format cntlin=js_rate_format_data;
run;

proc format cntlin=js_rate_before_aga_format_data;
run;

%assert_js_rate_codes(format_data=js_rate_format_data, label=Current JS rate);
%assert_js_rate_codes(format_data=js_rate_before_aga_format_data,
    label=Pre-AGA JS rate);

%assert_numeric_parameters(sole_tenant_new_threshold other_tenant_new_threshold
    sole_tenant_old_threshold other_tenant_old_threshold);

%assert_old_threshold_below_new();

%put NOTE: Current Sole Tenant Threshold=&sole_tenant_new_threshold.;
%put NOTE: Previous Sole Tenant Threshold=&sole_tenant_old_threshold.;
%put NOTE: Current Other Tenant Threshold=&other_tenant_new_threshold.;
%put NOTE: Previous Other Tenant Threshold=&other_tenant_old_threshold.;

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
          out=tenancy_cases (keep=caseid num_of_children age_youngest
                                 householdtype incomerelatedrent)
          nodupkey;
    where mod("&report_period_end."d - pre_transfer_tenancystartdate, &period.) = 0
      and pre_transfer_tenancystartdate le "&report_period_start."d
      and (incomerelatedrent < marketrent or marketrent = .);
    by caseid;
run;

%use_fmt(tenancy_cases, caseid, tenancy_case_id);

*-----------------------------------------------------------------------------;
* Waitlist cohort.                                                            ;
*   - Excludes cases whose primary SWN is a tenancy primary SWN.              ;
*   - Active waitlist entries only (MSDHWLES1).                               ;
*   - Same period cycle and rent rules as tenancy cohort.                     ;
*-----------------------------------------------------------------------------;

%use_fmt(hsgmart.tenancy_case_daily, swn, tenancy_swn);

proc sort data=hsgmart.register_case_daily
          out=waitlist_cases (keep=caseid num_of_children age_youngest
                                  householdtype incomerelatedrent)
          nodupkey;
    where put(swn, tenancy_swn.) ne "Y"
      and msd_hsn_waitlist_entry_status = "MSDHWLES1"
      and mod("&report_period_end."d - waitlist_startdate, &period.) = 0
      and waitlist_startdate le "&report_period_start."d
      and (incomerelatedrent < marketrent or marketrent = .);
    by caseid;
run;

%use_fmt(waitlist_cases, caseid, waitlist_case_id);

*-----------------------------------------------------------------------------;
* Case participants for both cohorts.                                         ;
*   - Applicant, partner, additional occupant, child and signatory.           ;
*   - Application roles MSDAPROLE1 to MSDAPROLE5.                             ;
*-----------------------------------------------------------------------------;

proc sort data=hsgmart.tenancy_caseparticipants_daily
          out=tenancy_participants (keep=caseid primary_swn caseparticipantroleid
                                            swn applicationrole role_householdunit
                                            serv srvst pnswn totaldaysincare
                                            outofweeks typeofpaymentortypeofchild age
                                       rename=(serv=service_code
                                               srvst=benefit_status_code
                                               pnswn=partner_swn))
          nodupkey;
    where put(caseid, $tenancy_case_id.) = "Y"
      and applicationrole in ("MSDAPROLE1" "MSDAPROLE2" "MSDAPROLE3"
                              "MSDAPROLE4" "MSDAPROLE5");
    by caseid caseparticipantroleid;
run;

proc sort data=hsgmart.register_caseparticipants_daily
          out=waitlist_participants (keep=caseid primary_swn caseparticipantroleid
                                             swn applicationrole role_householdunit
                                             serv srvst pnswn totaldaysincare
                                             outofweeks typeofpaymentortypeofchild age
                                       rename=(serv=service_code
                                               srvst=benefit_status_code
                                               pnswn=partner_swn))
          nodupkey;
    where put(caseid, $waitlist_case_id.) = "Y"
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

data participants_all_roles;
    length caseid caseparticipantroleid $50;
    set tenancy_participants waitlist_participants;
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

data assessed_participants;
    set participants_all_roles;
    where applicationrole not in ("MSDAPROLE3" "MSDAPROLE4");
run;

%use_fmt(assessed_participants, caseid, reviewed_case_id);
%use_fmt(assessed_participants, caseparticipantroleid, assessed_participant_id);
%use_fmt(assessed_participants, swn, assessed_swn);

*-----------------------------------------------------------------------------;
* Household units above HHUNIT1 with an additional occupant.                  ;
*   - One row per case and household unit.                                    ;
*-----------------------------------------------------------------------------;

proc sort data=participants_all_roles
          out=additional_occupants (keep=caseid role_householdunit);
    where applicationrole = "MSDAPROLE3" and role_householdunit ne "HHUNIT1";
    by caseid role_householdunit;
run;

data additional_occupant_units;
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
    create table case_children as
        select distinct caseid,
                        applicationrole,
                        totaldaysincare,
                        outofweeks,
                        typeofpaymentortypeofchild,
                        role_householdunit,
                        age
            from participants_all_roles
            where put(caseid, $reviewed_case_id.) = 'Y'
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
**** - HOUSEHOLD_FTC_ENTITLEMENT: current and pre-AGA weekly FTC entitlement    ****;
**** - Pre-AGA rate FTC_ENTITLEMENT_BEFORE_AGA supports AGA FR-04               ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Classify custody type from weekly days in care.                             ;
*   - Children in care 2 days or fewer weekly are dropped.                    ;
*   - DIVIDE avoids division-by-zero notes when OUTOFWEEKS is 0.              ;
*   - Input is already in CASEID order, so no sort needed.                    ;
*-----------------------------------------------------------------------------;

data child_custody;
    set case_children (where=(totaldaysincare > 0));
    length custody_type $6;

    weekly_days_in_care = divide(totaldaysincare, outofweeks);

    if 2 < weekly_days_in_care < 5 then custody_type = 'shared';
    else if weekly_days_in_care >= 5 then custody_type = 'full';

    if not missing(custody_type);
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

data child_custody_scenario;
    length has_mixed_custody $1 has_different_days_in_care $1 ftc_custody_scenario 8;
    custody_variation_count = 0;
    day_variation_count = 0;

    do until (last.caseid);
        set child_custody;
        by caseid;

        if first.caseid then do;
            first_child_custody_type = custody_type;
            first_child_weekly_days = weekly_days_in_care;
        end;

        custody_variation_count = custody_variation_count
                                + (custody_type ne first_child_custody_type);
        day_variation_count = day_variation_count
            + (weekly_days_in_care ne first_child_weekly_days);
    end;

    has_mixed_custody = ifc(custody_variation_count > 0, 'Y', 'N');
    has_different_days_in_care = ifc(day_variation_count > 0, 'Y', 'N');

    do until (last.caseid);
        set child_custody;
        by caseid;

        custody_differs = (custody_type ne first_child_custody_type);
        days_in_care_differ = (weekly_days_in_care ne first_child_weekly_days);

        select;
            when (has_mixed_custody = 'N' and custody_type = 'full')
                ftc_custody_scenario = 1;
            when (has_mixed_custody = 'N' and custody_type = 'shared'
                and has_different_days_in_care = 'N')
                ftc_custody_scenario = 2;
            when (has_mixed_custody = 'N' and custody_type = 'shared'
                and has_different_days_in_care = 'Y')
                ftc_custody_scenario = 3;
            when (has_mixed_custody = 'Y')
                ftc_custody_scenario = 4;
            otherwise ftc_custody_scenario = .;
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

proc sort data=child_custody_scenario;
    by caseid has_mixed_custody custody_type descending age;
run;

*-----------------------------------------------------------------------------;
* Derive current and pre-AGA child FTC rates together.                        ;
*   - Index 1 uses current rates, index 2 pre-AGA rates.                      ;
*   - Scenarios 1 and 2: full weekly child rate.                              ;
*   - Scenario 3: daily rate times days in care.                              ;
*   - Scenario 4: shared children daily, full children weekly.                ;
*-----------------------------------------------------------------------------;

data child_ftc_rates (drop=i);
    set child_custody_scenario;
    by caseid has_mixed_custody custody_type descending age;

    array child_full_rates[2] child_ftc_full_rate child_ftc_full_rate_before_aga;
    array child_adjusted_rates[2] child_ftc_adjusted_rate child_ftc_adj_rate_before_aga;

    if first.caseid then do;
        child_ftc_full_rate = &ftc_first_child_rate.;
        child_ftc_full_rate_before_aga = &ftc_first_child_rate_before_aga.;
    end;
    else do;
        child_ftc_full_rate = &ftc_other_child_rate.;
        child_ftc_full_rate_before_aga = &ftc_other_child_rate_before_aga.;
    end;

    do i = 1 to 2;
        select (ftc_custody_scenario);
            when (1, 2) child_adjusted_rates[i] = child_full_rates[i];
            when (3)
                child_adjusted_rates[i] = (child_full_rates[i] / 7) *
                weekly_days_in_care;
            when (4) do;
                if custody_type = 'shared' then
                    child_adjusted_rates[i] = (child_full_rates[i] / 7) *
                        weekly_days_in_care;
                else if custody_type = 'full' then
                    child_adjusted_rates[i] = child_full_rates[i];
            end;
            otherwise;
        end;
    end;
run;

proc sql;
    create table household_ftc_totals as
        select caseid,
               ftc_custody_scenario,
               max(weekly_days_in_care) as weekly_days_in_care,
               sum(child_ftc_full_rate) as household_ftc_full_rate,
               sum(child_ftc_adjusted_rate) as household_ftc_adjusted_rate,
               sum(child_ftc_full_rate_before_aga) as household_ftc_full_before_aga,
               sum(child_ftc_adj_rate_before_aga) as household_ftc_adj_before_aga
            from child_ftc_rates
            group by caseid, ftc_custody_scenario
            order by caseid;
quit;

*-----------------------------------------------------------------------------;
* Derive weekly household FTC_ENTITLEMENT and FTC_ENTITLEMENT_BEFORE_AGA.     ;
*   - Scenario 1: full rate.                                                  ;
*   - Scenario 2: daily full rate times days in care.                         ;
*   - Scenarios 3 and 4: calculated rate.                                     ;
*   - Each rate is capped at its first-child weekly rate.                     ;
*-----------------------------------------------------------------------------;

data household_ftc_entitlement (keep=caseid ftc_entitlement ftc_entitlement_before_aga);
    set household_ftc_totals;

    array full_rates[2] household_ftc_full_rate household_ftc_full_before_aga;
    array adjusted_rates[2] household_ftc_adjusted_rate household_ftc_adj_before_aga;
    array entitlements[2] ftc_entitlement ftc_entitlement_before_aga;
    array entitlement_caps[2] _temporary_ (&ftc_first_child_rate.
        &ftc_first_child_rate_before_aga.);

    do i = 1 to 2;
        select (ftc_custody_scenario);
            when (1) entitlements[i] = full_rates[i];
            when (2) entitlements[i] = round((full_rates[i] / 7) * weekly_days_in_care,
                0.01);
            when (3, 4) entitlements[i] = round(adjusted_rates[i], 0.01);
            otherwise;
        end;

        if entitlements[i] > entitlement_caps[i] then
            entitlements[i] = entitlement_caps[i];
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
*   - CHILDREN_IN_TENANT_HOUSEHOLD: not in an additional household unit.      ;
*   - CHILDREN_IN_CARE: in care at least 3 days weekly.                       ;
*-----------------------------------------------------------------------------;

data children_in_care children_in_tenant_household;
    merge additional_occupant_units (in=in_additional) case_children;
    by caseid role_householdunit;

    if not in_additional then output children_in_tenant_household;

    *-------------------------------------------------------------------------;
    * Children in care.                                                       ;
    *-------------------------------------------------------------------------;

    if divide(totaldaysincare, outofweeks) ge 3
       and typeofpaymentortypeofchild eq '' then output children_in_care;
run;

%use_fmt(children_in_tenant_household, caseid, case_with_eligible_children);
%use_fmt(children_in_care, caseid, case_with_child_in_care);

*-----------------------------------------------------------------------------;
* Combine both cohorts and flag cases with children in care.                  ;
*-----------------------------------------------------------------------------;

data tenancy_and_waitlist_cases;
    length caseid $50;
    set tenancy_cases waitlist_cases;

    if put(caseid, $case_with_child_in_care.) = 'Y' then has_child_in_care = "Y";
    else has_child_in_care = "N";
run;

proc sort data=tenancy_and_waitlist_cases;
    by caseid;
run;

*-----------------------------------------------------------------------------;
* Add current and pre-AGA FTC rates to each case.                             ;
*-----------------------------------------------------------------------------;

data case_details;
    merge tenancy_and_waitlist_cases (in=in_case) household_ftc_entitlement;
    by caseid;

    if in_case;
run;

proc sort data=case_details nodupkey;
    by caseid;
run;

*-----------------------------------------------------------------------------;
* Flag partners within a household who are both signatories.                  ;
*   - Non-applicant participants with a partner SWN.                          ;
*   - PARTNER_IS_PRIMARY: rows whose partner is the primary SWN.              ;
*-----------------------------------------------------------------------------;

data partnered_participants;
    set assessed_participants (keep=caseid swn primary_swn partner_swn applicationrole
                                  role_householdunit service_code);
    where applicationrole not in ('MSDAPROLE1') and partner_swn not in (. 0);
run;

proc sort data=partnered_participants noduprecs;
    by caseid primary_swn applicationrole swn descending partner_swn;
run;

data partner_not_primary partner_is_primary;
    set partnered_participants;
    by caseid primary_swn applicationrole;

    if primary_swn = partner_swn then output partner_is_primary;
    else output partner_not_primary;
run;

%use_fmt(partner_is_primary(where=(applicationrole = 'MSDAPROLE5')), swn,
    signing_partner_swn);

data joint_signatories;
    set partner_not_primary;
    where put(partner_swn, signing_partner_swn.) = 'Y'
        and applicationrole = 'MSDAPROLE5';
run;

%use_fmt(joint_signatories, primary_swn, joint_signatory_primary_swn);

data partner_signature_flags;
    set partnered_participants;
    by caseid primary_swn;

    if put(primary_swn, joint_signatory_primary_swn.) = 'Y'
        then both_partners_signed = 'Y';
run;

*-----------------------------------------------------------------------------;
* Extract cohort SBEN benefit records in one pass.                            ;
*   - Service status 1, 3, 4 or 5.                                            ;
*   - Excludes services 040, 340, 044 and 344.                                ;
*   - NONSTANDARD_RATE_BENEFITS: status 3, or status 4 with reason 071.       ;
*   - NONSTANDARD_RATE_BENEFITS also needs non-standard amount NSRT above     ;
*     zero.                                                                   ;
*-----------------------------------------------------------------------------;

data swiftt_benefits (drop=is_nonstandard_rate
                      rename=(serv=service_code srvst=benefit_status_code
                              rsncd=benefit_reason_code srtet=payable_rate_code
                              nsrt=nonstandard_rate))
     nonstandard_rate_benefits (keep=swn is_nonstandard_rate nsrt serv srvst
                                rename=(serv=service_code srvst=benefit_status_code
                                        nsrt=nonstandard_rate));
    set swffull.sben (keep=swn srvst serv additional_service_data rsncd dist
                           aport qlfyind srtet msrte nsrt comdt repdate filedate
                           maints freq);
    where %extswf(&mart_extract_date.)
      and put(swn, assessed_swn.) = 'Y'
      and srvst in ('1' '3' '4' '5')
      and serv not in ('040' '340' '044' '344');
    length is_nonstandard_rate $1;

    output swiftt_benefits;

    if (srvst = '3' or (srvst = '4' and rsncd = '071')) and nsrt gt 0 then do;
        is_nonstandard_rate = 'Y';
        output nonstandard_rate_benefits;
    end;
run;

%use_fmt(nonstandard_rate_benefits, swn, nonstandard_rate_swn);

*-----------------------------------------------------------------------------;
* ACTIVE_BENEFITS: service status 3, 4 or 5 only.                             ;
*-----------------------------------------------------------------------------;

proc sort data=swiftt_benefits (where=(benefit_status_code in ('3' '4' '5')))
          out=active_benefits (drop=repdate filedate maints);
    by swn service_code;
run;

*-----------------------------------------------------------------------------;
* Extract CLINT client and INCM income records.                               ;
*   - Both limited to cohort SWNs.                                            ;
*   - CLINT is only merged with ACTIVE_BENEFITS, a cohort subset.             ;
*-----------------------------------------------------------------------------;

data client_details (keep=swn pnswn sex rename=(pnswn=partner_swn));
    set swffull.clint (where=(%extswf(&mart_extract_date.)
        and put(swn, assessed_swn.) = 'Y'));
run;

data swiftt_income_declarations;
    set swffull.incm;
    where %extswf(&mart_extract_date.) and put(swn, assessed_swn.) = 'Y';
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
*   - Named SLP_BENEFITS, distinct from exception dataset                     ;
*     SLP_EXCEPTION_CASES.                                                    ;
*-----------------------------------------------------------------------------;

data slp_benefits;
    set active_benefits;
    where service_code = '370' and additional_service_data =: 'PSMED';
run;

%use_fmt(slp_benefits, swn, slp_exemption_swn);

*-----------------------------------------------------------------------------;
* Child care and SLP exemptions from one INCM pass.                           ;
*   - Both need INCM filed and effective by period end.                       ;
*   - Child care: current at period end, child care costs.                    ;
*   - SLP: current at any time in the period, SLP client.                     ;
*-----------------------------------------------------------------------------;

data child_care_cost_income (keep=swn serv child_care_exemption
                             rename=(serv=service_code))
     active_slp_exemptions (keep=swn serv slp_exemption_text
                            rename=(serv=service_code));
    set swiftt_income_declarations;
    where datepart(filedate) le "&report_period_end."d
      and effdt le "&report_period_end."d;

    if (repdate = . or datepart(repdate) ge "&report_period_end."d)
       and child_care_costs > 0 then do;
        child_care_exemption = 'Child Exemptions';
        output child_care_cost_income;
    end;

    if (repdate = . or datepart(repdate) ge "&report_period_start."d)
       and put(swn, slp_exemption_swn.) eq 'Y' then do;
        slp_exemption_text = 'SLP Exemptions';
        output active_slp_exemptions;
    end;
run;

*-----------------------------------------------------------------------------;
* Child care exemptions kept only where the benefit is active.                ;
*-----------------------------------------------------------------------------;

proc sql;
    create table active_child_care_exemptions as
        select k.swn,
               k.child_care_exemption
            from child_care_cost_income as k
                 inner join active_benefits as a
                 on k.swn = a.swn and k.service_code = a.service_code;
quit;

*-----------------------------------------------------------------------------;
* Benefits subject to work obligations.                                       ;
*   - Excludes services 180, 181 and 839.                                     ;
*   - Status 3, or status 4 with reason 071.                                  ;
*   - Youth payments under 603 take their service data code.                  ;
*-----------------------------------------------------------------------------;

data benefits_with_obligations;
    set active_benefits;
    where service_code not in ('180' '181' '839')
      and (benefit_status_code = '3' or (benefit_status_code = '4'
      and benefit_reason_code = '071'));

    if service_code = '603' and additional_service_data in ('YP' 'YPP') then
        service_code = additional_service_data;
run;

proc sort data=benefits_with_obligations;
    by swn;
run;

%use_fmt(benefits_with_obligations, swn, obligation_benefit_swn);

*-----------------------------------------------------------------------------;
* Latest WAMI obligation record per client.                                   ;
*   - Keeps only the sort keys and sanction columns.                          ;
*   - LATEST_SANCTION is a view, so latest rows are not stored.               ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.wami (where=(%extswf(&mart_extract_date.)
          and put(swn, obligation_benefit_swn.) = 'Y'))
          out=sanction_history (keep=swn inpdt inptime sanctcd recompdt sanctdt sanctpct
                                sanctamt
                                rename=(inpdt=input_date inptime=input_time
                                        sanctcd=sanction_code
                                        recompdt=recompliance_date
                                        sanctdt=sanction_date
                                        sanctpct=sanction_percent
                                        sanctamt=sanction_amount));
    by swn inpdt inptime;
run;

data latest_sanction / view=latest_sanction;
    set sanction_history;
    by swn input_date input_time;

    if last.swn;
run;

*-----------------------------------------------------------------------------;
* Graduated sanctions for work test failure (WTF).                            ;
*   - Sanction applied, not yet recomplied by period end.                     ;
*   - Graduated percentage or rate reduction amount above zero.               ;
*-----------------------------------------------------------------------------;

data active_graduated_sanctions (keep=swn sanction_exception);
    merge benefits_with_obligations (in=in_sben) latest_sanction;
    by swn;

    if in_sben
       and sanction_code = 'WTF'
       and (recompliance_date gt "&report_period_end."d or recompliance_date eq .)
       and sanction_date gt .
       and (sanction_percent gt 0 or sanction_amount gt 0);

    sanction_exception = 'Sanctions';
run;

*-----------------------------------------------------------------------------;
* Active benefit SWNs for the warrant lookup.                                 ;
*   - Excludes service 839.                                                   ;
*-----------------------------------------------------------------------------;

%use_fmt(swiftt_benefits(where=(service_code ne '839')), swn, benefit_swn);

*-----------------------------------------------------------------------------;
* WASP warrant records current at 22:00 on the view date.                     ;
*   - WTA external system events for active benefit clients.                  ;
*-----------------------------------------------------------------------------;

data warrant_records;
    set waspfull.wasp;
    where filedate <= "&mart_extract_date.:22:00:00"dt
      and (repdate is null or repdate > "&mart_extract_date.:22:00:00"dt)
      and extsystem =: 'WTA'
      and put(clientswn, benefit_swn.) = 'Y';
run;

%use_fmt(warrant_records, oid, warrant_record_id);

data warrant_statuses;
    set waspfull.waspstatus;
    where filedate <= "&mart_extract_date.:22:00:00"dt
      and (repdate is null or repdate > "&mart_extract_date.:22:00:00"dt)
      and datepart(statusdatetime) le "&mart_extract_date."d
      and put(wasp_oid, $warrant_record_id.) = 'Y';
run;

*-----------------------------------------------------------------------------;
* Attach warrant details to each status record, sorted.                       ;
*-----------------------------------------------------------------------------;

proc sql;
    create table warrant_status_details as
        select s.*,
               w.extsystem,
               w.externaleventdatetime,
               w.externallocation,
               w.clientswn
            from warrant_statuses as s
                 inner join warrant_records as w
                 on s.wasp_oid = w.oid
            order by w.clientswn, s.wasp_oid, s.statusdatetime;
quit;

*-----------------------------------------------------------------------------;
* One row per warrant with its first status date.                             ;
*   - Each row carries the warrant latest status.                             ;
*-----------------------------------------------------------------------------;

data latest_warrant_status;
    set warrant_status_details;
    by clientswn wasp_oid statusdatetime;
    retain first_status_date .;
    format first_status_date date9.;

    if first.wasp_oid then first_status_date = datepart(statusdatetime);

    if last.wasp_oid then output;
run;

proc sort data=latest_warrant_status;
    by clientswn first_status_date;
run;

*-----------------------------------------------------------------------------;
* Current unresolved warrant to arrest, latest per client.                    ;
*-----------------------------------------------------------------------------;

data active_warrants (keep=swn warrant_exception);
    set latest_warrant_status;
    where status not in ('CLEARED' 'WRONGMATCH' 'NOMATCH');
    by clientswn first_status_date;
    rename clientswn = swn;

    if last.clientswn;

    warrant_exception = 'Warrant to Arrest';
run;

proc sort data=assessed_participants;
    by swn;
run;

*-----------------------------------------------------------------------------;
* MACRO ADD_CASE_TO_EXCEPTIONS                                                ;
*   - Adds CASEID to one exception dataset.                                   ;
*   - EXCEPTION_DATA: exception dataset, deduplicated by SWN in place.        ;
*   - RESULT_DATA: one row per SWN and CASEID, sorted.                        ;
*   - Rows without a matching case keep a blank CASEID.                       ;
*-----------------------------------------------------------------------------;

%macro add_case_to_exceptions(exception_data, result_data);
    proc sort data=&exception_data. nodupkey;
        by swn;
    run;

    proc sql;
        create table &result_data. as
            select distinct e.*,
                            p.caseid
                from &exception_data. as e
                     left join assessed_participants as p
                     on e.swn = p.swn
                order by e.swn, p.caseid;
    quit;
%mend add_case_to_exceptions;

%add_case_to_exceptions(active_child_care_exemptions, child_care_exception_cases);
%add_case_to_exceptions(active_slp_exemptions, slp_exception_cases);
%add_case_to_exceptions(active_warrants, warrant_exception_cases);
%add_case_to_exceptions(active_graduated_sanctions, sanction_exception_cases);

*-----------------------------------------------------------------------------;
* Combine all exception types per client and case.                            ;
*   - Merged by SWN and CASEID, so repeats pair correctly.                    ;
*-----------------------------------------------------------------------------;

data possible_exceptions;
    merge child_care_exception_cases slp_exception_cases warrant_exception_cases
        sanction_exception_cases;
    by swn caseid;
run;

proc sort data=possible_exceptions out=possible_exceptions_by_case;
    by caseid swn;
run;

data case_exception_types (keep=caseid exception_type);
    set possible_exceptions_by_case;
    by caseid;
    length exception_type $200;
    retain exception_type;

    if first.caseid then exception_type = "";

    exception_type = catx(',', exception_type, child_care_exemption, slp_exemption_text,
                          warrant_exception, sanction_exception);

    if last.caseid then output;
run;

************************************************************************************;
**** SECTION 4(B): INCOME ASSESSMENT FOR POSSIBLE EXCEPTIONS                    ****;
**** - Defines DERIVE_WEEKLY_INCOME weekly income macro, also used later        ****;
**** - Totals weekly income per client and benefit                              ****;
**** - Compares income with date-keyed entitlement thresholds                   ****;
**** - Under threshold: full benefit rate applies                               ****;
**** - Over threshold: case is listed as an exception                           ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Attach client details to active benefits.                                   ;
*-----------------------------------------------------------------------------;

proc sort data=client_details nodupkey;
    by swn;
run;

data active_benefits_with_client;
    merge active_benefits (in=in_sben) client_details;
    by swn;

    if in_sben;
run;

*-----------------------------------------------------------------------------;
* Income sources shared by every DERIVE_WEEKLY_INCOME call.                   ;
*   - Built once here, reused by the Section 5 call.                          ;
*   - CURRENT_INCOME_DECLARATIONS: current INCM, excluding services 040, 340, ;
*     044, 344.                                                               ;
*   - SWIFTT_INCOME_ITEMS: INCMS records at the view date, by INCNO.          ;
*-----------------------------------------------------------------------------;

proc sort data=swiftt_income_declarations (where=(serv not in ('040' '340' '044' '344')
          and incst in ('1')))
          out=current_income_declarations;
    by swn serv effdt filedate;
run;

proc sort data=swffull.incms (where=(%extswf(&mart_extract_date.)))
          out=swiftt_income_items (drop=repdate filedate maints);
    by incno;
run;

*-----------------------------------------------------------------------------;
* MACRO DERIVE_WEEKLY_INCOME                                                  ;
*   - Derives weekly income per benefit from INCM and INCMS.                  ;
*   - BENEFIT_DATA: benefits sorted by SWN and SERVICE_CODE (required).       ;
*   - OUTPUT_SUFFIX: output dataset is INCOME_ plus this (required).          ;
*   - INCOME_CODES: quoted income codes to include (required).                ;
*   - Needs CURRENT_INCOME_DECLARATIONS and SWIFTT_INCOME_ITEMS, built above. ;
*   - Uses latest income record dated before the view date.                   ;
*   - Output is in SWN and SERVICE_CODE order.                                ;
*-----------------------------------------------------------------------------;

%macro derive_weekly_income(benefit_data=, output_suffix=, income_codes=);
    data benefit_declarations (label='nz benefits - incm' drop=chswn);
        merge &benefit_data. (in=in_benefit rename=(service_code=serv))
              current_income_declarations (in=in_income
                        rename=(filedate=incm_filedate repdate=incm_repdate));
        by swn serv;

        if in_benefit and in_income;
    run;

    proc sort data=benefit_declarations;
        by incno;
    run;

    %*------------------------------------------------------------------------;
    %* Add pay cycle details from INCMS.                                      ;
    %*   - INCNO 0 means zero income was specified.                           ;
    %*   - DMAID-7569 CIF changes: populated FREQUENCY takes priority.        ;
    %*   - Then FREQUENCY and UNADJUSTED_AMOUNT replace FREQ and AMNT.        ;
    %*------------------------------------------------------------------------;

    data benefit_income_items (label='pay cycle 2 bfts - incm/incms'
                               rename=(serv=service_code
                                       effdt=effective_from_date
                                       incno=income_record_number
                                       incst=income_status_code
                                       inccd=income_code
                                       amnt=income_amount
                                       freq=income_frequency_code));
        merge benefit_declarations (in=in_income) swiftt_income_items;
        by incno;

        if in_income;

        income_as_at_date = "&report_period_end."d;

        if frequency not in ('0', '') then do;
            freq = frequency;
            amnt = unadjusted_amount;
        end;
    run;

    proc sort data=benefit_income_items;
        by swn service_code descending effective_from_date;
    run;

    %*------------------------------------------------------------------------;
    %* Keep the latest income dated before the view date.                     ;
    %*   - One effective date per client and benefit.                         ;
    %*   - Positive current amounts in requested income codes only.           ;
    %*   - Converts each amount to weekly using its INCOME_FREQUENCY_CODE     ;
    %*     code.                                                              ;
    %*   - Private super before 1 April 1992 counts at 50 percent.            ;
    %*------------------------------------------------------------------------;

    data income_&output_suffix. (drop=is_latest_declaration latest_declaration_found);
        retain latest_declaration_found is_latest_declaration 'n';
        set benefit_income_items;
        by swn service_code descending effective_from_date;

        if first.service_code then do;
            is_latest_declaration = 'n';
            latest_declaration_found = 'n';
        end;

        if first.effective_from_date and effective_from_date < "&mart_extract_date."d
            and latest_declaration_found = 'n' then do;
            is_latest_declaration = 'y';
            latest_declaration_found = 'y';
        end;

        if is_latest_declaration = 'y' and income_record_number > 0
           and income_amount > 0 and income_status_code = '1'
           and income_code in (&income_codes.) then do;
            if income_frequency_code = "9" then weekly_income = income_amount / 52;
            else if income_frequency_code = "8"
                then weekly_income = (income_amount * 2) / 52;
            else if income_frequency_code = "7"
                then weekly_income = (income_amount * 3) / 52;
            else if income_frequency_code = "6"
                then weekly_income = (income_amount * 4) / 52;
            else if income_frequency_code = "5"
                then weekly_income = (income_amount * 6) / 52;
            else if income_frequency_code = "4" then weekly_income = income_amount / 4;
            else if income_frequency_code = "3"
                then weekly_income = (income_amount * 12) / 52;
            else if income_frequency_code = "2" then weekly_income = income_amount / 2;
            else if income_frequency_code = "1" then weekly_income = income_amount;

            if income_code = '05' then do;
                income_amount = weekly_income * .5;
                weekly_income = income_amount;
            end;

            output;
        end;

        if last.effective_from_date then is_latest_declaration = 'n';
    run;
%mend derive_weekly_income;

*-----------------------------------------------------------------------------;
* Income codes for the exception assessment.                                  ;
*   - Req 19.08: excludes type 26, boarders and renters.                      ;
*   - Req 19.09: includes type 27, rental properties.                         ;
*-----------------------------------------------------------------------------;

%derive_weekly_income(benefit_data=active_benefits_with_client,
            output_suffix=exceptions,
            income_codes='01' '02' '03' '04' '05' '07' '08' '13' '14' '15'
                       '16' '18' '24' '25' '27');

*-----------------------------------------------------------------------------;
* Total weekly income per client and benefit.                                 ;
*   - Output stays in SWN order, so no sort is needed.                        ;
*-----------------------------------------------------------------------------;

data total_income_by_benefit (drop=weekly_income income_code income_amount);
    set income_exceptions;
    by swn service_code;
    retain total_weekly_income 0;

    if first.service_code then total_weekly_income = 0;

    total_weekly_income + weekly_income;

    if last.service_code then output;
run;

*-----------------------------------------------------------------------------;
* Entitlement thresholds for the view date (C1, standards §10.3).             ;
*   - From date-keyed formats THRSHLD_NOCOST and THRSHLD_COST.                ;
*   - Formats are built by hsg_initialise.sas.                                ;
*   - Looked up once and converted to numbers explicitly.                     ;
*   - Avoids implicit conversion NOTEs when comparing income.                 ;
*-----------------------------------------------------------------------------;

data _null_;
    view_dt = input("&mart_extract_date.", date9.);

    call symputx('income_limit_no_exemption',
                 input(put(view_dt, thrshld_nocost.), best32.), 'G');
    call symputx('income_limit_with_exemption',
                 input(put(view_dt, thrshld_cost.), best32.), 'G');
run;

%assert_numeric_parameters(income_limit_no_exemption income_limit_with_exemption);

%put NOTE: Exception threshold, no child/SLP exemption=&income_limit_no_exemption.;
%put NOTE: Exception threshold, child/SLP exemption=&income_limit_with_exemption.;

*-----------------------------------------------------------------------------;
* Compare income with the entitlement threshold.                              ;
*   - Under: full rate of benefit applies.                                    ;
*   - Over: client is an exception.                                           ;
*   - Higher threshold applies with a child or SLP exemption.                 ;
*   - No income record counts as under, by design.                            ;
*   - Left join keeps every exception row for every benefit.                  ;
*-----------------------------------------------------------------------------;

proc sql;
    create table exception_income_test as
        select e.*,
               i.total_weekly_income,
               case
                   when e.child_care_exemption = ' ' and e.slp_exemption_text = ' ' then
                       case when i.total_weekly_income le &income_limit_no_exemption.
                            then 'under'
                            else 'over'
                       end
                   else
                       case when i.total_weekly_income le &income_limit_with_exemption.
                            then 'under'
                            else 'over'
                       end
               end as income_limit_result length=5
            from possible_exceptions as e
                 left join total_income_by_benefit as i
                 on e.swn = i.swn
            order by e.caseid;
quit;

%use_fmt(exception_income_test(where=(income_limit_result = "under")), swn,
    under_limit_swn);

*-----------------------------------------------------------------------------;
* Cases over the threshold, with their exception types.                       ;
*-----------------------------------------------------------------------------;

data cases_over_income_limit (keep=caseid exception_type);
    merge exception_income_test (in=in_entitlement) case_exception_types;
    by caseid;

    if in_entitlement and income_limit_result = "over" then output;
run;

************************************************************************************;
**** SECTION 4(C): FULL BENEFIT RATE FOR UNDER-ENTITLEMENT CLIENTS              ****;
**** - Looks up full weekly rate for each benefit                               ****;
**** - Halves rate for married couples who both sign                            ****;
**** - Builds FULL_RATE_CLIENT_SWN lookup format of full-rate clients           ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Full weekly rate and sign flag for under-entitlement clients.               ;
*   - Rate from LATEST_BENEFIT_RATES by benefit rate code.                    ;
*   - BOTH_PARTNERS_SIGNED from PARTNER_SIGNATURE_FLAGS by SWN and            ;
*     SERVICE_CODE.                                                           ;
*-----------------------------------------------------------------------------;

proc sql;
    create table full_benefit_rates as
        select s.swn,
               s.service_code,
               r.benefit_rate_code,
               r.weekly_rate,
               f.both_partners_signed
            from active_benefits as s
                 left join latest_benefit_rates as r
                 on s.payable_rate_code = r.benefit_rate_code
                 left join partner_signature_flags as f
                 on s.swn = f.swn and s.service_code = f.service_code
            where put(s.swn, under_limit_swn.) = 'Y';
quit;

*-----------------------------------------------------------------------------;
* Married and half-married rate code formats.                                 ;
*-----------------------------------------------------------------------------;

%use_fmt(latest_benefit_rates(where=(upcase(rate_description) contains 'MARRIED')),
         benefit_rate_code, married_rate_code);

%use_fmt(latest_benefit_rates(where=(upcase(rate_description) contains 'HALF MARRIED'
                                or upcase(rate_description) contains 'HALF-MARRIED')),
         benefit_rate_code, half_married_rate_code);

*-----------------------------------------------------------------------------;
* Halve the rate for married couples who both sign.                           ;
*   - Half-married rate codes are not halved.                                 ;
*-----------------------------------------------------------------------------;

data payable_benefit_rates;
    set full_benefit_rates;

    if both_partners_signed = 'Y'
       and put(benefit_rate_code, married_rate_code.) = 'Y'
       and put(benefit_rate_code, half_married_rate_code.) ne 'Y'
       then weekly_rate = weekly_rate / 2;
run;

%use_fmt(payable_benefit_rates, swn, full_rate_client_swn);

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
*   - READ_ORDER keeps the original record sequence for tie-breaks.           ;
*   - Also feeds the 5(E) CCS exclusions.                                     ;
*-----------------------------------------------------------------------------;

data ccs_records (rename=(swn2=second_swn srvst=benefit_status_code
                          effdt=effective_from_date));
    set swffull.ccs (keep=swn swn2 incmamt2 incmamt3 income srvst maints
                          filedate repdate effdt statsind);
    where (put(swn, assessed_swn.) = 'Y' or put(swn2, assessed_swn.) = 'Y')
      and srvst in ('3' '4' '5')
      and statsind in ('C')
      and (%extswf(&mart_extract_date.)
      or "&report_period_start."d le datepart(repdate));

    if put(swn, assessed_swn.) ne 'Y' then do;
        swap_swn = swn;
        swn = swn2;
        swn2 = swap_swn;
    end;

    read_order + 1;
run;

*-----------------------------------------------------------------------------;
* CCS records current at the view date.                                       ;
*-----------------------------------------------------------------------------;

proc sort data=ccs_records (where=(%extswf(&mart_extract_date.)))
    out=current_ccs_records;
    by swn descending effective_from_date descending read_order;
run;

*-----------------------------------------------------------------------------;
* Latest CCS record per client, converted to weekly net pay.                  ;
*-----------------------------------------------------------------------------;

data latest_ccs_income;
    set current_ccs_records;
    by swn descending effective_from_date descending read_order;

    if first.swn;

    ccs_gross_income = sum(incmamt2, incmamt3, income);
    ccs_net_income = net_weekly_pay(ccs_gross_income);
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

%use_fmt(active_benefits, swn, active_benefit_swn);

*-----------------------------------------------------------------------------;
* SRTE records for cohort clients, excluding listed services.                 ;
*   - BENEFIT_PAYMENT_RATES: active benefits, not deleted or inactive, by     ;
*     period end.                                                             ;
*   - BENEFIT_RATE_CHANGES: effective and entered since period start, for     ;
*     5(E).                                                                   ;
*-----------------------------------------------------------------------------;

data benefit_payment_rates (drop=repdate filedate maints
                            rename=(serv=service_code srvst=benefit_status_code
                                    rsncd=benefit_reason_code
                                    effdt=effective_from_date
                                    inpdt=input_date inptime=input_time
                                    chgtp=rate_change_type_code))
     benefit_rate_changes (keep=effdt inpdt rsncd serv srvst swn inptime);
    set swffull.srte (where=(%extswf(&mart_extract_date.)
                             and put(swn, assessed_swn.) = 'Y'
                             and serv not in ('030' '330' '050' '350' '600' '601'
                                              '610' '115' '125' '040' '340' '044'
                                              '344' '366' '666' '367' '667')
                             and ((maints not in ('D', 'I')
                                   and put(swn, active_benefit_swn.) = 'Y'
                                   and effdt <= "&report_period_end."d
                                   and inpdt <= "&report_period_end."d)
                                  or (effdt >= "&report_period_start."d
                                      and inpdt >= "&report_period_start."d))));

    if maints not in ('D', 'I')
       and put(swn, active_benefit_swn.) = 'Y'
       and effdt <= "&report_period_end."d
       and inpdt <= "&report_period_end."d then output benefit_payment_rates;

    if effdt >= "&report_period_start."d and inpdt >= "&report_period_start."d then
        output benefit_rate_changes;
run;

proc sort data=benefit_payment_rates;
    by swn service_code effective_from_date input_date input_time descending
        benefit_status_code;
run;

*-----------------------------------------------------------------------------;
* Latest current SRTE record per benefit.                                     ;
*   - SWIFTT_FTC_PAID: total of supplement code 064 amounts.                  ;
*   - Code 064 amounts are zeroed before summing SUPPLEMENTS_PAID.            ;
*   - BENEFIT_NET_PAID: net amount paid.                                      ;
*-----------------------------------------------------------------------------;

data benefit_payments (drop=i);
    merge active_benefits (in=in_sben) benefit_payment_rates (in=in_srte);
    by swn service_code;
    array supplement_codes{9} svcd1-svcd9;
    array supplement_amounts{9} svamt1-svamt9;

    if in_sben and in_srte;

    if last.service_code and benefit_status_code in ('3' '4' '5') then do;
        swiftt_ftc_paid = 0;

        do i = 1 to 9;
            if supplement_codes{i} = '064' then do;
                swiftt_ftc_paid + supplement_amounts{i};
                supplement_amounts{i} = 0;
            end;
        end;

        supplements_paid = sum(of svamt1-svamt9);
        benefit_net_paid = pnett;
        output;
    end;
run;

*-----------------------------------------------------------------------------;
* Full rate replaces net paid for under-entitlement clients.                  ;
*-----------------------------------------------------------------------------;

data assessed_benefit_payments (keep=swn benefit_net_paid swiftt_ftc_paid service_code
    benefit_status_code);
    merge benefit_payments (in=in_paid) payable_benefit_rates;
    by swn service_code;

    if in_paid;

    if put(swn, full_rate_client_swn.) = "Y" then benefit_net_paid = weekly_rate;
run;

*-----------------------------------------------------------------------------;
* Net paid and FTC paid per client.                                           ;
*   - NWAY output is already in SWN order.                                    ;
*-----------------------------------------------------------------------------;

proc summary data=assessed_benefit_payments nway missing;
    class swn;
    var benefit_net_paid swiftt_ftc_paid;
    output out=benefit_totals sum=;
run;

************************************************************************************;
**** SECTION 5(C): SWN BASED REPORTED INCOME                                    ****;
**** - Derives weekly benefit income with DERIVE_WEEKLY_INCOME                  ****;
**** - Converts gross income to net by benefit type                             ****;
**** - Sums net income by income type per client                                ****;
**** - Adds 62 percent of TENTI board and rent (Req 19.04)                      ****;
**** - Adds non-accommodation payments in full (Req 19.09)                      ****;
************************************************************************************;

%derive_weekly_income(benefit_data=active_benefits,
            output_suffix=benefit,
            income_codes='01' '02' '03' '04' '05' '07' '08' '12' '13' '14'
                       '15' '16' '18' '24' '25' '27');

*-----------------------------------------------------------------------------;
* Convert weekly income to net.                                               ;
*   - Cash assets (code 12): weekly income is the asset amount.               ;
*   - Service 839: taxed with NET_WEEKLY_PAY.                                 ;
*   - Other benefits: secondary tax rate, except 180 and 181.                 ;
*   - Assets and untaxed income keep the gross amount.                        ;
*   - Input is already in SWN and SERVICE_CODE order.                         ;
*-----------------------------------------------------------------------------;

data taxed_income_items (drop=income_tax_rate);
    set income_benefit (keep=swn aport weekly_income income_code dist service_code
                             additional_service_data payable_rate_code qlfyind
                             income_amount);
    length income_tax_rate 8;

    if income_code = '12' then weekly_income = income_amount;

    income_tax_rate = &secondary_tax_rate.;

    if service_code in ('839') and income_code ne '12' then
        net_weekly_income = net_weekly_pay(weekly_income);
    else if service_code not in ('180' '181' ' ') and weekly_income ne .
        and income_code ne '12' then
        net_weekly_income = weekly_income * (1 - income_tax_rate);
    else net_weekly_income = weekly_income;
run;

*-----------------------------------------------------------------------------;
* Net weekly income per client by income type.                                ;
*   - Single pass over TAXED_INCOME_ITEMS.                                    ;
*   - HAS_COUNTED_INCOME: codes 01-02, 05, 07-08, 13-16, 18, 24-25, 27.       ;
*   - ERN: 01-02, 14-15, 25. INT 03, DIV 04.                                  ;
*   - SUP 05, OTH 07, ACC 08, ASSET 12, OPE 13.                               ;
*   - RENPOR 27, CSREG 16, CSPRIV 18, CSPART 24.                              ;
*   - SWIFTT_INCOME_BY_TYPE: clients with any counted income code.            ;
*   - INT, DIV and ASSET datasets feed Section 9.                             ;
*   - Totals stay missing when every amount is missing.                       ;
*-----------------------------------------------------------------------------;

data swiftt_income_by_type (keep=swn swiftt_earnings swiftt_superannuation
                    swiftt_other_income swiftt_acc swiftt_overseas_pension
                    swiftt_child_support_regular swiftt_child_support_private
                    swiftt_child_support_partner swiftt_rental_income
                    swiftt_income_without_rental swiftt_income_with_rental)
     swiftt_interest_totals (keep=swn swiftt_interest)
     swiftt_dividend_totals (keep=swn swiftt_dividends)
     swiftt_asset_totals (keep=swn swiftt_cash_assets);
    length swiftt_earnings swiftt_interest swiftt_dividends swiftt_superannuation
           swiftt_other_income swiftt_acc swiftt_cash_assets swiftt_overseas_pension
           swiftt_child_support_regular swiftt_child_support_private
           swiftt_child_support_partner swiftt_rental_income 8;

    has_counted_income = 0;
    has_interest = 0;
    has_dividends = 0;
    has_cash_assets = 0;

    do until (last.swn);
        set taxed_income_items (keep=swn income_code net_weekly_income);
        by swn;

        if income_code in ('01' '02' '05' '07' '08' '13' '14' '15' '16' '18' '24'
                     '25' '27') then has_counted_income = 1;

        if income_code in ('01' '02' '14' '15' '25') then
            swiftt_earnings = sum(swiftt_earnings, net_weekly_income);

        select (income_code);
            when ('03') do;
                has_interest = 1;
                swiftt_interest = sum(swiftt_interest, net_weekly_income);
            end;
            when ('04') do;
                has_dividends = 1;
                swiftt_dividends = sum(swiftt_dividends, net_weekly_income);
            end;
            when ('05') swiftt_superannuation = sum(swiftt_superannuation,
                net_weekly_income);
            when ('07') swiftt_other_income = sum(swiftt_other_income,
                net_weekly_income);
            when ('08') swiftt_acc = sum(swiftt_acc, net_weekly_income);
            when ('12') do;
                has_cash_assets = 1;
                swiftt_cash_assets = sum(swiftt_cash_assets, net_weekly_income);
            end;
            when ('13') swiftt_overseas_pension = sum(swiftt_overseas_pension,
                net_weekly_income);
            when ('16') swiftt_child_support_regular = sum(swiftt_child_support_regular,
                net_weekly_income);
            when ('18') swiftt_child_support_private = sum(swiftt_child_support_private,
                net_weekly_income);
            when ('24') swiftt_child_support_partner = sum(swiftt_child_support_partner,
                net_weekly_income);
            when ('27') swiftt_rental_income = sum(swiftt_rental_income,
                net_weekly_income);
            otherwise;
        end;
    end;

    if has_interest then output swiftt_interest_totals;
    if has_dividends then output swiftt_dividend_totals;
    if has_cash_assets then output swiftt_asset_totals;

    if has_counted_income then do;
        *---------------------------------------------------------------------;
        * Non-standard rate clients: other income set to zero.                ;
        * SWIFTT_INCOME_WITHOUT_RENTAL excludes rental properties.            ;
        * SWIFTT_INCOME_WITH_RENTAL adds rental properties, type 27 (Req      ;
        * 19.09).                                                             ;
        *---------------------------------------------------------------------;

        if put(swn, nonstandard_rate_swn.) = 'Y' then swiftt_other_income = 0;

        swiftt_income_without_rental = sum(swiftt_earnings, swiftt_superannuation,
                              swiftt_other_income, swiftt_acc, swiftt_overseas_pension,
                              swiftt_child_support_regular,
                              swiftt_child_support_private,
                              swiftt_child_support_partner);

        swiftt_income_with_rental = sum(swiftt_income_without_rental,
            swiftt_rental_income);

        output swiftt_income_by_type;
    end;
run;

*-----------------------------------------------------------------------------;
* Board and rent payments from the TENTI screen (Req 19.04).                  ;
*   - Types B (board) and R (rent) for cohort clients.                        ;
*   - Sorted for LATEST_TENTI_BOARD_RENT, also used in Section 10.            ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.tenant_cost_history
              (where=(%extswfnm(&mart_extract_date.)
                      and put(client_swn, assessed_swn.) = 'Y'
                      and type in ('B' 'R')))
          out=tenti_board_rent_history (drop=frequency proportion_of_home repdate);
    by client_swn firstname tenant_id changed_date;
run;

*-----------------------------------------------------------------------------;
* Last cost record per client.                                                ;
*   - LAST.CLIENT_SWN means only one tenant row is kept.                      ;
*   - Known issue, awaiting a business decision. Leave as is.                 ;
*-----------------------------------------------------------------------------;

data latest_tenti_board_rent;
    set tenti_board_rent_history;
    by client_swn firstname tenant_id changed_date;

    if last.client_swn and last.firstname and last.changed_date then output;
run;

*-----------------------------------------------------------------------------;
* Total board and rent per client.                                            ;
*   - SWIFTT_BOARD_RENT_62_PERCENT: 62 percent of the total counts as income. ;
*-----------------------------------------------------------------------------;

data tenti_board_rent_totals (keep=client_swn swiftt_board_rent
                     swiftt_board_rent_62_percent
                     rename=(client_swn=swn));
    set latest_tenti_board_rent;
    by client_swn;
    retain swiftt_board_rent 0 swiftt_board_rent_62_percent;

    if first.client_swn then swiftt_board_rent = 0;

    swiftt_board_rent + amount;

    if last.client_swn then do;
        swiftt_board_rent_62_percent = swiftt_board_rent * 0.62;
        output;
    end;
run;

*-----------------------------------------------------------------------------;
* Non-accommodation payments, counted in full (Req 19.09).                    ;
*   - NON_ACCOMMODATION_PAYMENTS is also used in Section 10.                  ;
*   - Total is 0 when every amount is missing.                                ;
*-----------------------------------------------------------------------------;

data non_accommodation_payments;
    set swffull.na_payments;
    where %extswf(&mart_extract_date.) and put(client_swn, assessed_swn.) = 'Y';
run;

proc sql;
    create table nap_totals as
        select client_swn as swn,
               coalesce(sum(amount), 0) as nap_income
            from non_accommodation_payments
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
        (where=(%extsals(&mart_extract_date.)
                and stpc_type = 'A'
                and ignore_programme_yn = 'N'
                and put(swn, assessed_swn.) = 'Y'
                and datepart(end_dt) >= "&mart_extract_date."d)
         keep=filedate repdate prsn_swn appl_seq start_date end_date vos_status
              stpc_type prog_id intt_moe_id tertiary_ynu student_id
              ignore_programme_yn efts withdrawal_dt seq
         rename=(prsn_swn=swn start_date=start_dt end_date=end_dt seq=stpc_seq));
    format sa_study_start sa_study_end date9.;

    sa_study_start = datepart(start_dt);
    sa_study_end = datepart(end_dt);
    provider = put(intt_moe_id, $l_pname.);
run;

%use_fmt(sals_study_period_components, swn, current_student_swn, zeroobs=create);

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
        (where=(%extsals(&mart_extract_date.)
                and put(swn, current_student_swn.) = "Y"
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

data sals_current_applications;
    merge sals_applications (in=in_appl) sals_study_period_components (in=in_stpc);
    by swn appl_seq;

    if in_appl and in_stpc;
run;

%use_fmt(sals_current_applications, swn, sals_current_applicant_swn, zeroobs=create);

*-----------------------------------------------------------------------------;
* Personal income declared to SALS (income provider 1).                       ;
*   - Employment income only, other income can include FTC.                   ;
*-----------------------------------------------------------------------------;

data sals_income (keep=filedate repdate change_date swn income_provider income_1
                       income_2 income_start_date income_end_date employment_income);
    set salsfull.incomes
        (where=(put(swn, assessed_swn.) = "Y" and income_provider = "1")
         keep=filedate repdate prsn_swn income_provider income_1 income_2
              start_date end_date
         rename=(prsn_swn=swn start_date=income_start_datetime
         end_date=income_end_datetime));
    format income_start_date income_end_date change_date date9.;
    label employment_income = 'SALS Employment Income (Gross)';

    income_start_date = datepart(income_start_datetime);
    income_end_date = datepart(income_end_datetime);
    employment_income = income_1;
    change_date = datepart(filedate);
run;

proc sort data=sals_income;
    by swn change_date filedate income_start_date;
run;

*-----------------------------------------------------------------------------;
* Latest income per change date.                                              ;
*   - Excludes future declared incomes.                                       ;
*-----------------------------------------------------------------------------;

data sals_latest_income;
    set sals_income;
    where income_start_date <= "&mart_extract_date."d;
    by swn change_date filedate income_start_date;
    drop filedate repdate;

    if last.change_date;
run;

*-----------------------------------------------------------------------------;
* Flag each change in employment income per client.                           ;
*   - SALS_INCOME_CHANGES: every row, used in Section 10.                     ;
*   - SALS_INCOME_CHANGED_IN_PERIOD: changes since period start, for 5(E).    ;
*-----------------------------------------------------------------------------;

data sals_income_changes sals_income_changed_in_period;
    set sals_latest_income;
    by swn;
    retain previous_income;

    if first.swn then do;
        income_changed = "Y";
        previous_income = employment_income;
    end;

    if not first.swn then do;
        if previous_income = employment_income then income_changed = "N";
        else do;
            income_changed = "Y";
            previous_income = employment_income;
        end;
    end;

    output sals_income_changes;

    if income_changed = "Y" and change_date >= "&report_period_start."d then
        output sals_income_changed_in_period;
run;

*-----------------------------------------------------------------------------;
* Current personal income as weekly net pay.                                  ;
*   - Latest record per client, still current at view date.                   ;
*-----------------------------------------------------------------------------;

data sals_current_income;
    set sals_latest_income;
    by swn;
    attrib sals_personal_income length=8
           label='SALS: Personal Income Amount (Net)';

    if last.swn and income_end_date >= "&mart_extract_date."d;

    sals_personal_income = net_weekly_pay(employment_income);
run;

*-----------------------------------------------------------------------------;
* Student Allowance assessment periods for cohort clients.                    ;
*-----------------------------------------------------------------------------;

data sals_assessment_periods (keep=swn appl_seq assessment_date assessment_datetime
                                   assessment_period_start_date
                                   assessment_period_end_date status quote_gross_rate
                                   quote_net_rate);
    set salsfull.assessment_periods
        (where=(%extsals(&mart_extract_date.) and put(swn, assessed_swn.) = "Y")
         keep=filedate repdate assm_appl_prsn_swn assm_appl_seq
              assm_assessment_date status quote_gross_rate quote_net_rate
              start_date end_date
         rename=(assm_appl_prsn_swn=swn assm_appl_seq=appl_seq
                 assm_assessment_date=assessment_datetime
                 start_date=assessment_start_datetime
                 end_date=assessment_end_datetime));
    format assessment_period_start_date assessment_period_end_date assessment_date
        date9.;

    assessment_period_start_date = datepart(assessment_start_datetime);

    if assessment_end_datetime ne .
        then assessment_period_end_date = datepart(assessment_end_datetime);

    assessment_date = datepart(assessment_datetime);
run;

proc sort data=sals_assessment_periods;
    by swn appl_seq assessment_date assessment_datetime;
run;

*-----------------------------------------------------------------------------;
* Current approved assessments, in one pass.                                  ;
*   - Last assessment per application and assessment date.                    ;
*   - Current at its assessment date, no future assessments.                  ;
*   - Status A: Approved. Status R: Partially Approved.                       ;
*-----------------------------------------------------------------------------;

data sals_approved_assessments;
    set sals_assessment_periods;
    by swn appl_seq assessment_date assessment_datetime;

    if last.assessment_date
       and assessment_period_end_date >= assessment_date
       and not (assessment_period_start_date > assessment_date)
       and status in ("A" "R");
run;

proc sort data=sals_approved_assessments;
    by swn assessment_date assessment_period_start_date;
run;

%let allowance_rate_column = quote_net_rate;

%put NOTE: &=allowance_rate_column;

*-----------------------------------------------------------------------------;
* Allowance start and rate change events (N3, v4/v5 review).                  ;
*   - CHANGE_DATE is set when an allowance starts or changes.                 ;
*   - A gap over 28 days counts as a new start.                               ;
*   - SALS_LATEST_ASSESSMENT: last assessment per SWN, for 5(E).              ;
*   - Last assessment may have no change date.                                ;
*   - Earlier changes would then be lost to AGA history.                      ;
*   - STUDENT_ALLOWANCE_CHANGES keeps every change, for Section 10(B).        ;
*   - This protects AGA acceptance criterion AC3.                             ;
*-----------------------------------------------------------------------------;

data sals_latest_assessment
     student_allowance_changes (keep=swn change_date);
    set sals_approved_assessments;
    by swn assessment_date assessment_period_start_date;
    retain previous_end_date previous_rate change_date;
    format change_date previous_end_date date9.;

    if first.swn then do;
        change_date = assessment_date;
        previous_end_date = assessment_period_end_date;
        previous_rate = &allowance_rate_column.;
    end;
    else if previous_end_date < assessment_date - 28 then do;
        change_date = assessment_date;
        previous_end_date = assessment_period_end_date;
        previous_rate = &allowance_rate_column.;
    end;
    else if previous_rate ^= &allowance_rate_column. then do;
        change_date = assessment_date;
        previous_end_date = assessment_period_end_date;
        previous_rate = &allowance_rate_column.;
    end;
    else do;
        change_date = .;
        previous_end_date = assessment_period_end_date;
        previous_rate = &allowance_rate_column.;
    end;

    if not missing(change_date) then output student_allowance_changes;

    if last.swn then output sals_latest_assessment;
run;

*-----------------------------------------------------------------------------;
* Current allowances, flagged unstable if changed this period.                ;
*   - CHANGED_STUDENT_ALLOWANCES: allowances that changed this period.        ;
*-----------------------------------------------------------------------------;

data current_student_allowances changed_student_allowances;
    set sals_latest_assessment;
    length allowance_is_stable $1;

    if assessment_period_end_date >= "&mart_extract_date."d;

    allowance_is_stable = ifc(change_date <= "&report_period_start."d, 'Y', 'N');

    output current_student_allowances;

    if allowance_is_stable = "N" then output changed_student_allowances;
run;

*-----------------------------------------------------------------------------;
* SALS income and allowance per case participant.                             ;
*   - Both set to zero without a current application.                         ;
*-----------------------------------------------------------------------------;

data sals_income_and_allowance;
    merge assessed_participants (in=in_target keep=swn applicationrole)
          sals_current_income (keep=swn sals_personal_income)
          current_student_allowances (keep=swn &allowance_rate_column.);
    by swn;
    attrib has_current_sals_application length=$1
           label='SALS: Current Allowance Application';
    attrib sals_student_allowance length=8
           label='SALS: Student Allowance Net Amount';

    if in_target;

    has_current_sals_application = ifc(put(swn, sals_current_applicant_swn.) = 'Y', 'Y',
        'N');
    sals_student_allowance = &allowance_rate_column.;

    if has_current_sals_application ne 'Y' then do;
        sals_personal_income = 0;
        sals_student_allowance = 0;
    end;
run;

************************************************************************************;
**** SECTION 5(E): SWN BASED EXCLUSIONS                                         ****;
**** - Unchanged: AGA decision D5 deferred                                      ****;
**** - AGA SRTE rows inside the window still exclude the case                   ****;
**** - Excludes CCS, SRTE or INCM changes this period                           ****;
**** - Excludes Residential Support Service (supp 830) clients                  ****;
**** - Excludes SALS income or allowance changes this period                    ****;
**** - Builds EXCLUDED_SWN and CASE_EXCLUDED_BY_PERSON formats                  ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* CCS changes this period, from the 5(A) CCS extract.                         ;
*   - Effective since period start, or replaced since period start.           ;
*-----------------------------------------------------------------------------;

data ccs_changes (keep=swn second_swn benefit_status_code maints filedate repdate
    effective_from_date statsind swap_swn);
    set ccs_records;
    where (%extswf(&mart_extract_date.)
       and effective_from_date ge "&report_period_start."d)
       or "&report_period_start."d le datepart(repdate);
run;

*-----------------------------------------------------------------------------;
* INCM changes effective since period start.                                  ;
*   - WORK SWIFTT_INCOME_DECLARATIONS already holds view-date cohort records. ;
*-----------------------------------------------------------------------------;

data income_declaration_changes;
    set swiftt_income_declarations (where=(serv not in ('040' '340' '044' '344')
                     and incst in ('1')
                     and effdt ge "&report_period_start."d));
run;

*-----------------------------------------------------------------------------;
* Residential Support Service (supplement 830) clients.                       ;
*   - Current, suspended or expired.                                          ;
*-----------------------------------------------------------------------------;

proc sort data=swffull.ssup (where=(%extswf(&mart_extract_date.)
                                    and put(swn, assessed_swn.) = 'Y'
                                    and srvst in ('3' '4' '5')
                                    and supp = "830"))
          out=residential_support_supplements (drop=repdate filedate maints
                                              rename=(serv=service_code));
    by swn serv;
run;

data residential_support_clients;
    merge active_benefits (in=in_sben) residential_support_supplements (in=in_ssup);
    by swn service_code;

    if in_sben and in_ssup;
run;

*-----------------------------------------------------------------------------;
* All excluded SWNs and their cases.                                          ;
*   - BENEFIT_RATE_CHANGES comes from the 5(B) SRTE pass.                     ;
*   - SALS_INCOME_CHANGED_IN_PERIOD: SALS personal income changes.            ;
*   - CHANGED_STUDENT_ALLOWANCES: SALS Student Allowance changes.             ;
*-----------------------------------------------------------------------------;

data excluded_people;
    set ccs_changes (keep=swn)
        benefit_rate_changes (keep=swn)
        income_declaration_changes (keep=swn)
        residential_support_clients (keep=swn)
        sals_income_changed_in_period (keep=swn)
        changed_student_allowances (keep=swn);
run;

%use_fmt(excluded_people, swn, excluded_swn);
%use_fmt(assessed_participants(where=(put(swn, excluded_swn.) = "Y")),
         caseid, case_excluded_by_person);

************************************************************************************;
**** SECTION 5(F): CIRP CLIENTS                                                 ****;
**** - Selects current CIRP supplement 835 records for the cohort               ****;
**** - Pay reason codes 548 to 551 only                                         ****;
**** - Weekly rate WKLYRT is renamed to CIRP_WEEKLY_PAYMENT                     ****;
************************************************************************************;

data cirp_payments (rename=(wklyrt=cirp_weekly_payment
                            chgdt=cirp_change_date));
    set %extract_replica(swffull, ssup, &mart_extract_date.,
                         keep=filedate repdate maints swn srvst serv supp chgdt
                              wklyrt payrsncde,
                         where=%str(and srvst = "3"
                                    and put(swn, assessed_swn.) = 'Y'
                                    and (supp = "835"
                                         and payrsncde in ("548", "549", "550",
                                                           "551"))));
run;

proc sort data=cirp_payments;
    by swn;
run;

************************************************************************************;
**** SECTION 6(A): EXTRACT INCOME FROM CMS EVIDENCE DET TABLES                  ****;
**** - Reads five CMS evidence tables for cohort participants                   ****;
**** - CMS_name_EVIDENCE: active evidence, also used for AGA history            ****;
**** - Keeps the latest piece per succession, current at period end             ****;
**** - Asset, other income, wages: weekly totals per participant                ****;
**** - FTC and MFTC: latest piece per participant                               ****;
**** - CMS_name_CHANGES: participants whose income amount changed recently      ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* MACRO EXTRACT_CMS_EVIDENCE                                                  ;
*   - Loops over DET6, DET15, DET37, DET38 and DET39 tables.                  ;
*   - The name part is the short table name, for example CMS_ASSET.           ;
*   - CMS_name_EVIDENCE: evidence active at the view date.                    ;
*   - CMS_name_WEEKLY: weekly totals for D6, D15 and D37.                     ;
*   - CMS_name_LATEST: latest piece for D38 and D39.                          ;
*   - CMS_name_CHANGES: income amount changed since period start.             ;
*   - Each source table is read twice per run.                                ;
*   - No parameters. Replaces several WORK datasets per table.                ;
*-----------------------------------------------------------------------------;

%macro extract_cms_evidence;
    %local evidence_table1 evidence_table2 evidence_table3 evidence_table4
           evidence_table5 evidence_name1 evidence_name2 evidence_name3
           evidence_name4 evidence_name5
           amount_column1 amount_column2 amount_column3
           amount_column4 amount_column5 asset_value_column
           frequency_column1 frequency_column2 frequency_column3
           evidence_number evidence_table evidence_name amount_column frequency_column;

    %*------------------------------------------------------------------------;
    %* Source tables, short names, income and frequency columns.              ;
    %*   - D6 assets also sum ASSETSVALUE alongside weekly income.            ;
    %*   - Only D6, D15 and D37 have a frequency column.                      ;
    %*------------------------------------------------------------------------;

    %let evidence_table1 = DET6_P_ASSET_CMS;
    %let evidence_table2 = DET15_P_OTHER_INCOME_CMS;
    %let evidence_table3 = DET37_P_WAGES_AND_SALARY_CMS;
    %let evidence_table4 = DET38_P_FAM_TAX_CREDIT_CMS;
    %let evidence_table5 = DET39_P_MIN_FAMTAX_CREDIT_CMS;

    %let evidence_name1 = CMS_ASSET;
    %let evidence_name2 = CMS_OTHER_INCOME;
    %let evidence_name3 = CMS_WAGES_SALARY;
    %let evidence_name4 = CMS_FTC;
    %let evidence_name5 = CMS_MFTC;

    %let amount_column1 = weeklyincome;
    %let asset_value_column = assetsvalue;
    %let amount_column2 = otherincome;
    %let amount_column3 = wagesorsalary;
    %let amount_column4 = amountofftcreceived;
    %let amount_column5 = minimumftc;

    %let frequency_column1 = assetincomefrequency;
    %let frequency_column2 = otherincomefrequency;
    %let frequency_column3 = wagesorsalaryfrequency;

    %do evidence_number = 1 %to 5;
        %let evidence_table = &&evidence_table&evidence_number.;
        %let evidence_name = &&evidence_name&evidence_number.;
        %let amount_column = &&amount_column&evidence_number.;

        %put NOTE: [extract_cms_evidence] Executing &evidence_number.: &evidence_table. (&evidence_name.);

        %*--------------------------------------------------------------------;
        %* Latest active evidence income details for all participants.        ;
        %*   - First piece of evidence has a blank EFFECTIVEFROM date.        ;
        %*   - Its evidence start date is used instead.                       ;
        %*   - Source read 1 of 2.                                            ;
        %*--------------------------------------------------------------------;

        data &evidence_name._evidence;
            set ipvwaifa.&evidence_table.;
            where datepart(effective_datetime) <= "&mart_extract_date."d
              and datepart(expiry_datetime) >= "&mart_extract_date."d
              and upcase(statuscode) = "EDS1"
              and put(caseparticipantroleid, $assessed_participant_id.) = 'Y';

            if evidence_effectivefrom = . then
                evidence_effectivefrom = evidence_start_date;
        run;

        proc sort data=&evidence_name._evidence;
            by caseparticipantroleid successionid evidence_effectivefrom
               evidence_start_date;
        run;

        %*--------------------------------------------------------------------;
        %* Latest piece of evidence per succession.                           ;
        %*   - Excludes successions that ended before period end.             ;
        %*   - 08AUG2015 migration work-around (Craig Dixon).                 ;
        %*   - Output stays in participant order.                             ;
        %*--------------------------------------------------------------------;

        data &evidence_name._current (drop=evidenceid evidencetype evidence_start_date
                                  evidence_end_date evidenceactivationdate
                                  receiveddate statuscode participantid
                                  effective_datetime expiry_datetime
                                  audit_update_datetime audit_update_id
                                  audit_insert_datetime audit_insert_id);
            set &evidence_name._evidence;
            by caseparticipantroleid successionid evidence_effectivefrom
               evidence_start_date;

            if last.successionid
               and evidence_end_date >= "&report_period_end."d
               and evidence_effectivefrom > "08aug2015"d;
        run;

        %if &evidence_number. <= 3 %then %do;
            %let frequency_column = &&frequency_column&evidence_number.;

            %*----------------------------------------------------------------;
            %* D6, D15 and D37 can have several active pieces.                ;
            %*   - Each amount is standardised to weekly, then summed.        ;
            %*   - INPF1 weekly, INPF2 fortnightly, INPF3 monthly.            ;
            %*   - INPF4 annual, INPF5 quarterly.                             ;
            %*   - Missing frequency is treated as weekly.                    ;
            %*   - Input is already in participant order, so no sort.         ;
            %*----------------------------------------------------------------;

            data &evidence_name._weekly;
                retain &amount_column._summed
                       %if &evidence_number. = 1 %then %do; &asset_value_column._summed
                       %end;
                       ;
                set &evidence_name._current;
                by caseparticipantroleid;

                select (upcase(&frequency_column.));
                    when ('INPF1') &amount_column._standard = &amount_column.;
                    when ('INPF2') &amount_column._standard = &amount_column. / 2;
                    when ('INPF3') &amount_column._standard = &amount_column. / 4.33;
                    when ('INPF4') &amount_column._standard = &amount_column. / 52;
                    when ('INPF5') &amount_column._standard = &amount_column. / 13;
                    when ('') &amount_column._standard = &amount_column.;
                    otherwise;
                end;

                if first.caseparticipantroleid then do;
                    &amount_column._summed = &amount_column._standard;
                    %if &evidence_number. = 1 %then %do;
                        &asset_value_column._summed = &asset_value_column.;
                    %end;
                end;
                else do;
                    &amount_column._summed + &amount_column._standard;
                    %if &evidence_number. = 1 %then %do;
                        &asset_value_column._summed + &asset_value_column.;
                    %end;
                end;

                if last.caseparticipantroleid then output;
            run;
        %end;

        %if &evidence_number. >= 4 %then %do;
            %*----------------------------------------------------------------;
            %* FTC and MFTC: keep only the last piece per participant.        ;
            %*----------------------------------------------------------------;

            proc sort data=&evidence_name._current;
                by caseparticipantroleid evidence_effectivefrom;
            run;

            data &evidence_name._latest;
                set &evidence_name._current;
                by caseparticipantroleid evidence_effectivefrom;

                if last.caseparticipantroleid then output;
            run;
        %end;

        %*--------------------------------------------------------------------;
        %* Participants with an evidence change in the last N weeks.          ;
        %*   - Effective since period start and still active.                 ;
        %*   - WHERE filters during the read. Source read 2 of 2.             ;
        %*--------------------------------------------------------------------;

        data &evidence_name._new_evidence (drop=caseid evidenceid evidencetype
                                     evidence_start_date evidence_end_date
                                     evidenceactivationdate receiveddate
                                     evidence_effectivefrom statuscode
                                     correctionsetid participantid
                                     effective_datetime expiry_datetime
                                     audit_update_datetime audit_update_id
                                     audit_insert_datetime audit_insert_id);
            set ipvwaifa.&evidence_table.;
            where coalesce(evidence_effectivefrom, evidence_start_date)
                      >= "&report_period_start."d
              and datepart(expiry_datetime) >= "&mart_extract_date."d
              and upcase(statuscode) = "EDS1"
              and put(caseparticipantroleid, $assessed_participant_id.) = 'Y';
        run;

        %*--------------------------------------------------------------------;
        %* Only exclude where the income amount itself changed.               ;
        %*   - A description-only change does not exclude.                    ;
        %*   - Checks active pieces from CMS_name_EVIDENCE, already sorted.   ;
        %*   - Flags any piece differing from the previous one.               ;
        %*--------------------------------------------------------------------;

        %use_fmt(&evidence_name._new_evidence, caseparticipantroleid,
            changed_evidence_participant);
        %use_fmt(&evidence_name._new_evidence, successionid,
            changed_evidence_succession);

        data &evidence_name._amount_check;
            set &evidence_name._evidence
                (where=(put(caseparticipantroleid, $changed_evidence_participant.) = 'Y'
                        and put(successionid, $changed_evidence_succession.) = 'Y'));
            by caseparticipantroleid successionid evidence_effectivefrom;

            amount_changed = 0;
            lag_&amount_column. = lag(&amount_column.);

            if not first.successionid and lag_&amount_column. ne &amount_column. then
                amount_changed = 1;
        run;

        %use_fmt(&evidence_name._amount_check(where=(amount_changed = 1)),
                 caseparticipantroleid, changed_amount_participant);

        data &evidence_name._changes;
            set &evidence_name._new_evidence;
            where put(caseparticipantroleid, $changed_amount_participant.) = 'Y';
        run;
    %end;
%mend extract_cms_evidence;

%extract_cms_evidence;

************************************************************************************;
**** SECTION 6(B): CASEPARTICIPANTROLEID BASED EXCLUSIONS                       ****;
**** - Combines all evidence exclusions into one participant list               ****;
**** - Builds EXCLUDED_PARTICIPANT_ID and CASE_EXCLUDED_BY_PARTICIPANT formats  ****;
**** - Splits other income into SAL, CIRP and remaining                         ****;
**** - CIRP other income is saved to HSGDAY                                     ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* All participants excluded by an evidence change.                            ;
*-----------------------------------------------------------------------------;

data excluded_participants;
    set cms_other_income_changes (keep=caseparticipantroleid)
        cms_wages_salary_changes (keep=caseparticipantroleid)
        cms_ftc_changes (keep=caseparticipantroleid)
        cms_mftc_changes (keep=caseparticipantroleid)
        cms_asset_changes (keep=caseparticipantroleid);
run;

%use_fmt(excluded_participants, caseparticipantroleid, excluded_participant_id);
%use_fmt(assessed_participants(where=(put(caseparticipantroleid,
                                        $excluded_participant_id.) = "Y")),
         caseid, case_excluded_by_participant);

%put NOTE: SAL_Regex=%superq(sal_regex);

*-----------------------------------------------------------------------------;
* Remove SAL and CIRP from CMS other income evidence.                         ;
*   - SAL: details match the SAL_REGEX pattern.                               ;
*   - Pattern is compiled once, on the first row.                             ;
*   - CIRP: details mention income relief, CIRP or IRP.                       ;
*   - Remaining other income goes to CMS_OTHER_INCOME_REMAINING.              ;
*-----------------------------------------------------------------------------;

data cms_other_income_remaining
     cms_other_income_student
     hsgday.income_d15_oth_inc_cirp;
    set cms_other_income_weekly;
    retain student_income_pattern;
    drop student_income_pattern student_income_match is_cirp_income;

    if _n_ = 1 then student_income_pattern = prxparse("/&sal_regex./io");

    student_income_match = prxmatch(student_income_pattern, otherincomedetails);

    is_cirp_income = (index(upcase(otherincomedetails), 'INCOME RELIEF') > 0
                 or index(upcase(otherincomedetails), 'CIRP') > 0
                 or index(otherincomedetails, 'IRP') > 0);

    if student_income_match then output cms_other_income_student;
    else if is_cirp_income = 1 then output hsgday.income_d15_oth_inc_cirp;
    else output cms_other_income_remaining;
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

data cms_board_evidence;
    set ipvwaifa.det16_p_board_payment_cms;
    where upcase(statuscode) = "EDS1"
      and put(caseid, $reviewed_case_id.) = 'Y'
      and datepart(expiry_datetime) >= "&mart_extract_date."d
      and (coalesce(evidence_effectivefrom,
           evidence_start_date) >= "&report_period_start."d
           or datepart(effective_datetime) <= "&mart_extract_date."d);

    if evidence_effectivefrom = . then
        evidence_effectivefrom = evidence_start_date;
run;

*-----------------------------------------------------------------------------;
* Cases with a boarder evidence change this period.                           ;
*-----------------------------------------------------------------------------;

data board_changes;
    set cms_board_evidence;
    where evidence_effectivefrom >= "&report_period_start."d;
run;

%use_fmt(board_changes, caseid, case_with_board_change);

*-----------------------------------------------------------------------------;
* Board payment evidence effective at the view date.                          ;
*   - Cohort cases without a boarder exclusion.                               ;
*   - CURRENT_BOARD_EVIDENCE is also used in Section 10.                      ;
*-----------------------------------------------------------------------------;

proc sort data=cms_board_evidence
                                    (where=(datepart(effective_datetime) <= "&mart_extract_date."d
                                    and put(caseid, $case_with_board_change.) ne 'Y'))
          out=current_board_evidence;
    by caseid successionid evidence_effectivefrom evidence_start_date;
run;

*-----------------------------------------------------------------------------;
* Latest piece per succession, still current at period end.                   ;
*-----------------------------------------------------------------------------;

data current_boarders (drop=evidenceid evidencetype evidence_start_date
                    evidence_end_date evidenceactivationdate receiveddate
                    evidence_effectivefrom statuscode correctionsetid participantid
                    effective_datetime expiry_datetime audit_update_datetime
                    audit_update_id audit_insert_datetime audit_insert_id);
    set current_board_evidence;
    by caseid successionid evidence_effectivefrom evidence_start_date;

    if last.successionid and evidence_end_date >= "&report_period_end."d;
run;

proc sort data=current_boarders;
    by caseid descending amountpaid;
run;

*-----------------------------------------------------------------------------;
* Board income per case.                                                      ;
*   - CMS_BOARD: all board income summed.                                     ;
*   - CMS_BOARD_62_WITHOUT_TOP_TWO: 62 percent, excluding two largest         ;
*     payments.                                                               ;
*   - A2 (v6 log): production retained a misspelt variable name.              ;
*   - VARINITCHK=ERROR stopped the step, so it was removed.                   ;
*   - CMS_BOARD_62_WITHOUT_TOP_TWO is recalculated per row, no RETAIN needed. ;
*   - Output is in CASEID order.                                              ;
*-----------------------------------------------------------------------------;

data cms_board_totals (drop=amountpaid boarder_number cms_board_without_top_two);
    set current_boarders;
    by caseid descending amountpaid;
    retain cms_board cms_board_without_top_two;

    boarder_number + 1;
    cms_board = sum(cms_board, amountpaid);

    if first.caseid then do;
        boarder_number = 1;
        cms_board = amountpaid;
        cms_board_without_top_two = 0;
    end;

    if boarder_number > 2
        then cms_board_without_top_two = cms_board_without_top_two + amountpaid;

    cms_board_62_without_top_two = cms_board_without_top_two * 0.62;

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

data rental_evidence (rename=(amountpaid_=cms_rent_text));
    set curcfull.msddet44;
    where %extcurc(&extdate.);
run;

%use_hash(dataset=rental_evidence, functionname=use_evidenceid,
          varname=evidenceid, charnum=$);

*-----------------------------------------------------------------------------;
* Evidence descriptors for that rent evidence, cohort cases only.             ;
*   - Limiting to the cohort shrinks every later lookup.                      ;
*   - Section 10 drops non-cohort rows, so results are unchanged.             ;
*   - H3: v5 renamed FILEDATE here, but KEEP= dropped it.                     ;
*   - The rename only raised a WARNING (review L12).                          ;
*   - Removed, because DKROCOND=ERROR would stop the step.                    ;
*-----------------------------------------------------------------------------;

data rental_evidence_descriptors (keep=effectivefrom evidenceactivationdate
                                 receiveddate relatedid caseid correctionsetid
                                 participantid statuscode successionid);
    set curcfull.evidencedescriptor;
    where %extcurc(&extdate.)
      and evidencetype = 'MSDDET44'
      and put(caseid, $reviewed_case_id.) = 'Y';

    if use_evidenceid(relatedid) = 0;
run;

%use_hash(dataset=rental_evidence_descriptors, functionname=use_caseid,
          varname=caseid, charnum=$);

*-----------------------------------------------------------------------------;
* Primary case participant roles for those cases.                             ;
*-----------------------------------------------------------------------------;

data rental_primary_participants;
    set curcfull.caseparticipantrole;
    where %extcurc(&extdate.)
      and upcase(typecode) in ('PRI')
      and upcase(recordstatus) = 'RST1';
    keep caseparticipantroleid caseid typecode participantroleid;

    if use_caseid(caseid) = 0;
run;

%use_hash(dataset=rental_primary_participants, functionname=use_roleid,
          varname=participantroleid, charnum=$);

*-----------------------------------------------------------------------------;
* SWN for each concern role.                                                  ;
*   - SWN set only when the alternate ID is all digits.                       ;
*-----------------------------------------------------------------------------;

data rental_participant_swns;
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
            from rental_evidence as rep
                 left join rental_evidence_descriptors as evid
                 on rep.evidenceid = evid.relatedid
                 left join rental_primary_participants as cppr
                 on cppr.caseid = evid.caseid
                 left join rental_participant_swns as role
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

data latest_cms_rent;
    set rental_properties;
    by swn participantid caseid descending versionno;

    if first.participantid and put(caseid, $reviewed_case_id.) = 'Y';
run;

proc sort data=latest_cms_rent;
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
*   - C2 (v6 log, standards §10.3): CMS_RENT_TEXT is character.               ;
*   - Converted explicitly. Non-numeric values become missing.                ;
*   - Non-numeric values are counted as data quality issues.                  ;
*   - First 20 are written to the log as WARNINGs.                            ;
*-----------------------------------------------------------------------------;

%global invalid_rent_amount_count;
%let invalid_rent_amount_count = 0;

data cms_board_rent_totals (drop=cms_rent_text invalid_rent_amount_count);
    length caseid $50;
    merge cms_board_totals (keep=caseid cms_board)
          latest_cms_rent (keep=caseid cms_rent_text)
          end=last_row;
    by caseid;

    cms_rent = input(cms_rent_text, ?? best32.);

    if not missing(cms_rent_text) and missing(cms_rent) then do;
        invalid_rent_amount_count + 1;

        if invalid_rent_amount_count <= 20 then
            put 'WARNING: DQ - CMS rent amount is not numeric, treated as missing: '
                caseid= cms_rent_text=;
    end;

    cms_board_rent = sum(cms_board, cms_rent);
    cms_board_rent_62_percent = cms_board_rent * 0.62;

    if last_row then
        call symputx('invalid_rent_amount_count', invalid_rent_amount_count, 'G');
run;

%put NOTE: C2 - CMS rent amounts not numeric (treated as missing): &=invalid_rent_amount_count;

************************************************************************************;
**** SECTION 7(B): APPLY EXCLUSION RULES                                        ****;
**** - Milestones ended this period, or ending soon                             ****;
**** - Register eligibility checked this period                                 ****;
**** - IRR amount or calculation reason changed this period                     ****;
**** - Builds CASE_WITH_IRR_REASON_CHANGE format                                ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Milestones ending in or near the period.                                    ;
*   - Actual end within the last N weeks.                                     ;
*   - Or expected end within X days of the report.                            ;
*-----------------------------------------------------------------------------;

data milestone_exclusions;
    set curcfull.milestonedelivery;
    where put(caseid, $reviewed_case_id.) = 'Y'
      and ("&report_period_start."d le datepart(actualenddate) le "&mart_extract_date."d
           or "&mart_extract_date."d le datepart(expectedenddate) le "&milestone_window_end."d);
run;

*-----------------------------------------------------------------------------;
* Check Eligibility (Register) applied in the N week period.                  ;
*   - Latest decision per case, filed within the period.                      ;
*-----------------------------------------------------------------------------;

proc sort data=curcfull.casedecision (where=(%extcurc(&report_period_end.)
                                             and put(caseid, $reviewed_case_id.) = 'Y'
                                             and upcase(initreasoncode) = "CDIR1"))
          out=case_decisions;
    by caseid filedate;
run;

data eligibility_exclusions (keep=caseid casedecisionid filedate);
    set case_decisions;
    by caseid filedate;

    if last.caseid
       and "&report_period_start."d le datepart(filedate) le "&report_period_end."d;
run;

*-----------------------------------------------------------------------------;
* IRR amount evidence changed within the N week period.                       ;
*   - WHERE filters during the read, only CASEID is kept.                     ;
*-----------------------------------------------------------------------------;

data irr_amount_exclusions (keep=caseid);
    set ipvwaifa.det26_c_inc_rel_rent_cms (keep=caseid evidence_effectivefrom
                                                evidence_start_date
                                                effective_datetime
                                                expiry_datetime statuscode);
    where coalesce(evidence_effectivefrom,
      evidence_start_date) >= "&report_period_start."d
      and datepart(effective_datetime) le "&mart_extract_date."d
      and datepart(expiry_datetime) >= "&mart_extract_date."d
      and upcase(statuscode) = "EDS1"
      and put(caseid, $reviewed_case_id.) = 'Y';
run;

*-----------------------------------------------------------------------------;
* IRR calculation reason changed within the N week period.                    ;
*   - WHERE filters during the read, only CASEID is kept.                     ;
*-----------------------------------------------------------------------------;

data irr_reason_exclusions (keep=caseid);
    set ipvwaifa.det41_c_irr_calc_reason_cms (keep=caseid evidence_effectivefrom
                                                   evidence_start_date
                                                   effective_datetime
                                                   expiry_datetime statuscode);
    where coalesce(evidence_effectivefrom,
      evidence_start_date) >= "&report_period_start."d
      and datepart(effective_datetime) le "&mart_extract_date."d
      and datepart(expiry_datetime) >= "&mart_extract_date."d
      and upcase(statuscode) = "EDS1"
      and put(caseid, $reviewed_case_id.) = 'Y';
run;

%use_fmt(irr_reason_exclusions, caseid, case_with_irr_reason_change);

************************************************************************************;
**** SECTION 7(C): CASEID BASED EXCLUSIONS                                      ****;
**** - Combines all case-level exclusions into one list                         ****;
**** - Builds EXCLUDED_CASE_ID format                                           ****;
************************************************************************************;

data excluded_cases;
    set board_changes (keep=caseid)
        milestone_exclusions (keep=caseid)
        eligibility_exclusions (keep=caseid)
        irr_amount_exclusions (keep=caseid)
        irr_reason_exclusions (keep=caseid);
run;

%use_fmt(excluded_cases, caseid, excluded_case_id);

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
*   - ASSESSED_PARTICIPANTS is already sorted by SWN (Section 4).             ;
*-----------------------------------------------------------------------------;

data participant_swiftt_income;
    merge assessed_participants (in=in_participant
                               where=(put(caseid, $case_excluded_by_person.) ne "Y"
                                      and put(caseid,
                                      $case_excluded_by_participant.) ne "Y"
                                      and put(caseid, $excluded_case_id.) ne "Y"))
          latest_ccs_income (keep=swn ccs_net_income)
          benefit_totals (keep=swn benefit_net_paid swiftt_ftc_paid)
          swiftt_income_by_type (keep=swn swiftt_income_without_rental
                         swiftt_income_with_rental swiftt_earnings swiftt_superannuation
                         swiftt_other_income swiftt_acc swiftt_overseas_pension
                         swiftt_child_support_regular swiftt_child_support_private
                         swiftt_child_support_partner swiftt_rental_income)
          swiftt_interest_totals (keep=swn swiftt_interest)
          swiftt_dividend_totals (keep=swn swiftt_dividends)
          swiftt_asset_totals (keep=swn swiftt_cash_assets)
          sals_income_and_allowance (keep=swn sals_personal_income
                                  sals_student_allowance has_current_sals_application)
          cirp_payments (keep=swn cirp_weekly_payment)
          tenti_board_rent_totals (keep=swn swiftt_board_rent
          swiftt_board_rent_62_percent)
          nap_totals (keep=swn nap_income);
    by swn;

    if in_participant;
run;

proc sort data=participant_swiftt_income;
    by caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* Add CMS evidence income per case participant.                               ;
*-----------------------------------------------------------------------------;

data participant_income;
    merge participant_swiftt_income (in=in_participant)
          cms_asset_weekly (keep=caseparticipantroleid weeklyincome_summed
                                       assetsvalue_summed
                            rename=(weeklyincome_summed=cms_asset_weekly_income
                                    assetsvalue_summed=cms_asset_value))
          cms_other_income_remaining (keep=caseparticipantroleid
                                            otherincome_summed
                                      rename=(otherincome_summed=cms_other_income))
          cms_wages_salary_weekly (keep=caseparticipantroleid
                                               wagesorsalary_summed
                                   rename=(wagesorsalary_summed=cms_wages_salary))
          cms_ftc_latest (keep=caseparticipantroleid amountofftcreceived)
          cms_mftc_latest (keep=caseparticipantroleid minimumftc);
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
       and service_code not in ('030' '330' '050' '350' '600' '601' '610' '115' '125'
                        '040' '340' '044' '344' '366' '666' '367' '667' '180'
                        '181' '')
       and benefit_status_code in ('3' '4' '5') then do;
        cms_asset_weekly_income = 0;
        cms_other_income = 0;
        cms_wages_salary = 0;
        cms_asset_value = 0;
    end;
    else do;
        swiftt_income_without_rental = 0;
        swiftt_income_with_rental = 0;
        swiftt_earnings = 0;
        swiftt_interest = 0;
        swiftt_dividends = 0;
        swiftt_superannuation = 0;
        swiftt_other_income = 0;
        swiftt_acc = 0;
        swiftt_overseas_pension = 0;
        swiftt_cash_assets = 0;
        swiftt_child_support_regular = 0;
        swiftt_child_support_private = 0;
        swiftt_child_support_partner = 0;
        swiftt_rental_income = 0;
    end;

    *-------------------------------------------------------------------------;
    * Prefer SWIFTT FTC over CMS FTC.                                         ;
    *-------------------------------------------------------------------------;

    if swiftt_ftc_paid not in (. 0) then amountofftcreceived = 0;

    *-------------------------------------------------------------------------;
    * CCS income counts only when there is no other income.                   ;
    *-------------------------------------------------------------------------;

    if sum(benefit_net_paid, swiftt_income_with_rental, cms_other_income,
        cms_wages_salary) > 0
        then ccs_net_income = 0;
run;

*-----------------------------------------------------------------------------;
* Total income per case and primary SWN.                                      ;
*-----------------------------------------------------------------------------;

proc summary data=work.participant_income chartype nway;
    class caseid primary_swn primary_swn_type / order=unformatted ascending;
    var ccs_net_income cirp_weekly_payment benefit_net_paid swiftt_ftc_paid
        swiftt_income_without_rental swiftt_income_with_rental swiftt_earnings
        swiftt_interest swiftt_dividends swiftt_superannuation swiftt_other_income
        swiftt_rental_income swiftt_acc swiftt_overseas_pension
        swiftt_child_support_regular swiftt_child_support_private
        swiftt_child_support_partner swiftt_cash_assets sals_personal_income
        sals_student_allowance cms_asset_weekly_income cms_asset_value cms_other_income
        cms_wages_salary amountofftcreceived minimumftc swiftt_board_rent
        swiftt_board_rent_62_percent nap_income;
    output out=case_income_totals (drop=_:) sum()= / ways inherit;
run;

*-----------------------------------------------------------------------------;
* Add case details and board income.                                          ;
*   - Missing summary totals are set to zero first.                           ;
*   - Then assess asset income and build the income baskets.                  ;
*-----------------------------------------------------------------------------;

data household_income (drop=i);
    merge case_income_totals (in=in_total)
          case_details
          cms_board_totals (keep=caseid cms_board cms_board_62_without_top_two)
          cms_board_rent_totals (keep=caseid cms_board_rent cms_board_rent_62_percent);
    by caseid;

    array income_totals{*} primary_swn ccs_net_income cirp_weekly_payment
                          benefit_net_paid swiftt_ftc_paid swiftt_income_without_rental
                          swiftt_income_with_rental swiftt_earnings swiftt_interest
                          swiftt_dividends swiftt_superannuation swiftt_other_income
                          swiftt_rental_income swiftt_acc swiftt_overseas_pension
                          swiftt_child_support_regular swiftt_child_support_private
                          swiftt_child_support_partner swiftt_cash_assets
                          sals_personal_income sals_student_allowance
                          cms_asset_weekly_income cms_asset_value cms_other_income
                          cms_wages_salary amountofftcreceived minimumftc
                          swiftt_board_rent swiftt_board_rent_62_percent nap_income;

    if in_total;

    *-------------------------------------------------------------------------;
    * Missing summary totals become zero.                                     ;
    *   - Only summary variables, not case or board fields.                   ;
    *   - PRIMARY_SWN is included, matching the previous zero-fill.           ;
    *-------------------------------------------------------------------------;

    do i = 1 to dim(income_totals);
        if income_totals{i} = . then income_totals{i} = 0;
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

    total_asset_value = sum(swiftt_cash_assets, cms_asset_value);

    if total_asset_value gt asset_threshold then do;
        assets_above_threshold = sum(total_asset_value, -asset_threshold);
        swiftt_annual_asset_income = sum(swiftt_interest, swiftt_dividends) * 52;

        if swiftt_cash_assets = 0 and swiftt_annual_asset_income = 0 then
            swiftt_weekly_asset_income = 0;

        *---------------------------------------------------------------------;
        * Skip C to F when there are no SWIFTT assets.                        ;
        *   - Avoids division by zero, result unchanged.                      ;
        *   - SWIFTT_WEEKLY_ASSET_INCOME stays missing, as before.            ;
        *---------------------------------------------------------------------;

        if swiftt_annual_asset_income ne 0 and swiftt_cash_assets ne 0 then do;
            income_per_asset_dollar = swiftt_annual_asset_income / swiftt_cash_assets;
            swiftt_assets_above_threshold = sum(swiftt_cash_assets, -asset_threshold);
            swiftt_weekly_asset_income = (income_per_asset_dollar *
                swiftt_assets_above_threshold) / 52;
        end;

        actual_weekly_asset_income = sum(swiftt_weekly_asset_income,
            cms_asset_weekly_income);
        deemed_weekly_asset_income = (assets_above_threshold * 0.0284) / 52;
        assessed_asset_income = max(actual_weekly_asset_income,
            deemed_weekly_asset_income);
    end;
    else assessed_asset_income = 0;

    *-------------------------------------------------------------------------;
    * Old boarder rule income basket (OT/OB).                                 ;
    *-------------------------------------------------------------------------;

    household_income_old_boarder = sum(benefit_net_paid, swiftt_income_without_rental,
                     ccs_net_income, cirp_weekly_payment, cms_other_income,
                     cms_wages_salary, cms_board_62_without_top_two,
                     assessed_asset_income, sals_personal_income,
                     sals_student_allowance);

    *-------------------------------------------------------------------------;
    * New boarder rule income basket (NT/NB, OT/NB).                          ;
    *   - Req 19.09 adds rental property and NAP income.                      ;
    *-------------------------------------------------------------------------;

    household_income_new_boarder = sum(benefit_net_paid, swiftt_income_with_rental,
                         ccs_net_income, cirp_weekly_payment, cms_other_income,
                         cms_wages_salary, assessed_asset_income, sals_personal_income,
                         sals_student_allowance, nap_income);

    *-------------------------------------------------------------------------;
    * Board as the only income counts in full.                                ;
    *-------------------------------------------------------------------------;

    if household_income_old_boarder = cms_board_62_without_top_two
        then household_income_old_boarder = cms_board;

    *-------------------------------------------------------------------------;
    * One FTC source has already been set to zero.                            ;
    *-------------------------------------------------------------------------;

    ftc_received = sum(swiftt_ftc_paid, amountofftcreceived);

    *-------------------------------------------------------------------------;
    * SWIFTT is the source of truth for board and rent.                       ;
    *   - CMS board and rent is used when SWIFTT has none.                    ;
    *-------------------------------------------------------------------------;

    swiftt_board_rent_62_or_missing = ifn(swiftt_board_rent_62_percent = 0, .,
        swiftt_board_rent_62_percent);
    assessed_board_rent_62_percent = coalesce(swiftt_board_rent_62_or_missing,
        cms_board_rent_62_percent);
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
* MACRO HOUSEHOLD_INCOME_IRR                                                  ;
*   - Generates DATA step code for household-income IRR (FR-01).              ;
*   - HOUSEHOLD_INCOME: household weekly income variable (required).          ;
*   - THRESHOLD: income threshold variable (required).                        ;
*   - BOARD_RENT: board and rent variable, blank for old rule.                ;
*   - RESULT: result variable (required).                                     ;
*   - RESULT is missing when income or threshold is not positive.             ;
*   - Uses FTC_PORTION from the calling step.                                 ;
*-----------------------------------------------------------------------------;

%macro household_income_irr(household_income=, threshold=, board_rent=, result=);
    %*------------------------------------------------------------------------;
    %* Income up to the threshold at 25 percent.                              ;
    %*   - Income above the threshold at 50 percent.                          ;
    %*   - Plus the FTC portion.                                              ;
    %*   - New boarder rule adds 62 percent of board and rent.                ;
    %*   - One final round after the 0.01 nudge, as production.               ;
    %*   - The arithmetic must not change.                                    ;
    %*------------------------------------------------------------------------;

    %local board_rent_term;
    %let board_rent_term =;
    %if %length(&board_rent.) %then %let board_rent_term = , &board_rent.;

    if &household_income. > 0 and &threshold. > 0 then do;
        if &household_income. <= &threshold. then
            &result. = round(sum(0.25 * &household_income.,
                ftc_portion &board_rent_term., 0.01), 0.01);
        else
            &result. = round(sum(0.25 * &threshold.,
                              0.50 * (&household_income. - &threshold.),
                              ftc_portion &board_rent_term., 0.01), 0.01);
    end;
%mend household_income_irr;

*-----------------------------------------------------------------------------;
* MACRO ESTIMATED_IRR                                                         ;
*   - Generates DATA step code for the estimated IRR (FR-02).                 ;
*   - Larger of income and JS IRR, floored to whole dollars.                  ;
*   - INCOME_IRR: income IRR variable, or a period for none (required).       ;
*   - JS_IRR: JS IRR variable (required).                                     ;
*   - RESULT: result variable (required).                                     ;
*   - Missing becomes 0.                                                      ;
*   - Non-zero values below IRR_MINIMUM become IRR_MINIMUM.                   ;
*-----------------------------------------------------------------------------;

%macro estimated_irr(income_irr=, js_irr=, result=);
    &result. = floor(max(&income_irr., &js_irr.));

    if missing(&result.) then &result. = 0;

    if 0 < &result. < &irr_minimum. then &result. = &irr_minimum.;
%mend estimated_irr;

*-----------------------------------------------------------------------------;
* Couples for the 9(B) 30 hour earnings test.                                 ;
*   - Partner, additional occupant and signatory roles only.                  ;
*   - Couple: more than one distinct adult SWN per household unit.            ;
*   - DISTINCT stops stacked tenancy and register rows double counting.       ;
*-----------------------------------------------------------------------------;

proc sql;
    create table couple_households as
        select caseid,
               role_householdunit,
               count(distinct swn) as adults_in_household_unit
            from participants_all_roles
            where upcase(applicationrole) in ('MSDAPROLE2', 'MSDAPROLE3',
                                              'MSDAPROLE5')
            group by caseid, role_householdunit
            having calculated adults_in_household_unit > 1;
quit;

%use_fmt(couple_households, caseid, couple_case_id);
%use_fmt(cms_mftc_latest, caseid, case_with_mftc_evidence);

*-----------------------------------------------------------------------------;
* H1: count of cases with no household type JS rate.                          ;
*   - Stays 0 when HOUSEHOLD_INCOME is empty.                                 ;
*-----------------------------------------------------------------------------;

%global missing_js_rate_count;
%let missing_js_rate_count = 0;

*-----------------------------------------------------------------------------;
* Estimated IRRs and MFTC top-up, one row per case.                           ;
*   - Output stays in CASEID order for the Section 10 merge.                  ;
*-----------------------------------------------------------------------------;

data case_estimated_irrs (drop=js_rate_25_percent js_rate_25_percent_before_aga
                                 missing_js_rate_count i weekly_earnings);
    length mftc_eligible mftc_top_up_applied_nt_nb 8;
    array estimated_irrs{3} estimated_irr_nt_nb estimated_irr_ot_nb estimated_irr_ot_ob;
    length new_threshold old_threshold js_rate js_rate_before_aga 8;
    set household_income end=last_case;

    *-------------------------------------------------------------------------;
    * FTC portion, current and pre-AGA.                                       ;
    *   - Applies with children in care.                                      ;
    *   - FTC income is capped at the entitlement.                            ;
    *-------------------------------------------------------------------------;

    ftc_portion = 0;
    ftc_portion_before_aga = 0;

    if has_child_in_care = 'Y' and num_of_children > 0 then do;
        if ftc_received > 0 then do;
            ftc_portion = 0.25 * min(ftc_received, ftc_entitlement);
            ftc_portion_before_aga = 0.25 * min(ftc_received,
                ftc_entitlement_before_aga);
        end;
        else do;
            ftc_portion = 0.25 * ftc_entitlement;
            ftc_portion_before_aga = 0.25 * ftc_entitlement_before_aga;
        end;
    end;

    *-------------------------------------------------------------------------;
    * Jobseeker-equivalent (minimum) IRR.                                     ;
    *   - JS_IRR_OLD_BOARDER: old boarder rule (OT/OB).                       ;
    *   - JS_IRR_NEW_BOARDER: new boarder rule (NT/NB, OT/NB).                ;
    *   - JS_IRR_BEFORE_AGA: AGA FR-04 counterfactual.                        ;
    *   - H1 (standards §10.3): the ?? modifier is deliberate.                ;
    *   - Household types outside HHTYPE1-5 have no JS rate.                  ;
    *   - Every miss is counted, first 20 logged as WARNINGs.                 ;
    *-------------------------------------------------------------------------;

    if not missing(householdtype) then do;
        js_rate = input(put(householdtype, $household_type_js_rate.), ?? 32.);
        js_rate_before_aga = input(put(householdtype, $hh_type_js_rate_before_aga.),
            ?? 32.);

        if missing(js_rate) or missing(js_rate_before_aga) then do;
            missing_js_rate_count + 1;

            if missing_js_rate_count <= 20 then
                put 'WARNING: DQ - no JS rate for household type ' caseid=
                    householdtype= js_rate= js_rate_before_aga=;
        end;
    end;

    if js_rate > 0 then js_rate_25_percent = 0.25 * js_rate;
    if js_rate_before_aga > 0
        then js_rate_25_percent_before_aga = 0.25 * js_rate_before_aga;

    js_irr_old_boarder = round(sum(js_rate_25_percent, ftc_portion), 0.01);
    js_irr_new_boarder = round(sum(js_rate_25_percent, ftc_portion,
        assessed_board_rent_62_percent), 0.01);
    js_irr_before_aga = round(sum(js_rate_25_percent_before_aga, ftc_portion_before_aga,
                                    assessed_board_rent_62_percent), 0.01);

    *-------------------------------------------------------------------------;
    * Sole tenant or other tenant threshold, new and old.                     ;
    *   - Sole: single households, or sole parent without eligible children.  ;
    *-------------------------------------------------------------------------;

    if householdtype in ('HHTYPE3', 'HHTYPE4')
       or (householdtype = 'HHTYPE5' and put(caseid,
       $case_with_eligible_children.) ne 'Y')
       then do;
        new_threshold = &sole_tenant_new_threshold.;
        old_threshold = &sole_tenant_old_threshold.;
    end;
    else do;
        new_threshold = &other_tenant_new_threshold.;
        old_threshold = &other_tenant_old_threshold.;
    end;

    *-------------------------------------------------------------------------;
    * Household-income IRR three ways (FR-01).                                ;
    *-------------------------------------------------------------------------;

    %household_income_irr(household_income=household_income_new_boarder,
            threshold=new_threshold,
            board_rent=assessed_board_rent_62_percent,
            result=household_income_irr_nt_nb);
    %household_income_irr(household_income=household_income_new_boarder,
            threshold=old_threshold,
            board_rent=assessed_board_rent_62_percent,
            result=household_income_irr_ot_nb);
    %household_income_irr(household_income=household_income_old_boarder,
            threshold=old_threshold,
            board_rent=, result=household_income_irr_ot_ob);

    *-------------------------------------------------------------------------;
    * Estimated IRR three ways, each with its JS IRR (FR-02).                 ;
    *-------------------------------------------------------------------------;

    %estimated_irr(income_irr=household_income_irr_nt_nb, js_irr=js_irr_new_boarder,
        result=estimated_irr_nt_nb);
    %estimated_irr(income_irr=household_income_irr_ot_nb, js_irr=js_irr_new_boarder,
        result=estimated_irr_ot_nb);
    %estimated_irr(income_irr=household_income_irr_ot_ob, js_irr=js_irr_old_boarder,
        result=estimated_irr_ot_ob);

    *-------------------------------------------------------------------------;
    * AGA FR-04 counterfactual.                                               ;
    *   - JS_IRR_SETS_ESTIMATE: recommended NT/NB estimate set by the JS IRR. ;
    *-------------------------------------------------------------------------;

    js_irr_sets_estimate = (js_irr_new_boarder > coalesce(household_income_irr_nt_nb,
        0));

    %estimated_irr(income_irr=., js_irr=js_irr_before_aga,
        result=estimated_js_irr_before_aga);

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
    mftc_top_up_applied_nt_nb = 0;

    if put(caseid, $case_with_mftc_evidence.) = 'Y' then mftc_eligible = 1;
    else if age_youngest ne .
            and age_youngest < 18
            and (swiftt_earnings not in (., 0)
                 or ccs_net_income not in (., 0)
                 or cms_wages_salary not in (., 0)) then do;
        weekly_earnings = round(sum(swiftt_earnings, ccs_net_income, cms_wages_salary),
                         0.01);

        if put(caseid, $couple_case_id.) = 'Y' then
            mftc_eligible = (weekly_earnings >= &minimum_wage_net_pay_30_hours.);
        else mftc_eligible = (weekly_earnings >= &minimum_wage_net_pay_20_hours.);
    end;

    if mftc_eligible then do i = 1 to dim(estimated_irrs);
        if estimated_irrs{i} < (&mftc_irr_threshold. + ftc_portion) then do;
            if i = 1 then mftc_top_up_applied_nt_nb = 1;
            estimated_irrs{i} = floor(&mftc_irr_threshold. + ftc_portion);
        end;
    end;

    if last_case then
        call symputx('missing_js_rate_count', missing_js_rate_count, 'G');
run;

%put NOTE: H1 - cases with no JS rate for their household type: &=missing_js_rate_count;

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

data irr_change_reasons (keep=caseid irrchange_effective_date irrchangereason)
     / view=irr_change_reasons;
    set ipvwaifa.det41_c_irr_calc_reason_cms;
    where put(caseid, $reviewed_case_id.) = 'Y'
      and put(caseid, $case_with_irr_reason_change.) ne 'Y'
      and statuscode = 'EDS1'
      and datepart(effective_datetime) le "&mart_extract_date."d
      and datepart(expiry_datetime) gt "&mart_extract_date."d;
    format irrchange_effective_date date9.;

    irrchange_effective_date = coalesce(evidence_effectivefrom, evidence_start_date);
run;

*-----------------------------------------------------------------------------;
* Latest reason per case.                                                     ;
*   - Stable sort keeps source order for same-date ties.                      ;
*-----------------------------------------------------------------------------;

proc sort data=irr_change_reasons out=irr_change_reasons_sorted;
    by caseid irrchange_effective_date;
run;

data latest_irr_change_reason;
    set irr_change_reasons_sorted;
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

proc sort data=assessed_participants (keep=caseid swn caseparticipantroleid)
          out=case_participant_lookup nodupkey;
    by swn caseid caseparticipantroleid;
run;

*-----------------------------------------------------------------------------;
* MACRO BUILD_INCOME_CHANGE_EVENTS                                            ;
*   - Builds dated income-change events, each AGA or non-AGA.                 ;
*   - No parameters. Reads AGA_CHGTP and AGA_EFFECTIVE_DATE.                  ;
*   - Also reads REPORT_PERIOD_END and NAP_DATE_VAR.                          ;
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

    %local nap_date_column_exists nap_row_count;
    %let nap_date_column_exists = %column_exists(non_accommodation_payments,
        &nap_date_var.);

    %if &nap_date_column_exists. = 0 %then %do;
        proc sql noprint;
            select count(*) into :nap_row_count trimmed
                from non_accommodation_payments;
        quit;

        %if &nap_row_count. > 0 %then %do;
            %put WARNING: DQ - NAP date &nap_date_var. missing,;
            %put WARNING- DQ - &nap_row_count. row(s) at &report_period_end..;
            %put NOTE: [build_income_change_events] non_accommodation_payments has no column;
            %put NOTE: [build_income_change_events] &nap_date_var. (nap_date_var).;
            %put NOTE: [build_income_change_events] Each NAP client gets a non-AGA;
            %put NOTE: [build_income_change_events] event at the period end instead.;
        %end;
        %else %do;
            %put NOTE: [build_income_change_events] non_accommodation_payments has no column;
            %put NOTE: [build_income_change_events] &nap_date_var. (nap_date_var),;
            %put NOTE: [build_income_change_events] but there are no NAP rows.;
        %end;
    %end;

    %*------------------------------------------------------------------------;
    %* SWIFTT, SALS, CIRP and NAP events, by SWN.                             ;
    %*   - Blank CHGTP counts as non-AGA.                                     ;
    %*------------------------------------------------------------------------;

    data income_events_swiftt (keep=swn change_date is_aga aga_flag event_source);
        length event_source $16 aga_flag $1;
        format change_date date9.;

        set benefit_payment_rates (in=in_srte
            keep=swn effective_from_date rate_change_type_code)
            swiftt_income_declarations (in=in_incm keep=swn effdt incst
                                     where=(incst = '1')
                                     rename=(effdt=effective_from_date))
            current_ccs_records (in=in_ccs keep=swn effective_from_date)
            tenti_board_rent_history (in=in_tenti keep=client_swn changed_date
                       rename=(client_swn=swn))
            sals_income_changes (in=in_sals keep=swn change_date income_changed
                                 where=(income_changed = 'Y')
                                 rename=(change_date=sals_income_change_date))
            student_allowance_changes (in=in_sa keep=swn change_date
                                   rename=(change_date=student_allowance_change_date))
            cirp_payments (in=in_cirp keep=swn cirp_change_date)
            %if &nap_date_column_exists. %then %do;
                non_accommodation_payments (in=in_nap keep=client_swn &nap_date_var.
                                   rename=(client_swn=swn))
            %end;
            %else %do;
                non_accommodation_payments (in=in_nap keep=client_swn
                                   rename=(client_swn=swn))
            %end;
            ;

        is_aga = 0;

        if in_srte then do;
            event_source = 'SWIFTT SRTE';
            change_date = effective_from_date;
            is_aga = (strip(rate_change_type_code) in (&aga_chgtp.));
        end;
        else if in_incm then do;
            event_source = 'SWIFTT INCM';
            change_date = effective_from_date;
        end;
        else if in_ccs then do;
            event_source = 'SWIFTT CCS';
            change_date = effective_from_date;
        end;
        else if in_tenti then do;
            event_source = 'SWIFTT TENTI';
            change_date = %sas_date_expression(tenti_board_rent_history, changed_date);
        end;
        else if in_sals then do;
            event_source = 'SALS INCOME';
            change_date = sals_income_change_date;
        end;
        else if in_sa then do;
            event_source = 'SALS SA';
            change_date = student_allowance_change_date;
        end;
        else if in_cirp then do;
            event_source = 'SWIFTT CIRP';
            change_date = %sas_date_expression(cirp_payments, cirp_change_date);
        end;
        else if in_nap then do;
            event_source = 'SWIFTT NAP';
            %if &nap_date_column_exists. %then %do;
                change_date = %sas_date_expression(non_accommodation_payments,
                    &nap_date_var.);
            %end;
            %else %do;
                change_date = "&report_period_end."d;
            %end;
        end;

        aga_flag = ifc(is_aga, 'Y', 'N');

        if not missing(change_date) and change_date <= "&report_period_end."d;
    run;

    %*------------------------------------------------------------------------;
    %* CMS evidence events, by case participant.                              ;
    %*   - D3: FTC or MFTC on the AGA date is AGA.                            ;
    %*------------------------------------------------------------------------;

    data income_events_cms (keep=caseparticipantroleid change_date is_aga
                                 aga_flag event_source);
        length event_source $16 aga_flag $1;
        format change_date date9.;

        set cms_asset_evidence (in=in_cms_asset keep=caseparticipantroleid
                                            evidence_effectivefrom)
            cms_other_income_evidence (in=in_cms_other_income keep=caseparticipantroleid
                                                     evidence_effectivefrom)
            cms_wages_salary_evidence (in=in_cms_wages_salary keep=caseparticipantroleid
                                                     evidence_effectivefrom)
            cms_ftc_evidence (in=in_cms_ftc keep=caseparticipantroleid
                                             evidence_effectivefrom)
            cms_mftc_evidence (in=in_cms_mftc keep=caseparticipantroleid
                                              evidence_effectivefrom);

        change_date = evidence_effectivefrom;
        event_source = ifc(in_cms_ftc or in_cms_mftc, 'CMS FTC', 'CMS EVIDENCE');
        is_aga = ((in_cms_ftc or in_cms_mftc)
            and change_date = "&aga_effective_date."d);
        aga_flag = ifc(is_aga, 'Y', 'N');

        if not missing(change_date) and change_date <= "&report_period_end."d;
    run;

    %*------------------------------------------------------------------------;
    %* CMS boarder and rental events, by case.                                ;
    %*   - Rental rows outside the cohort are dropped.                        ;
    %*------------------------------------------------------------------------;

    data income_events_case (keep=caseid change_date is_aga aga_flag event_source);
        length caseid $50 event_source $16 aga_flag $1;
        format change_date date9.;

        set current_board_evidence (in=in_cms_board keep=caseid evidence_effectivefrom)
            rental_properties (in=in_cms_rental keep=caseid effectivefrom
                               where=(not missing(caseid)));

        if in_cms_rental and put(caseid, $reviewed_case_id.) ne 'Y' then delete;

        is_aga = 0;
        aga_flag = 'N';

        if in_cms_board then do;
            event_source = 'CMS BOARDERS';
            change_date = evidence_effectivefrom;
        end;
        else do;
            event_source = 'CMS RENTAL';
            change_date = %sas_date_expression(rental_properties, effectivefrom);
        end;

        if not missing(change_date) and change_date <= "&report_period_end."d;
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
        select m.caseid, e.change_date, e.is_aga, e.aga_flag, e.event_source
            from income_events_swiftt as e
                 inner join case_participant_lookup as m
                 on e.swn = m.swn
        union
        select m.caseid, c.change_date, c.is_aga, c.aga_flag, c.event_source
            from income_events_cms as c
                 inner join case_participant_lookup as m
                 on c.caseparticipantroleid = m.caseparticipantroleid
        union
        select caseid, change_date, is_aga, aga_flag, event_source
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

data case_aga_income_result (keep=caseid income_change_aga_only last_income_change_date
                           last_income_change_is_aga);
    merge income_change_events (in=in_event)
          latest_irr_change_reason (keep=caseid irrchange_effective_date);
    by caseid;
    retain changes_since_irr_change non_aga_since_irr_change non_aga_changes_in_period;
    length income_change_aga_only last_income_change_is_aga $1;
    format last_income_change_date date9.;

    if in_event;

    if first.caseid then do;
        changes_since_irr_change = 0;
        non_aga_since_irr_change = 0;
        non_aga_changes_in_period = 0;
    end;

    *-------------------------------------------------------------------------;
    * Events after the last IRR change.                                       ;
    *   - A missing IRR change date means every event counts.                 ;
    *-------------------------------------------------------------------------;

    if change_date > irrchange_effective_date then do;
        changes_since_irr_change + 1;
        non_aga_since_irr_change + (aga_flag = 'N');
    end;

    if "&report_period_start."d <= change_date <= "&report_period_end."d
        and aga_flag = 'N' then
        non_aga_changes_in_period + 1;

    if last.caseid then do;
        last_income_change_date = change_date;
        last_income_change_is_aga = aga_flag;

        if upcase("&aga_income_scope.") = 'LAST_EVENT' then
            income_change_aga_only = ifc(non_aga_changes_in_period = 0
                and aga_flag = 'Y', 'Y', 'N');
        else income_change_aga_only = ifc(changes_since_irr_change > 0
            and non_aga_since_irr_change = 0, 'Y', 'N');

        output;
    end;
run;

************************************************************************************;
**** 10(D): MATERIAL DIFFERENCES, THRESHOLD SUPPRESSION AND AGA FLAG            ****;
**** - Review cohort: waitlist, or IRR change before period start               ****;
**** - Threshold FR-05: no task when any difference is in window                ****;
**** - Suppressed rows go to SUPPRESSED_CASES with a reason                     ****;
**** - AGA flag only on rows still material (FR-05, TC-A16)                     ****;
**** - AGA-only rows also recorded unless AGA_ROWS_TO_S2P is Y                  ****;
**** - Logs suppression counts by reason                                        ****;
************************************************************************************;

*-----------------------------------------------------------------------------;
* Compare estimated and current IRR (H2, standards §17, SR-FR-01).            ;
*   - Every suppressed row goes to SUPPRESSED_CASES with its reason.          ;
*   - Threshold rows carry a 0/1 match flag per variant.                      ;
*   - Plus the first matching variant: NT_NB, OT_NB or OT_OB.                 ;
*   - That is the evidence Threshold AC3 needs.                               ;
*   - AGA-only rows held from S2P carry reason AGA.                           ;
*   - They also carry the flag from each AGA path.                            ;
*   - CASES_FOR_OUTPUT needs an explicit OUTPUT at the end.                   ;
*-----------------------------------------------------------------------------;

data cases_for_output
     suppressed_cases (keep=caseid primary_swn primary_swn_type period_ending_date
                          incomerelatedrent irrchangereason
                          irrchange_effective_date estimated_irr_nt_nb
                          estimated_irr_ot_nb estimated_irr_ot_ob irr_difference_nt_nb
                          irr_difference_ot_nb irr_difference_ot_ob match_nt_nb
                          match_ot_nb match_ot_ob suppress_reason aga_income_path
                          aga_js_path);
    length period_ending_date irr_difference_nt_nb irr_difference_ot_nb
           irr_difference_ot_ob match_nt_nb match_ot_nb match_ot_ob 8
           suppress_reason $5
           js_change_aga_only IRR_Changes_Due_Solely_to_AGA validation_check
           aga_income_path
           aga_js_path $1;
    format period_ending_date date9.;
    merge case_estimated_irrs (in=in_calc) latest_irr_change_reason
        cases_over_income_limit case_aga_income_result;
    by caseid;

    if in_calc;

    *-------------------------------------------------------------------------;
    * Existing review cohort.                                                 ;
    *   - Waitlist cases, or IRR change effective before period start.        ;
    *   - Excludes MSDCALREA5: did not apply for IRR.                         ;
    *   - Excludes MSDCALREA6: did not provide verification.                  ;
    *-------------------------------------------------------------------------;

    if primary_swn_type = 'Waitlist'
       or (irrchange_effective_date < "&report_period_start."d
           and irrchangereason ne 'MSDCALREA5'
           and irrchangereason ne 'MSDCALREA6');

    *-------------------------------------------------------------------------;
    * Reason code to description, after its last use.                         ;
    *   - PUT, not FORMAT: the format name exceeds 30 characters.             ;
    *   - Suppressed rows of both kinds carry the description.                ;
    *-------------------------------------------------------------------------;

    irrchangereason = put(irrchangereason, $curam_msdirrcalculationreason.);

    period_ending_date = input("&report_period_end.", date9.);

    *-------------------------------------------------------------------------;
    * Threshold FR-04: differences between estimated and current IRR.         ;
    *-------------------------------------------------------------------------;

    irr_difference_nt_nb = estimated_irr_nt_nb - incomerelatedrent;
    irr_difference_ot_nb = estimated_irr_ot_nb - incomerelatedrent;
    irr_difference_ot_ob = estimated_irr_ot_ob - incomerelatedrent;

    *-------------------------------------------------------------------------;
    * Threshold FR-05: no task if ANY active difference matches.              ;
    *   - A missing difference never matches.                                 ;
    *   - Replaces the 19.05 and 19.06 rules.                                 ;
    *-------------------------------------------------------------------------;

    match_nt_nb = (&irr_tolerance_lower. <= irr_difference_nt_nb
                   <= &irr_tolerance_upper.);
    match_ot_nb = (&old_threshold_active.
                   and &irr_tolerance_lower. <= irr_difference_ot_nb
                       <= &irr_tolerance_upper.);
    match_ot_ob = (&old_boarder_rule_active. and &old_threshold_active.
                   and &irr_tolerance_lower. <= irr_difference_ot_ob
                       <= &irr_tolerance_upper.);

    if match_nt_nb or match_ot_nb or match_ot_ob then do;
        if match_nt_nb then suppress_reason = 'NT_NB';
        else if match_ot_nb then suppress_reason = 'OT_NB';
        else suppress_reason = 'OT_OB';

        output suppressed_cases;
        delete;
    end;

    *-------------------------------------------------------------------------;
    * AGA flag, only on rows still material (AGA FR-05, TC-A16).              ;
    *-------------------------------------------------------------------------;

    js_change_aga_only = 'N';

    *-------------------------------------------------------------------------;
    * AGA FR-04: JS-driven, positive material difference.                     ;
    *   - IRR set before the AGA date, with a known date.                     ;
    *   - No MFTC top-up on NT/NB.                                            ;
    *   - Pre-AGA estimate within the materiality window.                     ;
    *-------------------------------------------------------------------------;

    if js_irr_sets_estimate
       and not mftc_top_up_applied_nt_nb
       and irr_difference_nt_nb > &irr_tolerance_upper.
       and not missing(irrchange_effective_date)
       and irrchange_effective_date < "&aga_effective_date."d
       and &irr_tolerance_lower. <= (estimated_js_irr_before_aga - incomerelatedrent)
           <= &irr_tolerance_upper. then js_change_aga_only = 'Y';

    IRR_Changes_Due_Solely_to_AGA = ifc(income_change_aga_only = 'Y'
                                        or js_change_aga_only = 'Y',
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
        aga_income_path = coalescec(income_change_aga_only, 'N');
        aga_js_path = js_change_aga_only;
        output suppressed_cases;
    end;

    *-------------------------------------------------------------------------;
    * Validation check kept for S2P layout continuity, always N.              ;
    *-------------------------------------------------------------------------;

    validation_check = 'N';

    output cases_for_output;
run;

*-----------------------------------------------------------------------------;
* MACRO LOG_SUPPRESSION_COUNTS                                                ;
*   - Logs rows suppressed this period, by reason.                            ;
*   - Threshold (FR-05) and AGA (SR-FR-01).                                   ;
*   - Also logs threshold rows matched only by old-threshold variants.        ;
*   - That figure is reconciled in the Threshold AC3 parallel run.            ;
*   - No parameters. Writes NOTE lines.                                       ;
*   - Sets global AGA_SUPPRESSED_COUNT, checked by LOG_ROW_COUNTS.            ;
*-----------------------------------------------------------------------------;

%macro log_suppression_counts();
    %local suppressed_count within_window_count nt_nb_count ot_nb_count ot_ob_count
        old_threshold_only_count;
    %global aga_suppressed_count;

    proc sql noprint;
        select count(*),
               coalesce(sum(suppress_reason ne 'AGA'), 0),
               coalesce(sum(suppress_reason = 'NT_NB'), 0),
               coalesce(sum(suppress_reason = 'OT_NB'), 0),
               coalesce(sum(suppress_reason = 'OT_OB'), 0),
               coalesce(sum(suppress_reason ne 'AGA' and match_nt_nb = 0), 0),
               coalesce(sum(suppress_reason = 'AGA'), 0)
            into :suppressed_count trimmed,
                 :within_window_count trimmed,
                 :nt_nb_count trimmed,
                 :ot_nb_count trimmed,
                 :ot_ob_count trimmed,
                 :old_threshold_only_count trimmed,
                 :aga_suppressed_count trimmed
            from suppressed_cases;
    quit;

    %put NOTE: [log_suppression_counts] &suppressed_count. row(s) suppressed for &report_period_end..;
    %put NOTE: [log_suppression_counts] Threshold (FR-05)=&within_window_count., by first match:;
    %put NOTE: [log_suppression_counts] NT_NB=&nt_nb_count. OT_NB=&ot_nb_count. OT_OB=&ot_ob_count..;
    %put NOTE: [log_suppression_counts] Threshold, old-threshold variant only;
    %put NOTE: [log_suppression_counts] (no NT/NB match): &old_threshold_only_count..;
    %put NOTE: [log_suppression_counts] AGA-only, held back from S2P: AGA=&aga_suppressed_count..;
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

data output_columns;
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
            when ('OT') if &old_threshold_active. then output;
            when ('OB') if &old_threshold_active. and &old_boarder_rule_active.
                then output;
            otherwise;
        end;
    run;
%mend filter_active_columns;

*-----------------------------------------------------------------------------;
* MACRO BUILD_COLUMN_LISTS                                                    ;
*   - Builds column and label lists in specification order.                   ;
*   - SPEC: active column specification dataset (required).                   ;
*   - COLUMNS_OUT: global macro variable for column names (required).         ;
*   - TITLES_OUT: global macro variable for LABEL text (required).            ;
*   - Both global macro variables must be declared before the call.           ;
*-----------------------------------------------------------------------------;

%macro build_column_lists(spec=, columns_out=, titles_out=);
    proc sql noprint;
        select var,
               cats(var, '="', label, '"')
            into :&columns_out. separated by ' ',
                 :&titles_out. separated by ' '
            from &spec.
            order by col_order;
    quit;
%mend build_column_lists;

%filter_active_columns(spec_in=output_columns, spec_out=active_output_columns);

*-----------------------------------------------------------------------------;
* SR-FR-01: column specification for the suppressed-records file.             ;
*   - Same rules as above, OB columns retire at the cutoff.                   ;
*   - All titles are new, so every one must pass.                             ;
*   - Keep each record on its own line, terminator alone.                     ;
*-----------------------------------------------------------------------------;

data suppressed_file_columns;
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

%filter_active_columns(spec_in=suppressed_file_columns,
    spec_out=active_suppressed_file_columns);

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

data invalid_s2p_titles (keep=var label is_new);
    set active_output_columns active_suppressed_file_columns;

    if length(label) >= &max_s2p_label_length.
       or prxmatch('/[^A-Za-z0-9 _]/', strip(label));
run;

%global invalid_new_title_count invalid_existing_title_count;

proc sql noprint;
    select coalesce(sum(is_new = 1), 0),
           coalesce(sum(is_new ne 1), 0)
        into :invalid_new_title_count trimmed,
             :invalid_existing_title_count trimmed
        from invalid_s2p_titles;
quit;

*-----------------------------------------------------------------------------;
* MACRO LOG_S2P_TITLE_CHECK                                                   ;
*   - Logs the S2P naming check (Threshold FR-09).                            ;
*   - An ERROR for each new title that breaks the rule.                       ;
*   - One WARNING DQ summary for existing titles that do.                     ;
*   - Up to 20 NOTE lines listing those existing titles.                      ;
*   - No parameters. Does not stop the run.                                   ;
*-----------------------------------------------------------------------------;

%macro log_s2p_title_check();
    %if &invalid_existing_title_count. > 0 %then %do;
        %put WARNING: DQ - &invalid_existing_title_count. existing S2P titles break FR-09 (accepted).;

        %if &invalid_existing_title_count. > 20 %then
            %put NOTE: [log_s2p_title_check] First 20 of &invalid_existing_title_count. titles listed.;
    %end;

    data _null_;
        set invalid_s2p_titles;

        if is_new = 1 then
            put 'ERROR: New column breaches the S2P naming standard: ' var= label=;
        else do;
            existing_title_count + 1;

            if existing_title_count <= 20 then
                put 'NOTE: S2P naming (existing title, unchanged): ' var= label=;
        end;
    run;
%mend log_s2p_title_check;

%log_s2p_title_check();

*-----------------------------------------------------------------------------;
* MACRO STOP_ON_INVALID_NEW_TITLES                                            ;
*   - Stops the run when a new title breaks FR-09.                            ;
*   - Runs before any output is written.                                      ;
*   - No parameters. Reads INVALID_NEW_TITLE_COUNT.                           ;
*-----------------------------------------------------------------------------;

%macro stop_on_invalid_new_titles();
    %if &invalid_new_title_count. > 0 %then %do;
        %put ERROR: [stop_on_invalid_new_titles] &invalid_new_title_count. new column title(s) breach FR-09.;
        %put ERROR: [stop_on_invalid_new_titles] Stopping before any output is written.;
        %abort cancel;
    %end;
%mend stop_on_invalid_new_titles;

%stop_on_invalid_new_titles();

*-----------------------------------------------------------------------------;
* Column and label lists, in specification order.                             ;
*-----------------------------------------------------------------------------;

%global output_column_list output_title_list suppressed_column_list
    suppressed_title_list;

%build_column_lists(spec=active_output_columns,
                    columns_out=output_column_list,
                    titles_out=output_title_list);

%put NOTE: Active output columns=&output_column_list.;

%build_column_lists(spec=active_suppressed_file_columns,
                    columns_out=suppressed_column_list,
                    titles_out=suppressed_title_list);

%put NOTE: Suppressed-records file columns=&suppressed_column_list.;

*-----------------------------------------------------------------------------;
* Final extract and S2P feed in one pass.                                     ;
*   - RETAIN before SET fixes the column order to the spec.                   ;
*   - Y and N rows both go to history (AGA FR-05).                            ;
*   - AGA-only rows held from S2P unless AGA_ROWS_TO_S2P is Y (D4).           ;
*   - STHP_TRANSFORM stages S2P as STHPSTAG.D, name, 6-digit date.            ;
*   - For example DHSG_TEN_INCOME_CHG_S2P261026 for 26OCT2026.                ;
*   - SAS names are at most 32 characters.                                    ;
*   - Dataset name at most 25 characters, staged total 29.                    ;
*   - RENAME maps internal names to the frozen S2P names (ADR 0001).          ;
*-----------------------------------------------------------------------------;

data hsg_tenancy_income_change (keep=&output_column_list.)
     hsg_ten_income_chg_s2p (keep=&output_column_list.);
    retain &output_column_list.;
    set cases_for_output (rename=(estimated_irr_nt_nb=irr_calculated_new
                                   estimated_irr_ot_nb=irr_calculated_ot_nb
                                   estimated_irr_ot_ob=irr_calculated
                                   irr_difference_nt_nb=irr_difference_new
                                   irr_difference_ot_ob=irr_difference
                                   household_income_new_boarder=all_income_new
                                   household_income_old_boarder=all_income
                                   benefit_net_paid=paidn
                                   swiftt_earnings=incomeg_NOW_ERN
                                   cirp_weekly_payment=cirp
                                   ccs_net_income=ccs_income
                                   cms_wages_salary=wagesorsalary_summed
                                   swiftt_acc=incomeg_NOW_ACC
                                   swiftt_superannuation=incomeg_NOW_SUP
                                   swiftt_overseas_pension=incomeg_NOW_OPE
                                   swiftt_other_income=incomeg_NOW_OTH
                                   swiftt_rental_income=INCOMEG_NOW_RENPOR
                                   swiftt_board_rent=b_r_income
                                   swiftt_board_rent_62_or_missing=b_r_income_62_2
                                   cms_other_income=Otherincome_summed
                                   cms_asset_value=assetsvalue_summed
                                   cms_asset_weekly_income=weeklyincome_summed
                                   swiftt_ftc_paid=ftcpaid
                                   ftc_received=ftc_income
                                   cms_board=all_board_income
                                   cms_board_62_without_top_two=sum_board_income_62
                                   cms_board_rent=sum_board_rent
                                   cms_board_rent_62_percent=sum_board_rent_62
                                   assessed_asset_income=asset_income
                                   swiftt_cash_assets=incomeg_NOW_ASSET
                                   swiftt_interest=incomeg_NOW_INT
                                   swiftt_dividends=incomeg_NOW_DIV
                                   sals_student_allowance=sals_allowance
                                   ftc_portion=irr_ftc
                                   js_irr_new_boarder=irr_js_rate_new
                                   js_irr_old_boarder=irr_js_rate
                                   household_income_irr_nt_nb=irr_income_new
                                   household_income_irr_ot_nb=irr_income_ot_nb
                                   household_income_irr_ot_ob=irr_income
                                   swiftt_child_support_regular=incomeg_NOW_CSREG
                                   swiftt_child_support_private=incomeg_NOW_CSPRIV
                                   swiftt_child_support_partner=incomeg_NOW_CSPART
                                   validation_check=check));
    format period_ending_date date9.;
    label &output_title_list.;

    output hsg_tenancy_income_change;

    if IRR_Changes_Due_Solely_to_AGA ne 'Y'
       or "%upcase(&aga_rows_to_s2p.)" = 'Y' then output hsg_ten_income_chg_s2p;
run;

*-----------------------------------------------------------------------------;
* SR-FR-01: suppressed-records file.                                          ;
*   - Every row suppressed this period, with its reason.                      ;
*   - Column order and titles from SUPPRESSED_FILE_COLUMNS.                   ;
*   - RENAME maps internal names to the frozen file names (ADR 0001).         ;
*-----------------------------------------------------------------------------;

data hsg_irr_suppressed (keep=&suppressed_column_list.);
    retain &suppressed_column_list.;
    set suppressed_cases (rename=(estimated_irr_nt_nb=irr_calculated_new
                                   estimated_irr_ot_nb=irr_calculated_ot_nb
                                   estimated_irr_ot_ob=irr_calculated
                                   irr_difference_nt_nb=irr_difference_new
                                   irr_difference_ot_ob=irr_difference));
    format period_ending_date irrchange_effective_date date9.;
    label &suppressed_title_list.;
run;

*-----------------------------------------------------------------------------;
* MACRO LOG_ROW_COUNTS                                                        ;
*   - Logs rows to HSGDAY, to S2P and held as AGA-only.                       ;
*   - Checks held-back rows against the suppressed-records file.              ;
*   - No parameters. Reads AGA_SUPPRESSED_COUNT from LOG_SUPPRESSION_COUNTS.  ;
*   - WARNING when the two counts differ (SR-FR-01).                          ;
*   - Row counts come from table metadata, not a data read.                   ;
*-----------------------------------------------------------------------------;

%macro log_row_counts();
    %local history_row_count s2p_row_count held_back_row_count dsid rc;

    %let dsid = %sysfunc(open(hsg_tenancy_income_change));
    %let history_row_count = %sysfunc(attrn(&dsid., nlobs));
    %let rc = %sysfunc(close(&dsid.));

    %let dsid = %sysfunc(open(hsg_ten_income_chg_s2p));
    %let s2p_row_count = %sysfunc(attrn(&dsid., nlobs));
    %let rc = %sysfunc(close(&dsid.));

    %let held_back_row_count = %eval(&history_row_count. - &s2p_row_count.);

    %put NOTE: [log_row_counts] Rows to HSGDAY=&history_row_count., rows to S2P=&s2p_row_count.,;
    %put NOTE: [log_row_counts] held back as AGA-only=&held_back_row_count..;

    %if &held_back_row_count. ne &aga_suppressed_count. %then %do;
        %put WARNING: [log_row_counts] &held_back_row_count. row(s) held back from S2P but &aga_suppressed_count.;
        %put WARNING: [log_row_counts] AGA row(s) in the suppressed-records file - investigate.;
    %end;
%mend log_row_counts;

%log_row_counts();

*-----------------------------------------------------------------------------;
* MACRO UPDATE_DAILY_HISTORY                                                  ;
*   - Daily snapshot history, replacing the current period for reruns.        ;
*   - LIBNAME: library of the history table (positional, required).           ;
*   - TABLE_NAME: WORK table and history table name (required).               ;
*   - Creates the history table on the first run.                             ;
*-----------------------------------------------------------------------------;

%macro update_daily_history(libname, table_name);
    %if %sysfunc(exist(&libname..&table_name.)) %then %do;
        data &libname..&table_name.;
            set &libname..&table_name.
                (where=(period_ending_date ne "&report_period_end."d))
                &table_name.;
        run;
    %end;
    %else %do;
        %put NOTE: Data set &libname..&table_name. does not exist. Creating it for 1st time;

        data &libname..&table_name.;
            set &table_name.;
        run;
    %end;
%mend update_daily_history;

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
        %put ERROR: [check_job_status] email are NOT updated for &report_period_end..;
        %abort cancel;
    %end;

    %put NOTE: [check_job_status] &=syscc. - writing history and sending the S2P file.;
%mend check_job_status;

%check_job_status();

%update_daily_history(hsgday, hsg_tenancy_income_change);

*-----------------------------------------------------------------------------;
* Email the S2P extract to the S2P inbox.                                     ;
*-----------------------------------------------------------------------------;

%sthp_transform(input_table=hsg_ten_income_chg_s2p,
                extract_date=&report_period_end.,
                subject_header=Housing IRR Income Report,
                primary_email_address=&emstp_prim.,
                additional_recipients=&emstp_add.,
                csv_filename=&out_file_name.,
                from=&emstp_from.,
                replyto=&emstp_from.,
                body=Report for &report_period_end.,
                body_nodata=No data for &report_period_end.);

*-----------------------------------------------------------------------------;
* MACRO SEND_SUPPRESSED_FILE                                                  ;
*   - Emails the suppressed-records file to its own mailbox.                  ;
*   - Never to the S2P task inbox (SR-FR-01).                                 ;
*   - No parameters. Reads the SUPP_ settings and EMSTP_PRIM.                 ;
*   - Also reads EMSTP_FROM and REPORT_PERIOD_END.                            ;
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
        %put WARNING: [send_suppressed_file] Suppressed-records file NOT sent for &report_period_end..;
    %end;
    %else %if %qupcase(%superq(supp_emstp_prim))
              = %qupcase(%superq(emstp_prim)) %then %do;
        %*--------------------------------------------------------------------;
        %* S2P raises a task for every task inbox row.                        ;
        %*   - So the file must never go there (SR-D1).                       ;
        %*--------------------------------------------------------------------;

        %put WARNING: [send_suppressed_file] supp_emstp_prim is the S2P task mailbox.;
        %put WARNING: [send_suppressed_file] Suppressed-records file NOT sent for &report_period_end..;
    %end;
    %else %if &syscc. > 4 %then %do;
        %put ERROR: [send_suppressed_file] A step failed (&=syscc.).;
        %put ERROR: [send_suppressed_file] Suppressed-records file NOT sent for &report_period_end..;
    %end;
    %else %do;
        %sthp_transform(input_table=hsg_irr_suppressed,
                        extract_date=&report_period_end.,
                        subject_header=Housing IRR Suppressed Records,
                        primary_email_address=&supp_emstp_prim.,
                        additional_recipients=&supp_emstp_add.,
                        csv_filename=&supp_out_file_name.,
                        from=&emstp_from.,
                        replyto=&emstp_from.,
                        body=Suppressed records for &report_period_end.,
                        body_nodata=No suppressed records for &report_period_end.);

        %put NOTE: [send_suppressed_file] Suppressed-records file sent for &report_period_end..;
    %end;
%mend send_suppressed_file;

%send_suppressed_file();

************************************************************************************;
**** END OF JOB                                                                 ****;
************************************************************************************;

%put NOTE: Job completed with &=syscc.;
