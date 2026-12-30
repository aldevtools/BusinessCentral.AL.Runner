//! The order of the rows after SetCurrentKey on a FlowField whose value depends on the row: by the FlowField's value, ties
//! by the primary key, `SetAscending(FlowField, false)` reversing the FlowField only (record/keys-sorting/
//! corpus:"LT Y43 SA FlowField Tests", corpus PR 966; corpus:"LT P166 Key Flow Order"/TryLoop, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_Descending, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowFieldThenPrimaryKey_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_PrimaryKeyOrderForComparison for a count FlowField).

use al_testkit::text;

const SRC: &str = r#"
table 69960 "FK Line"
{
    fields { field(1; Id; Integer) { } field(2; DocType; Option) { OptionMembers = Quote,Order; } field(3; DocNo; Code[20]) { } field(4; Amount; Decimal) { } field(5; Name; Text[30]) { } field(6; At; DateTime) { } }
    keys { key(PK; Id) { } }
}
table 69961 "FK Header"
{
    fields
    {
        field(1; DocType; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[20]) { }
        field(3; PostDate; Date) { }
        field(4; Amount; Decimal) { FieldClass = FlowField; CalcFormula = sum("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(5; Lines; Integer) { FieldClass = FlowField; CalcFormula = count("FK Line" where(DocType = field(DocType), DocNo = field("No."))); }
        field(6; Any; Boolean) { FieldClass = FlowField; CalcFormula = exist("FK Line" where(DocType = field(DocType), DocNo = field("No."))); }
        field(7; FirstAmount; Decimal) { FieldClass = FlowField; CalcFormula = lookup("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(8; FirstName; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("FK Line".Name where(DocType = field(DocType), DocNo = field("No."))); }
        field(9; FirstId; Integer) { FieldClass = FlowField; CalcFormula = lookup("FK Line".Id where(DocType = field(DocType), DocNo = field("No."))); }
        field(10; Top; Decimal) { FieldClass = FlowField; CalcFormula = max("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(11; Low; Decimal) { FieldClass = FlowField; CalcFormula = min("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(12; Mean; Decimal) { FieldClass = FlowField; CalcFormula = average("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(13; NegFirst; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("FK Line".Amount where(DocType = field(DocType), DocNo = field("No."))); }
        field(14; FirstDocNo; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("FK Line".DocNo where(DocType = field(DocType), DocNo = field("No."))); }
        field(15; Link; Code[20]) { }
        field(16; ByLink; Integer) { FieldClass = FlowField; CalcFormula = lookup("FK Line".Id where(DocNo = field(Link))); }
        field(17; FirstAt; DateTime) { FieldClass = FlowField; CalcFormula = lookup("FK Line".At where(DocType = field(DocType), DocNo = field("No."))); }
    }
    keys { key(PK; DocType, "No.") { } }
    trigger OnModify()
    begin
        if PostDate = 20000101D then
            Delete();
        if PostDate = 20000102D then
            Reset();
        if PostDate = 20000103D then
            DeleteAll();
    end;
}
codeunit 69962 "FK Probe"
{
    local procedure H(DocType: Option Quote,"Order"; No: Code[20]; D: Date)
    var R: Record "FK Header";
    begin
        R.DocType := DocType; R."No." := No; R.PostDate := D; R.Insert();
    end;

    local procedure L(Id: Integer; DocType: Option Quote,"Order"; No: Code[20]; A: Decimal)
    var R: Record "FK Line";
    begin
        R.Id := Id; R.DocType := DocType; R.DocNo := No; R.Amount := A; R.Insert();
    end;

    local procedure Seed()
    var T: Option Quote,"Order";
    begin
        H(T::Order, 'H4', 20240115D); H(T::Order, 'H2', 20240115D); H(T::Quote, 'Q1', 20240115D); H(T::Order, 'H5', 20240115D);
        H(T::Order, 'H1', 20240115D); H(T::Order, 'H6', 20240115D - 400); H(T::Order, 'H3', 20240115D);
        L(7, T::Order, 'H4', 30); L(3, T::Order, 'H1', 20); L(5, T::Order, 'H2', 50); L(1, T::Order, 'H1', 10);
        L(2, T::Order, 'H5', -5); L(4, T::Order, 'H6', 7); L(6, T::Quote, 'Q1', 100);
    end;

    local procedure Filter(var R: Record "FK Header")
    begin
        R.SetRange(DocType, R.DocType::Order);
        R.SetFilter(PostDate, '>=%1&<=%2', 20240115D - 30, 20240115D);
    end;

    local procedure Walk(var R: Record "FK Header"): Text
    var T: Text;
    begin
        if R.FindSet() then
            repeat
                T += R."No." + ':' + Format(R.Amount) + ' ';
            until R.Next() = 0;
        exit(T);
    end;

    procedure Descending(): Text
    var R: Record "FK Header"; T: Text;
    begin
        Seed();
        Filter(R);
        R.SetCurrentKey(Amount);
        R.SetAscending(Amount, false);
        T := Format(R.Count()) + '|';
        R.FindFirst();
        T += R."No." + ':' + Format(R.Amount) + '|';
        T += Walk(R) + '|' + Format(R.GetAscending(Amount)) + Format(R.Ascending()) + R.CurrentKey() + '|';
        R.FindLast();
        T += R."No.";
        while R.Next(-1) <> 0 do
            T += ' ' + R."No.";
        R.SetAscending(Amount, true);
        T += '|' + Walk(R);
        R.SetAscending(Amount, false);
        R.Ascending(true);
        T += '|' + Format(R.GetAscending(Amount)) + ' ' + Walk(R);
        exit(T);
    end;

    procedure ThenPrimaryKey(): Text
    var R: Record "FK Header";
    begin
        Seed();
        Filter(R);
        R.SetCurrentKey(Amount, "No.");
        R.SetAscending(Amount, false);
        exit(Walk(R) + Format(R.GetAscending("No.")));
    end;

    procedure CountKey(): Text
    var R: Record "FK Header"; T: Text;
    begin
        Seed();
        Filter(R);
        R.SetCurrentKey(Lines);
        R.SetRange("No.", 'H1', 'H2');
        if R.FindSet() then
            repeat
                T += R."No." + ':' + Format(R.Lines) + ' ';
            until R.Next() = 0;
        exit(T);
    end;

    // Find('-') and Find('+') are FindFirst and FindLast; Find('=') is refused.
    procedure FindForms(): Text
    var R: Record "FK Header"; T: Text;
    begin
        Seed();
        Filter(R);
        R.SetCurrentKey(Amount);
        R.Ascending(false);
        if R.Find('-') then
            repeat
                T += R."No." + ' ';
            until R.Next() = 0;
        R.Find('+');
        exit(T + R."No.");
    end;

    procedure FindEqual(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(Amount);
        exit(R.Find('='));
    end;

    // An exist is pinned (record/keys-sorting/PwFlowFieldKeyRule.al:172: false before true, ties by primary key).
    procedure ExistKey(): Text
    var R: Record "FK Header"; T: Text;
    begin
        Seed();
        Filter(R);
        R.SetCurrentKey(Any);
        if R.FindSet() then
            repeat
                T += R."No." + ':' + Format(R.Any) + ' ';
            until R.Next() = 0;
        exit(T);
    end;

    local procedure Codes(var R: Record "FK Header"): Text
    var T: Text;
    begin
        if R.FindSet() then
            repeat
                T += R."No." + ' ';
            until R.Next() = 0;
        exit(T);
    end;

    // A lookup of a Decimal or a Text field, a min, a max and an average order by their value (record/flowfields/
    // FfmOperations.al:930-1092). H1 holds 10 and 20, H2 50, H4 30, H5 -5, H3 nothing.
    procedure OtherKinds(): Text
    var R: Record "FK Header"; L: Record "FK Line"; T: Text;
    begin
        Seed();
        L.Get(1); L.Name := 'delta'; L.Modify();
        L.Get(5); L.Name := 'alpha'; L.Modify();
        L.Get(7); L.Name := 'echo'; L.Modify();
        Filter(R);
        R.SetCurrentKey(FirstAmount);
        T := Codes(R) + '|';
        R.SetCurrentKey(FirstName);
        T += Codes(R) + '|';
        R.SetCurrentKey(Top);
        T += Codes(R) + '|';
        R.SetCurrentKey(Low);
        T += Codes(R) + '|';
        R.SetCurrentKey(Mean, PostDate);
        R.Ascending(false);
        exit(T + R.CurrentKey() + ':' + Codes(R));
    end;

    // A lookup of an Integer field orders by its value (record/keys-sorting/KeyLookupFlowFieldFirst.al:220-232).
    procedure IntegerLookupKey(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(FirstId);
        exit(R.FindFirst());
    end;

    // A lookup of a Code field whose values sort alike as a Code key and as plain text
    // (assumption `flowfield-lookup-key-order`).
    procedure CodeLookupKey(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(FirstDocNo);
        exit(R.FindFirst());
    end;

    // 'A_1' is before 'AB' as a Code key and after it as plain text.
    procedure PunctuatedCodeLookupKey(): Text
    var R: Record "FK Header"; T: Option Quote,"Order";
    begin
        Seed();
        H(T::Order, 'A_1', 20240115D); H(T::Order, 'AB', 20240115D);
        L(8, T::Order, 'A_1', 1); L(9, T::Order, 'AB', 1);
        R.SetCurrentKey(FirstDocNo);
        exit(Walk(R));
    end;

    // A range on a Code lookup: its bounds select rows as BC does only for some values (issue 12244).
    procedure RangeOnACodeLookup(): Boolean
    var R: Record "FK Header"; T: Option Quote,"Order";
    begin
        Seed();
        H(T::Order, 'Ä1', 20240115D);
        L(8, T::Order, 'Ä1', 1);
        R.SetCurrentKey(FirstDocNo);
        R.SetFilter(FirstDocNo, 'H1..H3');
        exit(R.FindFirst());
    end;

    procedure OneValueOfACodeLookup(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(FirstDocNo);
        R.SetRange(FirstDocNo, 'H1');
        exit(R.FindFirst());
    end;

    // A Modify under a lookup key runs, for a field a lookup reads too.
    procedure ModifyUnderALookupKey(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(ByLink);
        R.FindFirst();
        R.PostDate := 20240101D;
        exit(R.Modify());
    end;

    procedure ModifyOfALinkFieldInALoop(): Text
    begin
        exit(ModifyOfALinkField(true));
    end;

    procedure ModifyOfALinkFieldAfterFindFirst(): Text
    begin
        exit(ModifyOfALinkField(false));
    end;

    // Every row after a FindFirst, with a Modify of a field that no part of the walk reads; then one step back.
    procedure ModifyOfAnotherFieldInALoop() Rows: Text
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(ByLink);
        R.FindFirst();
        repeat
            Rows += R."No." + ' ';
            R.PostDate := 20240101D;
            R.Modify();
        until R.Next() = 0;
        R.Modify();
        exit(Rows + Format(R.Next(-1)) + ':' + R."No.");
    end;

    local procedure ModifyOfALinkField(InALoop: Boolean): Text
    var R: Record "FK Header"; Before: Text;
    begin
        Seed();
        R.SetCurrentKey(ByLink);
        if InALoop then
            R.FindSet()
        else
            R.FindFirst();
        Before := Format(R.ByLink);
        R.Link := 'H1';
        R.Modify();
        exit(Before + ' ' + Format(R.ByLink) + ' ' + Format(R.Next()) + ':' + R."No.");
    end;

    local procedure ModifyWithTrigger(var R: Record "FK Header"; Which: Date)
    begin
        Seed();
        R.SetCurrentKey(ByLink);
        R.FindFirst();
        R.PostDate := Which;
        R.Modify(true);
    end;

    procedure DeleteInOnModify()
    var R: Record "FK Header";
    begin
        ModifyWithTrigger(R, 20000101D);
    end;

    procedure ResetInOnModify(): Boolean
    var R: Record "FK Header";
    begin
        ModifyWithTrigger(R, 20000102D);
        exit(R.Delete());
    end;

    procedure DeleteAllInOnModify()
    var R: Record "FK Header";
    begin
        ModifyWithTrigger(R, 20000103D);
    end;

    // A signed lookup is refused when it is calculated.
    procedure ValidateTheDateTimeLookup(): Text
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(FirstAt);
        R.FindFirst();
        asserterror R.Validate(FirstAt, 0DT);
        exit(GetLastErrorCode());
    end;

    procedure ValidateTheDecimalLookup(): Text
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(FirstAmount);
        R.FindFirst();
        asserterror R.Validate(FirstAmount, 5);
        exit(GetLastErrorCode());
    end;

    procedure SignedLookupKey(): Boolean
    var R: Record "FK Header";
    begin
        Seed();
        R.SetCurrentKey(NegFirst);
        exit(R.FindFirst());
    end;
}
"#;

#[test]
fn set_ascending_false_on_a_sum_flowfield_key() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "Descending")),
        "5|H2:50|H2:50 H1:30 H4:30 H3:0 H5:-5 |NoNoAmount|H5 H3 H4 H1 H2|H5:-5 H3:0 H1:30 H4:30 H2:50 |Yes H5:-5 H3:0 H1:30 H4:30 H2:50 "
    );
}

#[test]
fn a_flowfield_key_then_the_primary_key() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "ThenPrimaryKey")),
        "H2:50 H1:30 H4:30 H3:0 H5:-5 Yes"
    );
}

#[test]
fn a_count_flowfield_key() {
    assert_eq!(text(al_testkit::run_in(SRC, "FK Probe", "CountKey")), "H2:1 H1:2 ");
}

#[test]
fn an_exist_flowfield_key() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "ExistKey")),
        "H3:No H1:Yes H2:Yes H4:Yes H5:Yes "
    );
}

#[test]
fn a_lookup_min_max_and_average_flowfield_key() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "OtherKinds")),
        "H5 H3 H1 H4 H2 |H3 H5 H2 H1 H4 |H5 H3 H1 H4 H2 |H5 H3 H1 H4 H2 |Mean,PostDate:H2 H4 H1 H3 H5 "
    );
}

