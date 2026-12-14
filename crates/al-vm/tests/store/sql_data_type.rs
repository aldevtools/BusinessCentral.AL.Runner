//! A Code field stored as an integer (`SQLDataType = Integer`) and a BigInteger field stored as the row version
//! (`SQLTimestamp = true`): corpus:"LT X Table Props Tests"/SQLDataType_Code_ReadRowsAndKeys, corpus:"LT X Table Props Tests"/SQLDataType_Code_GetRowWithNine, corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToZeroErrors, corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToLeadingZeroErrors, corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToText, corpus:"LT X Table Props Tests"/SQLTimestamp_BigIntegerField_ReadsRowVersion.

use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69992 "SDT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; AsInteger; Code[20]) { SQLDataType = Integer; }
        field(3; AsVarchar; Code[20]) { SQLDataType = Varchar; }
        field(4; AsBigInteger; Code[20]) { SQLDataType = BigInteger; }
        field(5; Stamp; BigInteger) { SQLTimestamp = true; }
        field(6; Note; Text[20]) { }
    }
    keys { key(PK; Id) { } key(K1; AsInteger) { } key(K2; AsVarchar) { } key(K3; AsBigInteger) { } }
}
codeunit 69993 C
{
    local procedure Seed()
    var Row: Record "SDT Row";
    begin
        Row.Init(); Row.Id := 1; Row.AsInteger := '10'; Row.AsVarchar := '10'; Row.AsBigInteger := '10'; Row.Insert();
        Row.Init(); Row.Id := 2; Row.AsInteger := '9'; Row.AsVarchar := '9'; Row.AsBigInteger := '9'; Row.Insert();
        Row.Init(); Row.Id := 3; Row.AsVarchar := 'ABC'; Row.Insert();
    end;

    procedure Order(): Text
    var Row: Record "SDT Row"; s: Text;
    begin
        Seed();
        Row.SetCurrentKey(AsInteger);
        Row.FindFirst(); s := Format(Row.Id);
        Row.FindLast(); s += Format(Row.Id);
        if Row.FindSet() then repeat s += ',' + Format(Row.Id); until Row.Next() = 0;
        Row.SetCurrentKey(AsVarchar);
        Row.FindFirst(); s += '|' + Format(Row.Id);
        Row.FindLast(); s += Format(Row.Id);
        exit(s);
    end;

    procedure ModifyTo(Value: Code[20])
    var Row: Record "SDT Row";
    begin
        Seed();
        Row.Get(1);
        Row.AsInteger := Value;
        Row.Modify();
    end;

    procedure InsertText()
    var Row: Record "SDT Row";
    begin
        Row.Init(); Row.Id := 7; Row.AsInteger := 'ABC'; Row.Insert();
    end;

    procedure RangeFilter(): Integer
    var Row: Record "SDT Row";
    begin
        Seed();
        Row.SetRange(AsInteger, '9', '10');
        exit(Row.Count());
    end;

    procedure EqualFilter(): Integer
    var Row: Record "SDT Row";
    begin
        Seed();
        Row.SetRange(AsInteger, '9');
        exit(Row.Count());
    end;

    procedure BigIntegerOrder(): Integer
    var Row: Record "SDT Row";
    begin
        Seed();
        Row.SetCurrentKey(AsBigInteger);
        Row.FindFirst();
        exit(Row.Id);
    end;

    procedure Stamp(): Text
    var Row: Record "SDT Row"; First: BigInteger; Second: BigInteger;
    begin
        Row.Init(); Row.Id := 1; Row.Insert();
        Row.Get(1);
        First := Row.Stamp;
        Row.Note := 'x';
        Row.Modify();
        Row.Get(1);
        Second := Row.Stamp;
        Row.Stamp := 5;
        Row.Modify();
        Row.Get(1);
        exit(Format(First > 0) + Format(Second > First) + Format(Row.Stamp <> 5));
    end;

    procedure TempStamp(): Text
    var Temp: Record "SDT Row" temporary; s: Text;
    begin
        Temp.Init(); Temp.Id := 1; Temp.Insert();
        s := Format(Temp.Stamp) + Format(Temp.SystemRowVersion);
        Temp.Note := 'b'; Temp.Modify();
        s += Format(Temp.Stamp) + Format(Temp.SystemRowVersion);
        Temp.Rename(3); Temp.Get(3);
        s += Format(Temp.Stamp) + Format(Temp.SystemRowVersion);
        Temp.Stamp := 7; Temp.Modify(); Temp.Get(3);
        s += '|' + Format(Temp.Stamp);
        exit(s);
    end;

    procedure TempCopyOfDbRow(): Text
    var Db: Record "SDT Row"; Temp: Record "SDT Row" temporary; Temp2: Record "SDT Row" temporary; V: BigInteger;
    begin
        Db.Init(); Db.Id := 1; Db.Insert(); Db.Get(1);
        V := Db.SystemRowVersion;
        Temp := Db; Temp.Insert(); Temp.Note := 'c'; Temp.Modify(); Temp.Get(1);
        Temp2.Copy(Temp, true); Temp2.Get(1); Temp2.Init(); Temp2.Id := 2; Temp2.Insert();
        exit(Format((Temp.Stamp = V) and (Temp.SystemRowVersion = V)) + Format((Temp2.Stamp = V) and (Temp2.SystemRowVersion = V)));
    end;
}
"#;

