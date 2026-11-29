//! The decimals a Decimal shows where its scale is seen, the report XML dataset (al-vm `reports.rs`). The one owner of
//! that rule: the dataset writes what [`shown`] gives (al-runner issues 7440 and 7958). The value keeps its zeros (`Round` in
//! `mathfns.rs` keeps those of its precision), since a calculation sees those of one too.
//!
//! A Decimal shows the decimals it holds, zeros included, except zero, one and minus one, which show none. Pinned for one and
//! minus one in every column source shape (corpus:"RPT DecCol Tests"/Dataset_Decimal_StoredField_RoundOf1, corpus:"RPT DecCol Tests"/Dataset_Decimal_NeverStored_GlobalRecordFields, corpus:"RPT DecCol Tests"/Dataset_Decimal_NeverStored_GlobalVariables, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_VariableTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ArrayElement, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_UnaryMinus, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_Parentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ProcedureCallWithParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ProcedureCallWithoutParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_CodeunitMethodWithoutParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_RecordReadByGet_Field, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_RecordReadByGet_FieldTimesTwo, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TriggerAssignedField, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TriggerAssignedFieldTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_FlowFieldAfterCalcFields, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_FlowFieldAfterCalcFieldsTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TemporaryDataItem)
//! and for the scale of a calculation (corpus:"Probe Col SaveAs"/SaveAs_Xml_ColumnsOfEveryType_ExactText `18.5185170`);
//! zero and the zeros of any other value by corpus:"RPT DecRound Source Tests" and
//! corpus:"RPT DecRound Tests".
//!
//! The decimals a Decimal shows where its scale is seen (zero, one and minus one none); the report
//! dataset writes it and Round marks by it.

use rust_decimal::Decimal;

/// `d` with the decimals it shows: zero, one and minus one without decimals, every other value as it is.
pub fn shown(d: Decimal) -> Decimal {
    if d.is_zero() || d.abs() == Decimal::ONE {
        d.normalize()
    } else {
        d
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::str::FromStr;

    fn d(s: &str) -> Decimal {
        Decimal::from_str(s).unwrap()
    }

    #[test]
    fn zero_one_and_minus_one_show_no_decimals_every_other_value_its_own() {
        for (v, want) in [
            ("1.00000", "1"),
            ("-1.00", "-1"),
            ("0.00", "0"),
            ("3.00", "3.00"),
            ("2.50", "2.50"),
            ("2.5000", "2.5000"),
            ("1.23457", "1.23457"),
        ] {
            assert_eq!(shown(d(v)).to_string(), want, "{v}");
        }
    }
}