#[test]
fn a_lookup_of_another_type_stays_refused() {
    // An Integer lookup is pinned since corpus:"REC LkKey Tests"/SetCurrentKey_IntegerLookupFirst_RowOrder (al-runner issue 7427).
    // A Code lookup is measured (corpus PR 2957).
    for routine in ["IntegerLookupKey", "CodeLookupKey"] {
        let r = al_testkit::run_in(SRC, "FK Probe", routine);
        assert!(
            matches!(r, Ok(al_builtins::value::Value::Boolean(true))),
            "{routine}: {r:?}"
        );
    }
    let r = al_testkit::run_in(SRC, "FK Probe", "SignedLookupKey");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn validate_of_the_lookup_in_the_key_raises_the_flowfield_error() {
    for routine in ["ValidateTheDateTimeLookup", "ValidateTheDecimalLookup"] {
        assert_eq!(
            text(al_testkit::run_in(SRC, "FK Probe", routine)),
            "FlowFieldValidation",
            "{routine}"
        );
    }
}

#[test]
fn a_code_lookup_key_takes_the_code_key_order() {
    // corpus PR 2964: a lookup value orders like a stored field.
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "PunctuatedCodeLookupKey")),
        "H3:0 A_1:0 AB:0 H1:0 H2:0 H4:0 H5:0 H6:0 Q1:0 "
    );
}

