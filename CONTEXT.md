# Housing IRR Income Report

Estimates the Income Related Rent of housing tenancy and waitlist cases from their current income, so that cases whose rent may need to change can be reviewed.

## Language

**IRR (Income Related Rent)**:
The rent a household is charged based on its income.
_Avoid_: Rent, IRRS

**Estimated IRR**:
The IRR this report works out from the income currently known for a household.
_Avoid_: Calculated IRR

**AGA (Annual General Adjustment)**:
The yearly adjustment to rates and thresholds that takes effect on 1 April.

**Active AGA date**:
The most recent 1 April on or before the reporting date. It rolls forward every year.
_Avoid_: AGA effective date

**New threshold**:
The income threshold in force on or after the active AGA date.
_Avoid_: Current threshold

**Old threshold**:
The income threshold in force immediately before the active AGA date.
_Avoid_: Previous threshold, pre-AGA threshold

**Old boarder rule**:
The way board was assessed before the rule changed, using evidence held in CMS.

**New boarder rule**:
The way board and rent are assessed since the rule changed, using the SWIFTT TENTI record. CMS evidence is used only when TENTI holds no board or rent for the case.

**Boarder rule change date**:
2 March 2026, when the new boarder rule took effect. Both rules are reported until the old boarder rule end date.
_Avoid_: Cutoff

**Old boarder rule end date**:
2 March 2027, from which the report no longer uses the old boarder rule.
_Avoid_: Cutoff

**Assessed board and rent**:
The board and rent amount the new boarder rule uses for a case, whichever system it came from.

**NT/NB, OT/NB, OT/OB**:
The three versions of an estimated IRR: new threshold with new boarder rule, old threshold with new boarder rule, and old threshold with old boarder rule.