fn run(routine: &str) -> Result<al_builtins::value::Value, Signal> {
    al_testkit::run_in(SRC, "C", routine)
}

// corpus:"LT X Table Props Tests"/SQLDataType_Code_ReadRowsAndKeys: by the integer key the empty value comes first and 9 before 10; by the Varchar key text order.
#[test]
fn an_integer_code_key_sorts_by_number() {
    assert_eq!(text(run("Order")), "31,3,2,1|13");
}

// corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToZeroErrors ('0'), corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToLeadingZeroErrors ('007'), corpus:"LT X Table Props Tests"/SQLDataType_Code_ModifyToText ('ABC').
#[test]
fn modify_to_a_value_that_is_no_integer_fails() {
    let head = "The SDT Row table contains a value that is not valid in an integer Code field:\\\\Id='1'\\Error code: ";
    for (value, number, code) in [
        ("0", "22928070", "NDBCS:BadCSideCodeData"),
        ("007", "22928070", "NDBCS:BadCSideCodeData"),
        ("ABC", "22928072", "NDBCS:BadSqlIntCodeData"),
    ] {
        match al_testkit::run_with(
            SRC,
            "C",
            "ModifyTo",
            vec![al_builtins::value::Value::Code(value.into())],
        ) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.message, format!("{head}{number}"), "{value}");
                assert_eq!(e.code.as_str(), code, "{value}");
            }
            other => panic!("{value}: {other:?}"),
        }
    }
}

// corpus:"LT Y82 Insert Tests" SecFInt_Insert_Abc: an Insert of such a value fails like a Modify. A range filter compares numbers (corpus:"LT Y82 Pk Tests"
// PkInt_NumericOrder `range 2..10`), and a BigInteger Code key sorts by number (corpus:"LT Y82 Sec Tests" SecFBig_NumericOrder).
#[test]
fn an_integer_code_field_filters_and_sorts_by_number() {
    let e = al_testkit::error_message(run("InsertText"));
    assert_eq!(
        e,
        "The SDT Row table contains a value that is not valid in an integer Code field:\\\\Id='7'\\Error code: 22928072"
    );
    // The row with the empty value (the number 0) is outside the range 9..10.
    assert_eq!(al_testkit::int(run("RangeFilter")), 2);
    assert_eq!(al_testkit::int(run("EqualFilter")), 1);
    assert_eq!(al_testkit::int(run("BigIntegerOrder")), 3);
}

// corpus:"LT X Table Props Tests"/SQLTimestamp_BigIntegerField_ReadsRowVersion.
#[test]
fn an_sql_timestamp_field_reads_the_row_version() {
    assert_eq!(text(run("Stamp")), "YesYesYes");
}

// corpus:"LT QR Temp Timestamp"/QR_Temp_InsertModifyGet (stays 0 through Insert, Modify, Rename and Get), corpus:"LT QR Temp Timestamp"/QR_Temp_AssignStamp (an assigned
// value is kept).
#[test]
fn a_temporary_record_never_stamps_its_sql_timestamp_field() {
    assert_eq!(text(run("TempStamp")), "000000|7");
}

// corpus:"LT QR Temp Timestamp"/QR_Temp_CopyOfDatabaseRow (a copy of a database row keeps its values), corpus:"LT QR Temp Timestamp"/QR_Temp_ModifyAllStamp (Init of the shared copy keeps them).
#[test]
fn a_temporary_copy_of_a_database_row_keeps_its_stamps() {
    assert_eq!(text(run("TempCopyOfDbRow")), "YesYes");
}