#[test]
fn a_range_on_a_code_lookup_is_refused_under_a_lookup_key() {
    let r = al_testkit::run_in(SRC, "FK Probe", "RangeOnACodeLookup");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
    let r = al_testkit::run_in(SRC, "FK Probe", "OneValueOfACodeLookup");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(true))), "{r:?}");
}

#[test]
fn find_minus_and_plus_on_a_flowfield_key() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "FindForms")),
        "H2 H4 H1 H3 H5 H5"
    );
    let r = al_testkit::run_in(SRC, "FK Probe", "FindEqual");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn a_modify_under_a_lookup_key_keeps_the_lookup_value_as_read() {
    let r = al_testkit::run_in(SRC, "FK Probe", "ModifyUnderALookupKey");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(true))), "{r:?}");
    // The lookup value stays as read, and Next goes from it.
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "ModifyOfALinkFieldInALoop")),
        "0 0 1:H1"
    );
}

#[test]
fn next_after_a_modify_that_can_move_the_row_refuses_outside_a_forward_loop() {
    let r = al_testkit::run_in(SRC, "FK Probe", "ModifyOfALinkFieldAfterFindFirst");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn a_modify_of_another_field_moves_no_row_of_a_lookup_key_walk() {
    // corpus PR 3024, "REC KPK Write Tests", write `Same`: also after the step that answered 0.
    assert_eq!(
        text(al_testkit::run_in(SRC, "FK Probe", "ModifyOfAnotherFieldInALoop")),
        "Q1 H1 H2 H3 H4 H5 H6 -1:H5"
    );
}

#[test]
fn a_call_by_a_trigger_inside_a_modify_on_a_lookup_key_meets_the_mark() {
    let r = al_testkit::run_in(SRC, "FK Probe", "DeleteInOnModify");
    assert!(
        r.is_err() && !matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
        "{r:?}"
    );
    let r = al_testkit::run_in(SRC, "FK Probe", "ResetInOnModify");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(true))), "{r:?}");
    let r = al_testkit::run_in(SRC, "FK Probe", "DeleteAllInOnModify");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

/// Code fields stored as numbers in the primary key, before a lookup and behind one.
const NUMBERED: &str = r#"
table 69963 "NK Setup"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Stamp; DateTime) { }
        field(3; AsVariant; Code[20]) { SqlDataType = Variant; }
        field(4; AsInteger; Code[20]) { SqlDataType = Integer; }
        field(5; Amount; Integer) { }
    }
    keys { key(PK; "Code") { } }
}
table 69964 "NK Line"
{
    fields
    {
        field(1; "No."; Code[20]) { SqlDataType = Variant; }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Num; Code[20]) { SqlDataType = Integer; }
        field(4; Due; DateTime) { FieldClass = FlowField; CalcFormula = lookup("NK Setup".Stamp where("Code" = field("Setup Code"))); }
        field(5; FromVariant; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NK Setup".AsVariant where("Code" = field("Setup Code"))); }
        field(6; FromInteger; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NK Setup".AsInteger where("Code" = field("Setup Code"))); }
        field(7; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("NK Setup".Amount where("Code" = field("Setup Code"))); }
        field(8; Known; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("NK Setup"."Code" where("Code" = field("Setup Code"))); }
        field(9; Nr; Integer) { FieldClass = FlowField; CalcFormula = lookup("NK Setup".Amount where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; "No.") { } }
}
codeunit 69965 "NK Probe"
{
    local procedure Seed(No1: Code[20]; No2: Code[20]; Num1: Code[20]; Num2: Code[20])
    var R: Record "NK Line";
    begin
        R."No." := No1; R.Num := Num1; R.Insert();
        R."No." := No2; R.Num := Num2; R.Insert();
    end;

    local procedure Walk(var R: Record "NK Line") T: Text
    begin
        if R.FindSet() then
            repeat
                T += R."No." + ' ';
            until R.Next() = 0;
    end;

    procedure VariantPrimaryKeyBehindALookup(): Text
    var R: Record "NK Line";
    begin
        Seed('10', '9', '1', '2');
        R.SetCurrentKey(Due);
        exit(Walk(R));
    end;

    procedure IntegerFieldBeforeALookup(): Text
    var R: Record "NK Line";
    begin
        Seed('A', 'B', '10', '9');
        R.SetCurrentKey(Num, Due);
        exit(Walk(R));
    end;

    procedure LookupOfAVariantCode(): Boolean
    var R: Record "NK Line";
    begin
        Seed('A', 'B', '1', '2');
        R.SetCurrentKey(FromVariant);
        exit(R.FindFirst());
    end;

    procedure LookupOfAnIntegerCodeLater(): Boolean
    var R: Record "NK Line";
    begin
        Seed('A', 'B', '1', '2');
        R.SetCurrentKey(Due, FromInteger);
        exit(R.FindFirst());
    end;

    // A sum key is not in the lookup assumption: its stored places keep the plain order they had.
    procedure SumKeyTies(): Text
    var R: Record "NK Line";
    begin
        Seed('A_1', 'AB', '1', '2');
        R.SetCurrentKey(Total);
        exit(Walk(R));
    end;

    local procedure ThroughSetTable(var R2: Record "NK Line")
    var R: Record "NK Line"; Ref: RecordRef;
    begin
        Seed('10', '9', '1', '2');
        R.SetCurrentKey(Due);
        Ref.GetTable(R);
        Ref.SetTable(R2);
    end;

    procedure WalkAfterSetTable(): Text
    var R2: Record "NK Line";
    begin
        ThroughSetTable(R2);
        exit(Walk(R2));
    end;

    procedure DeleteAfterSetTable()
    var R2: Record "NK Line";
    begin
        ThroughSetTable(R2);
        R2.FindFirst();
        R2.Delete();
    end;

    // A row whose lookup is blank and one whose lookup holds a value, each with the lookup blank in the buffer.
    local procedure AfterOneKey(No: Code[20]; var Ref: RecordRef)
    var S: Record "NK Setup"; R: Record "NK Line";
    begin
        S."Code" := 'X'; S.Insert();
        R."No." := '1'; R.Insert();
        R."No." := '2'; R."Setup Code" := 'X'; R.Insert();
        R.SetCurrentKey(Known);
        Ref.GetTable(R);
        if No = '1' then Ref.FindFirst() else Ref.FindLast();
        Ref.Field(8).Value := '';
    end;

    procedure RefFindEqualOnABlankRow(): Boolean
    var Ref: RecordRef;
    begin
        AfterOneKey('1', Ref);
        exit(Ref.Find('='));
    end;

    procedure RefFindOnABlankRow(): Boolean
    var Ref: RecordRef;
    begin
        AfterOneKey('1', Ref);
        exit(Ref.Find());
    end;

    // The blank row, read while the filter leaves one primary key: that read is not a measured one.
    local procedure AfterAOneKeyFind(var Ref: RecordRef)
    var R: Record "NK Line";
    begin
        R."No." := '1'; R.Insert();
        R.SetCurrentKey(Known);
        Ref.GetTable(R);
        Ref.Field(1).SetRange('1');
        Ref.FindFirst();
        Ref.Field(1).SetRange();
    end;

    procedure RefFindEqualAfterAOneKeyFind(): Boolean
    var Ref: RecordRef;
    begin
        AfterAOneKeyFind(Ref);
        exit(Ref.Find('='));
    end;

    procedure RefFindAfterAOneKeyFind(): Boolean
    var Ref: RecordRef;
    begin
        AfterAOneKeyFind(Ref);
        exit(Ref.Find());
    end;

    procedure RefFindEqualOnAFilledRow(): Boolean
    var Ref: RecordRef;
    begin
        AfterOneKey('2', Ref);
        exit(Ref.Find('='));
    end;

    procedure RefFindEqualAfterAWalk(): Text
    var Ref: RecordRef;
    begin
        AfterOneKey('2', Ref);
        Ref.FindLast();
        exit(Format(Ref.Field(8).Value()) + ' ' + Format(Ref.Find('='), 0, 2));
    end;

    // The primary key assigned in code, so no read filled the blank lookups of the buffer.
    local procedure Assigned(No: Code[20]; var R: Record "NK Line")
    var S: Record "NK Setup"; L: Record "NK Line";
    begin
        S."Code" := 'X'; S.Insert();
        L."No." := '1'; L.Insert();
        L."No." := '2'; L."Setup Code" := 'X'; L.Insert();
        R.SetCurrentKey(Known);
        R."No." := No;
    end;

    procedure FindEqualOnAnAssignedBlankRow(): Boolean
    var R: Record "NK Line";
    begin
        Assigned('1', R);
        exit(R.Find('='));
    end;

    procedure FindOnAnAssignedBlankRow(): Boolean
    var R: Record "NK Line";
    begin
        Assigned('1', R);
        exit(R.Find());
    end;

    procedure FindEqualOnAnAssignedFilledRow(): Boolean
    var R: Record "NK Line";
    begin
        Assigned('2', R);
        exit(R.Find('='));
    end;

    procedure FindEqualOnABlankRowAfterARead(): Boolean
    var R: Record "NK Line";
    begin
        Assigned('2', R);
        R.FindFirst();
        exit(R.Find('='));
    end;

    procedure FindEqualGreaterAfterTransferFields(): Boolean
    var R: Record "NK Line"; X: Record "NK Line";
    begin
        Assigned('2', R);
        R.FindFirst();
        X := R;
        R.TransferFields(X, false);
        exit(R.Find('=>'));
    end;

    procedure FindEqualAfterAFindThatAnswersFalse(): Boolean
    var R: Record "NK Line";
    begin
        Assigned('2', R);
        R.FindFirst();
        R.SetFilter("No.", '<%1', '1');
        if R.Find('=') then;
        R.SetRange("No.");
        exit(R.Find('='));
    end;

}
"#;

fn numbered(routine: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    al_testkit::run_in(NUMBERED, "NK Probe", routine)
}

#[test]
fn a_number_stored_code_field_orders_like_a_stored_key_in_every_place() {
    // corpus:"LT Y82 Pk Tests": the stored key orders by number.
    assert_eq!(text(numbered("VariantPrimaryKeyBehindALookup")), "9 10 ");
    assert_eq!(text(numbered("IntegerFieldBeforeALookup")), "B A ");
}

#[test]
fn a_lookup_of_a_number_stored_code_field_stays_refused() {
    for routine in ["LookupOfAVariantCode", "LookupOfAnIntegerCodeLater"] {
        let r = numbered(routine);
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{routine}: {r:?}"
        );
    }
}

#[test]
fn a_sum_key_keeps_the_plain_order_of_its_stored_places() {
    assert_eq!(text(numbered("SumKeyTies")), "AB A_1 ");
}

#[test]
fn set_table_carries_the_lookup_key_mark() {
    assert_eq!(text(numbered("WalkAfterSetTable")), "9 10 ");
    let r = numbered("DeleteAfterSetTable");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

/// BC 28.5 finds nothing from a primary key assigned in code under a Code lookup key when the row's looked up value is
/// blank: nothing read the buffer's lookups. The runner refuses the row it would find.
#[test]
fn find_equal_on_an_assigned_key_with_an_unread_blank_lookup_refuses() {
    for routine in ["FindEqualOnAnAssignedBlankRow", "FindOnAnAssignedBlankRow"] {
        let r = numbered(routine);
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{routine}: {r:?}"
        );
    }
    let r = numbered("FindEqualOnAnAssignedFilledRow");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(false))), "{r:?}");
    let r = numbered("FindEqualOnABlankRowAfterARead");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(true))), "{r:?}");
}

#[test]
fn find_after_transfer_fields_refuses_and_a_false_find_equal_keeps_the_read_row() {
    // `TransferFields` with the values as read ends the measured read, which no cell covers.
    let r = numbered("FindEqualGreaterAfterTransferFields");
    assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
    let r = numbered("FindEqualAfterAFindThatAnswersFalse");
    assert!(matches!(r, Ok(al_builtins::value::Value::Boolean(true))), "{r:?}");
}

#[test]
fn find_equal_of_a_recordref_with_blank_lookups_refuses_only_a_found_row() {
    // After a measured read BC finds the blank row (corpus PR 3013 "RIF Matrix Tests").
    for routine in ["RefFindEqualOnABlankRow", "RefFindOnABlankRow"] {
        assert!(
            matches!(numbered(routine), Ok(al_builtins::value::Value::Boolean(true))),
            "{routine}"
        );
    }
    // corpus-pr3024:"REC KLC Tests"/Equal_Ref_View_Blank: BC finds nothing after a find of one primary key. The
    // last routine assigns the lookup of a filled row after the read, which no cell measures.
    for routine in [
        "RefFindEqualAfterAOneKeyFind",
        "RefFindAfterAOneKeyFind",
        "RefFindEqualOnAFilledRow",
    ] {
        let r = numbered(routine);
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{routine}: {r:?}"
        );
    }
    assert_eq!(text(numbered("RefFindEqualAfterAWalk")), "X 1");
}

/// Lines A/10, A/20, B/10, B/20 whose lookups into two sources stand in this order. `ByFirst` and `BySecond` are Code
/// lookups; `ByNumber` is an Integer lookup, a key that ran before the assumption.
const WALK: &str = r#"
table 69970 "WS First"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Rank; Code[10]) { } field(3; Number; Integer) { } }
    keys { key(PK; "Code") { } }
}
table 69971 "WS Second"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Rank; Code[10]) { } }
    keys { key(PK; "Code") { } }
}
table 69972 "WS Line"
{
    fields
    {
        field(1; Doc; Code[10]) { }
        field(2; Line; Integer) { }
        field(3; Link; Code[10]) { }
        field(4; Note; Code[10]) { }
        field(5; ByFirst; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("WS First".Rank where("Code" = field(Link))); }
        field(6; BySecond; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("WS Second".Rank where("Code" = field(Link))); }
        field(7; ByNumber; Integer) { FieldClass = FlowField; CalcFormula = lookup("WS First".Number where("Code" = field(Link))); }
    }
    keys { key(PK; Doc, Line) { } }
}
codeunit 69973 "WS Probe"
{
    local procedure Add(Doc: Code[10]; Line: Integer; Link: Code[10]; Number: Integer)
    var
        L: Record "WS Line";
        A: Record "WS First";
        B: Record "WS Second";
    begin
        L.Doc := Doc; L.Line := Line; L.Link := Link; L.Insert();
        A."Code" := Link; A.Rank := Link; A.Number := Number; A.Insert();
        B."Code" := Link; B.Rank := 'S'; B.Insert();
    end;

    local procedure Seed()
    begin
        Add('A', 10, 'P1', 1); Add('A', 20, 'P2', 2); Add('B', 10, 'P3', 3); Add('B', 20, 'P4', 4);
    end;

    local procedure MoveInFirst(Link: Code[10]; Rank: Code[10])
    var A: Record "WS First";
    begin
        A.Get(Link); A.Rank := Rank; A.Modify();
    end;

    local procedure TouchSecond()
    var B: Record "WS Second";
    begin
        B.Get('P4'); B.Rank := 'S'; B.Modify();
    end;

    local procedure IdOf(Doc: Code[10]; Line: Integer): Guid
    var L: Record "WS Line";
    begin
        L.Get(Doc, Line);
        exit(L.SystemId);
    end;

    local procedure At(Steps: Integer; L: Record "WS Line"): Text
    begin
        exit(Format(Steps) + L.Doc + Format(L.Line));
    end;

    procedure Run(): Text
    var
        L: Record "WS Line";
        Other: Record "WS Line";
        Ref: RecordRef;
        Steps: Integer;
        PAGEVARS
    begin
        Seed();
        BODY
        exit(At(Steps, L));
    end;
}
"#;

fn walk(body: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    let src = WALK.replace("BODY", body).replace("PAGEVARS", "");
    al_testkit::run_in(&src, "WS Probe", "Run")
}

#[track_caller]
fn walk_refuses(body: &str) {
    let r = walk(body);
    assert!(
        matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
        "{body}: {r:?}"
    );
}

#[track_caller]
fn walk_gives(body: &str, want: &str) {
    assert_eq!(text(walk(body)), want, "{body}");
}

#[test]
fn next_without_a_measured_read_refuses_on_a_lookup_key() {
    for step in ["1", "-1"] {
        walk_refuses(&format!("L.SetCurrentKey(ByFirst); Steps := L.Next({step});"));
    }
}

#[test]
fn a_point_read_stamps_and_a_source_write_refuses_the_next() {
    for read in ["L.Get('B', 10);", "L.GetBySystemId(IdOf('B', 10));"] {
        for (step, want) in [("1", "1B20"), ("-1", "-1A20")] {
            let start = format!("L.SetCurrentKey(ByFirst); {read}");
            walk_gives(&format!("{start} Steps := L.Next({step});"), want);
            walk_refuses(&format!("{start} MoveInFirst('P1', 'P9'); Steps := L.Next({step});"));
        }
    }
    for (step, want) in [("1", "1B20"), ("-1", "-1A20")] {
        let start = "L.SetCurrentKey(ByFirst); Ref.GetTable(L); Ref.GetBySystemId(IdOf('B', 10));";
        let next = format!("Steps := Ref.Next({step}); Ref.SetTable(L);");
        walk_gives(&format!("{start} {next}"), want);
        walk_refuses(&format!("{start} MoveInFirst('P1', 'P9'); {next}"));
    }
}

#[test]
fn a_recordref_point_read_ends_the_forward_loop() {
    let start = "L.SetCurrentKey(ByFirst); Ref.GetTable(L); Ref.FindSet();";
    let next = "MoveInFirst('P4', 'P0'); Steps := Ref.Next(); Ref.SetTable(L);";
    walk_gives(&format!("{start} {next}"), "1A20");
    walk_refuses(&format!("{start} Ref.GetBySystemId(IdOf('A', 10)); {next}"));
}

#[test]
fn a_removed_filter_source_does_not_hide_a_key_source_write() {
    let start =
        "TouchSecond(); L.SetCurrentKey(ByFirst); L.SetRange(BySecond, 'S'); L.FindFirst(); L.SetRange(BySecond);";
    walk_gives(&format!("{start} Steps := L.Next();"), "1A20");
    walk_refuses(&format!("{start} MoveInFirst('P4', 'P0'); Steps := L.Next();"));
}

#[test]
fn a_filter_on_a_new_source_after_the_find_is_not_served() {
    walk_refuses(
        "L.SetCurrentKey(ByFirst); L.FindFirst(); L.SetRange(BySecond, 'S'); TouchSecond(); Steps := L.Next();",
    );
    walk_refuses("L.SetCurrentKey(ByFirst); L.FindFirst(); L.SetRange(BySecond, 'S'); Steps := L.Next();");
}

#[test]
fn an_or_group_filter_on_the_primary_key_takes_mains_answer() {
    let groups = [
        "L.SetRange(Doc, 'A'); L.SetRange(Line, 10);",
        "L.FilterGroup(-1); L.SetRange(Doc, 'A'); L.SetRange(Line, 10); L.FilterGroup(0);",
        "L.SetRange(Doc, 'A'); L.FilterGroup(-1); L.SetRange(Line, 10); L.FilterGroup(0);",
        "L.FilterGroup(-1); L.SetRange(SystemId, IdOf('A', 10)); L.SetRange(Note, 'none'); L.FilterGroup(0);",
    ];
    for group in groups {
        walk_refuses(&format!("{group} L.SetCurrentKey(ByFirst); L.FindFirst();"));
        walk_gives(&format!("{group} L.SetCurrentKey(ByNumber); L.FindFirst();"), "0A10");
    }
}

#[test]
fn a_method_outside_the_keep_list_drops_the_stamp() {
    walk_refuses("L.SetCurrentKey(ByFirst); L.FindFirst(); L.SetPosition(L.GetPosition()); Steps := L.Next();");
}

/// `calls` on a RecordRef between a measured `FindFirst` and `Next`.
fn through_a_ref(calls: &str) -> String {
    format!("L.SetCurrentKey(ByFirst); Ref.GetTable(L); Ref.FindFirst(); {calls} Steps := Ref.Next(); Ref.SetTable(L);")
}

#[test]
fn a_record_ref_call_that_changes_the_record_refuses_the_next() {
    walk_gives(&through_a_ref(""), "1A20");
    walk_refuses(&through_a_ref(
        "Other.Get('B', 10); Ref.SetPosition(Other.GetPosition());",
    ));
    for calls in [
        "Ref.SetPosition(Ref.GetPosition());",
        "Ref.Ascending(false);",
        "Ref.SetRecFilter();",
        "Ref.Mark(true);",
        "Ref.MarkedOnly(true);",
        "Ref.ClearMarks();",
        "Ref.SetView('SORTING(ByFirst) WHERE(Doc=CONST(B))');",
        "Ref.SetView(Ref.GetView());",
        "Steps := Ref.CurrentKeyIndex(1); Ref.SetView('SORTING(BySecond)');",
        "Steps := Ref.CurrentKeyIndex(1); L.SetCurrentKey(BySecond); Ref.SetView(L.GetView());",
    ] {
        walk_refuses(&through_a_ref(calls));
    }
}

#[test]
fn a_get_by_system_id_through_a_ref_that_finds_no_row_ends_the_stamp() {
    walk_refuses(&through_a_ref("if Ref.GetBySystemId(CreateGuid()) then;"));
}

#[test]
fn after_a_find_equal_that_answers_false_next_reads_the_rows_of_now() {
    for (step, want) in [("1", "1B20"), ("-1", "-1A20")] {
        walk_gives(
            &format!(
                "L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('B', 10); Other.Delete(); if L.Find('=') then; Steps := L.Next({step});"
            ),
            want,
        );
    }
}

#[test]
fn a_find_equal_after_a_set_read_and_a_source_write_refuses() {
    // BC compares the lookup value the set read kept: it answers true for a row whose source moved.
    for read in ["L.FindSet();", "L.FindFirst();", "L.FindLast();"] {
        for link in ["P1", "P2", "P4"] {
            for find in ["", "'='", "'=>'"] {
                walk_refuses(&format!(
                    "L.SetCurrentKey(ByFirst); {read} MoveInFirst('{link}', 'P35'); if L.Find({find}) then; Steps := 0;"
                ));
            }
        }
    }
}

/// Reads of every kind that leave the variable on a row that `Find` starts from.
const READS: [&str; 4] = [
    "L.FindSet(); Steps := L.Next(); Steps := L.Next();",
    "L.FindFirst();",
    "L.FindLast();",
    "L.Get('A', 20);",
];

#[test]
fn find_greater_or_less_after_a_source_write_takes_mains_answer() {
    // No open probe has `>` or `<` after such a write, and after a set read BC searches from the values it kept.
    for read in READS {
        for which in [">", "<"] {
            let start = format!("L.SetCurrentKey(ByFirst); {read}");
            let find = format!("if L.Find('{which}') then; Steps := 0;");
            let served = walk(&format!("{start} {find}"));
            assert!(served.is_ok(), "{read} {which}: {served:?}");
            walk_refuses(&format!("{start} MoveInFirst('P4', 'P35'); {find}"));
        }
    }
    // A `Find('=')` that answers false keeps the buffer of the read, and the write stays behind it.
    walk_refuses(
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); MoveInFirst('P3', 'P9'); L.SetRange(Doc, 'A'); if L.Find('=') then; L.SetRange(Doc); if L.Find('>') then; Steps := 0;",
    );
    // `=>` after a `Get` and such a write is measured.
    walk_gives(
        "L.SetCurrentKey(ByFirst); L.Get('A', 20); MoveInFirst('P4', 'P35'); if L.Find('=>') then; Steps := 0;",
        "0A20",
    );
}

/// Writes of the record's own table by another variable: an insert, a delete and a modify.
const OWN_TABLE_WRITES: [&str; 3] = [
    "Other.Doc := 'C'; Other.Line := 10; Other.Link := 'P1'; Other.Insert();",
    "Other.Get('B', 20); Other.Delete();",
    "Other.Get('B', 20); Other.Link := 'P1'; Other.Modify();",
];

#[test]
fn find_greater_or_less_after_another_variable_wrote_the_table_takes_mains_answer() {
    // No open probe has `>` or `<` there (corpus PR 3024, "REC KPK Find Tests", measures the `=` forms).
    for read in READS {
        for write in OWN_TABLE_WRITES {
            let start = format!("L.SetCurrentKey(ByFirst); {read} {write}");
            for which in [">", "<"] {
                walk_refuses(&format!("{start} if L.Find('{which}') then; Steps := 0;"));
            }
            for find in ["", "'='", "'=>'"] {
                let r = walk(&format!("{start} if L.Find({find}) then; Steps := 0;"));
                // A `Find()` or `=` of a deleted row answers false and is served too.
                assert!(r.is_ok(), "{read} {write} {find}: {r:?}");
            }
        }
    }
    // A `Find('=')` that answers false keeps the buffer of the read, and the write stays behind it.
    walk_refuses(
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('B', 20); Other.Delete(); L.SetRange(Doc, 'A'); if L.Find('=') then; L.SetRange(Doc); if L.Find('>') then; Steps := 0;",
    );
}

#[test]
fn find_greater_or_less_after_an_own_modify_of_a_link_field_takes_mains_answer() {
    for read in READS {
        let start = format!("L.SetCurrentKey(ByFirst); {read} L.Link := 'P9'; L.Modify();");
        for which in [">", "<"] {
            walk_refuses(&format!("{start} if L.Find('{which}') then; Steps := 0;"));
        }
    }
    for find in ["", "'='", "'=>'"] {
        let r = walk(&format!(
            "L.SetCurrentKey(ByFirst); L.Get('A', 20); L.Link := 'P9'; L.Modify(); if L.Find({find}) then; Steps := 0;"
        ));
        assert!(r.is_ok(), "{find}: {r:?}");
    }
}

#[test]
fn filter_group_read_keeps_the_stamp() {
    walk_gives(
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); Steps := L.FilterGroup(); Steps := L.Next();",
        "1B20",
    );
}

#[test]
fn a_find_equal_that_answers_false_keeps_the_place_of_the_point_read() {
    // `B10` was read at `P3` and now stands at `P9`: the walk goes on from the row as read.
    let start = "L.SetCurrentKey(ByFirst); L.Get('B', 10); MoveInFirst('P3', 'P9'); L.SetRange(Doc, 'A');";
    let next = "L.SetRange(Doc); Steps := L.Next();";
    walk_gives(&format!("{start} if L.Find('=') then; {next}"), "1B20");
    // No cell has another `Which` that answers false, or a `Find` without a read before it.
    walk_refuses(&format!("{start} L.SetRange(Doc, 'Z'); if L.Find('-') then; {next}"));
    walk_refuses(&format!(
        "L.SetCurrentKey(ByFirst); L.SetRange(Doc, 'Z'); if L.Find('=') then; {next}"
    ));
}

#[test]
fn a_modify_that_moves_the_row_refuses_the_next_also_after_an_unlisted_method() {
    // `ByNumber` ran before the assumption, `Modify` under it did not.
    let start = "L.SetCurrentKey(ByNumber); L.FindFirst(); L.Link := 'P4'; L.Modify();";
    walk_refuses(&format!("{start} Steps := L.Next();"));
    walk_refuses(&format!("{start} L.LockTable(); Steps := L.Next();"));
}

#[test]
fn an_assigned_row_of_another_variable_is_not_the_row_of_the_stamp() {
    // `Other` read its row before the write, `L` after it: the stamp of `L` says nothing about the row it now holds.
    let start = "Other.SetCurrentKey(ByFirst); Other.FindLast(); MoveInFirst('P4', 'P0'); L.SetCurrentKey(ByFirst); L.FindFirst();";
    walk_refuses(&format!("{start} L := Other; Steps := L.Next(-1);"));
    // `Copy` brings the stamp of the source, which is older than the write.
    walk_refuses(&format!("{start} L.Copy(Other); Steps := L.Next(-1);"));
}

/// `WALK` with a list page: its action `Start` runs `START` on the page's Rec, its action `Step` then calls `Rec.Next()`.
const WALK_PAGE: &str = r#"
codeunit 69974 "WS Step"
{
    SingleInstance = true;
    procedure Set(NewText: Text) begin Result := NewText; end;
    procedure Get(): Text begin exit(Result); end;
    var Result: Text;
}
page 69975 "WS Lines"
{
    PageType = List;
    SourceTable = "WS Line";
    layout { area(Content) { repeater(Rows) { field(Doc; Rec.Doc) { } field(Line; Rec.Line) { } } } }
    actions
    {
        area(Processing)
        {
            action(Start) { trigger OnAction() begin START end; }
            action(Step)
            {
                trigger OnAction()
                var StepResult: Codeunit "WS Step"; Steps: Integer;
                begin
                    Steps := Rec.Next();
                    StepResult.Set(Format(Steps) + Rec.Doc + Format(Rec.Line));
                end;
            }
        }
    }
}
"#;

/// `Rec.Next()` in a page action, after the action `start` and the test code `between`.
fn page_walk(start: &str, between: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    let run = format!(
        "Lines.OpenEdit(); Lines.First(); Lines.Start.Invoke(); {between} Lines.Step.Invoke(); exit(StepResult.Get());"
    );
    let vars = r#"Lines: TestPage "WS Lines"; StepResult: Codeunit "WS Step";"#;
    let src = WALK.replace("BODY", &run).replace("PAGEVARS", vars) + &WALK_PAGE.replace("START", start);
    al_testkit::run_in(&src, "WS Probe", "Run")
}

/// The order a page shows its rows in under such a key is not pinned, so the page's own Rec is refused where it was
/// before the assumption: at the page code's own `FindSet`.
#[test]
fn the_rec_of_a_page_keeps_the_refusal_of_its_own_find() {
    let find_set = "Rec.SetCurrentKey(ByFirst); Rec.FindSet();";
    for between in ["", "Lines.Next();", "Lines.Last();", "Lines.GoToKey('A', 20);"] {
        let r = page_walk(find_set, between);
        assert!(
            matches!(&r, Err(al_builtins::native::Signal::Unsupported(why))
                if why.to_string().contains("or a lookup of a Text, Decimal, Boolean, Integer or Date field first, then stored fields, is pinned")),
            "{between}: {r:?}"
        );
    }
}

/// Another variable of the same table is served while a page is open.
#[test]
fn a_record_beside_an_open_page_is_served() {
    let body = r#"Lines.OpenEdit(); L.SetCurrentKey(ByFirst); L.FindSet(); Steps := L.Next(); exit(At(Steps, L));"#;
    let vars = r#"Lines: TestPage "WS Lines"; StepResult: Codeunit "WS Step";"#;
    let src = WALK.replace("BODY", body).replace("PAGEVARS", vars) + &WALK_PAGE.replace("START", "");
    assert_eq!(text(al_testkit::run_in(&src, "WS Probe", "Run")), "1A20", "{body}");
}

/// Every `Find` form served under a Code lookup key is refused after each of `starts`, on the Record and through `Ref`
/// (`GetTable`). Reports every start and call that runs, not only the first.
#[track_caller]
fn no_find_runs_after(starts: &[&str]) {
    let mut ran = Vec::new();
    for start in starts {
        for form in ["", "'='", "'=>'", "'>'", "'<'"] {
            for call in [
                format!("if L.Find({form}) then;"),
                format!("Ref.GetTable(L); if Ref.Find({form}) then;"),
            ] {
                let r = walk(&format!("{start} {call}"));
                if !matches!(r, Err(al_builtins::native::Signal::Unsupported(_))) {
                    ran.push(format!("{start} {call}: {r:?}"));
                }
            }
        }
    }
    assert!(ran.is_empty(), "{}", ran.join("\n"));
}

/// No cell has a `Find` whose buffer was read under another key than the one it runs under.
#[test]
fn no_find_runs_after_a_read_under_another_key() {
    no_find_runs_after(&[
        "L.Get('B', 10); L.SetCurrentKey(ByFirst);",
        "L.FindFirst(); L.SetCurrentKey(ByFirst); L.SetRange(Note, '');",
        "Commit(); L.GetBySystemId(IdOf('B', 10)); L.SetCurrentKey(ByFirst); L.SetRange(Note, '');",
        "L.SetCurrentKey(BySecond); L.Get('B', 10); L.SetCurrentKey(ByFirst);",
        "L.SetCurrentKey(ByNumber); L.FindFirst(); L.SetCurrentKey(ByFirst);",
    ]);
}

/// No cell assigns a primary key field, a stored field of the key or its lookup between the read and the `Find`.
#[test]
fn no_find_runs_after_a_field_of_the_key_was_assigned() {
    no_find_runs_after(&[
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); L.Line := 20;",
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); L.Validate(Line, 20);",
        "L.SetCurrentKey(ByFirst, Note); L.Get('B', 10); L.Note := 'X';",
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); L.ByFirst := 'P1';",
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('A', 20); L.TransferFields(Other, false);",
        "L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('A', 20); L := Other;",
        "L.SetCurrentKey(ByFirst); L.ByFirst := 'P2'; L.Doc := 'A'; L.Line := 20;",
    ]);
}

/// The same through the fields of a RecordRef that read its row itself.
#[test]
fn no_find_of_a_recordref_runs_after_a_field_of_the_key_was_assigned() {
    for assign in [
        "Ref.Field(2).Value := 20;",
        "Ref.Field(2).Validate(20);",
        "Ref.Field(5).Value := 'P2';",
    ] {
        for form in ["", "'='", "'=>'", "'>'", "'<'"] {
            walk_refuses(&format!(
                "L.SetCurrentKey(ByFirst); Ref.GetTable(L); Ref.FindFirst(); {assign} if Ref.Find({form}) then;"
            ));
        }
    }
}

/// Measured: a `Find('>')` that finds nothing leaves the row for the next `Find`
/// (corpus-pr3024:"REC KPK Tests"/Find_Compare_OneRow). Not for `Next`, and not after a write of the lookup source.
#[test]
fn a_find_that_finds_nothing_leaves_the_row_for_find_only() {
    let start = "L.SetCurrentKey(ByFirst); L.FindLast(); if L.Find('>') then Error('found');";
    walk_gives(&format!("{start} L.Find('<');"), "0B10");
    walk_refuses(&format!("{start} Steps := L.Next(-1);"));
    walk_refuses(&format!("{start} MoveInFirst('P1', 'P9'); if L.Find('=') then;"));
}

/// After a `SetPosition` only `Find('=')` that finds the row is measured.
#[test]
fn other_finds_after_set_position_refuse() {
    let start = "L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('B', 20); L.SetPosition(Other.GetPosition());";
    for call in [
        "if L.Find('=') then;", // The looked up values differ: BC's answer is not measured.
        "L.Find('=');",         // Nor the error of the statement form.
        "if L.Find() then;",
        "if L.Find('=>') then;",
        "if L.Find('>') then;",
        "if L.Find('<') then;",
        "Steps := L.Next();",
        "Ref.GetTable(L); if Ref.Find('=') then;",
    ] {
        walk_refuses(&format!("{start} {call}"));
    }
}

/// Measured: `SetPosition` after a read, then `Find('=')` of the row with that looked up value
/// (corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_RowReads).
#[test]
fn find_equal_after_set_position_reads_the_row_with_the_same_looked_up_value() {
    walk_gives(
        "MoveInFirst('P4', 'P3'); L.SetCurrentKey(ByFirst); L.Get('B', 10); Other.Get('B', 20); L.SetPosition(Other.GetPosition()); L.Find('='); Steps := 0;",
        "0B20",
    );
}
