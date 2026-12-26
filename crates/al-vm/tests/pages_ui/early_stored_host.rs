//! Where a host edit that the first call on a part stored takes `linked-part-call-saves-host-edit` (al-vm
//! pages/early_stored_host.rs): the corpus sees the stored rows, not which pass is flagged.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::text;

const SRC: &str = r#"
table 50870 "ESH Host"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50871 "ESH Traced Host"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnModify() var Log: Codeunit "ESH Log"; begin Log.Add(Name); end;
}

table 50872 "ESH Line"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Amount; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

table 50873 "ESH Stats"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "New Hosts"; Integer) { FieldClass = FlowField; CalcFormula = count("ESH Host" where(Name = const('new'))); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50870 "ESH Log"
{
    SingleInstance = true;
    var Names: Text;
    procedure Add(Name: Text) begin Names += Name; end;
}

page 50870 "ESH Lines"
{
    PageType = ListPart;
    SourceTable = "ESH Line";
    layout { area(Content) { repeater(R) { field(Amount; Rec.Amount) { ApplicationArea = All; } } } }
}

page 50871 "ESH Document"
{
    PageType = Document;
    SourceTable = "ESH Host";
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 50872 "ESH Traced Document"
{
    PageType = Document;
    SourceTable = "ESH Traced Host";
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 50873 "ESH Card"
{
    PageType = Card;
    SourceTable = "ESH Host";
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 50874 "ESH Two Parts"
{
    PageType = Card;
    SourceTable = "ESH Host";
    layout
    {
        area(Content)
        {
            part(A; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(B; "ESH Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 50871 C
{
    local procedure Seed()
    var Host: Record "ESH Host"; Traced: Record "ESH Traced Host"; Line: Record "ESH Line";
    begin
        Host."No." := 'H1'; Host.Name := 'old'; Host.Insert();
        Traced."No." := 'H1'; Traced.Name := 'old'; Traced.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10; Line.Insert();
        Line."Line No." := 20; Line.Insert();
    end;

    local procedure Stored(): Text
    var Host: Record "ESH Host"; Line: Record "ESH Line";
    begin
        Host.Get('H1'); Line.Get('H1', 20);
        exit(Host.Name + '/' + Format(Line.Amount));
    end;

    procedure PartWriteFollows(): Text
    var P: TestPage "ESH Document";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Stored());
    end;

    procedure CloseFollows(): Text
    var P: TestPage "ESH Document";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        P.Close();
        exit(Stored());
    end;

    procedure ReadBetween(): Text
    var P: TestPage "ESH Document"; Host: Record "ESH Host"; Between: Text;
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        Host.Get('H1'); Between := Host.Name;
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Between + ' ' + Stored());
    end;

    procedure CountBetween(): Text
    var P: TestPage "ESH Document"; Host: Record "ESH Host"; Rows: Integer;
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        Host.SetRange(Name, 'new'); Rows := Host.Count();
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Format(Rows) + ' ' + Stored());
    end;

    procedure TemporaryCalcFieldsBetween(): Text
    var P: TestPage "ESH Document"; TempStats: Record "ESH Stats" temporary;
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        TempStats.CalcFields("New Hosts");
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Format(TempStats."New Hosts") + ' ' + Stored());
    end;

    procedure OtherTableReadBetween(): Text
    var P: TestPage "ESH Document"; Traced: Record "ESH Traced Host";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        Traced.Get('H1');
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Stored());
    end;

    procedure HostCallBetween(): Text
    var P: TestPage "ESH Document";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        P.Name.SetValue('newer');
        P.Close();
        exit(Stored());
    end;

    procedure RollbackBetween(): Text
    var P: TestPage "ESH Document"; Line: Record "ESH Line";
    begin
        Seed(); Commit();
        Line."Doc No." := 'H2'; Line.Insert();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        asserterror Error('rolled back');
        P.Close();
        exit(Stored());
    end;

    procedure NoOpenTransaction(): Text
    var P: TestPage "ESH Document";
    begin
        Seed(); Commit();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Stored());
    end;

    procedure TransactionAskedBetween(): Text
    var P: TestPage "ESH Document"; Open: Boolean;
    begin
        Seed(); Commit();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        Open := Database.IsInWriteTransaction();
        P.Lines.Amount.SetValue(22);
        P.Close();
        exit(Format(Open, 0, 9) + ' ' + Stored());
    end;

    procedure CommitBetween(): Text
    var P: TestPage "ESH Document";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        Commit();
        P.Lines.Amount.SetValue(22);
        asserterror Error('rolled back');
        exit(Stored());
    end;

    local procedure Lines(): Text
    var Line: Record "ESH Line"; Out: Text;
    begin
        if Line.FindSet() then
            repeat Out += Format(Line."Line No.") + ':' + Format(Line.Amount) + ' '; until Line.Next() = 0;
        exit(Out);
    end;

    procedure PartRowOtherKey(): Text
    var P: TestPage "ESH Two Parts";
    begin
        Seed();
        P.OpenEdit(); P.A.GoToKey('H1', 20); P.A.Amount.SetValue(5);
        P.B.New(); P.B.Amount.SetValue(7);
        P.Close();
        exit(Lines());
    end;

    procedure PartRowOfTheNewKey(): Text
    var P: TestPage "ESH Two Parts";
    begin
        Seed();
        P.OpenEdit(); P.A.New(); P.A.Amount.SetValue(5);
        P.B.New();
        P.Close();
        exit(Lines());
    end;

    local procedure LeaveOpen()
    var P: TestPage "ESH Document";
    begin
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
    end;

    procedure LeftOpen(): Text
    begin
        Seed();
        LeaveOpen();
        exit(Stored());
    end;

    procedure LeftOpenCommitted(): Text
    begin
        Seed();
        LeaveOpen();
        Commit();
        asserterror Error('rolled back');
        exit(Stored());
    end;

    procedure FieldReadStores(): Text
    var P: TestPage "ESH Card";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.Amount.Value();
        P.Close();
        exit(Stored());
    end;

    procedure SaveRunsCode(): Text
    var P: TestPage "ESH Traced Document"; Traced: Record "ESH Traced Host";
    begin
        Seed();
        P.OpenEdit(); P.Name.SetValue('new');
        P.Lines.GoToKey('H1', 20);
        P.Lines.Amount.SetValue(22);
        P.Close();
        Traced.Get('H1');
        exit(Traced.Name);
    end;
}
"#;

/// `routine` of codeunit C answers `stored`, and takes the assumption exactly when `flagged`.
fn check(routine: &str, stored: &str, flagged: bool) {
    check_id(Assumption::LinkedPartCallSavesHostEdit, routine, stored, flagged);
}

fn check_id(id: Assumption, routine: &str, stored: &str, flagged: bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    let hits = assumptions::take_hits();
    assert_eq!(out.expect("runs"), stored, "{routine}");
    assert_eq!(hits.contains(&id), flagged, "{routine}: {hits:?}");
}

/// Nothing looks at the host's rows before the runner stored the edit anyway: corpus:"LT AH Part Tests"/DocumentHost_HeaderEditAndPartEdit.
#[test]
fn an_early_store_that_nothing_sees_needs_no_assumption() {
    check("PartWriteFollows", "new/22", false);
    check("CloseFollows", "new/0", false);
    check("OtherTableReadBetween", "new/22", false);
    check("NoOpenTransaction", "new/22", false);
}

#[test]
fn an_early_store_that_a_later_step_can_see_takes_the_assumption() {
    check("ReadBetween", "new new/22", true);
    check("CountBetween", "1 new/22", true);
    // A FlowField reads its source table's stored rows also when the record that holds it is temporary.
    check("TemporaryCalcFieldsBetween", "1 new/22", true);
    check("HostCallBetween", "newer/0", true);
    check("RollbackBetween", "old/0", true);
    check("CommitBetween", "new/0", true);
    check("TransactionAskedBetween", "true new/22", true);
}

/// The runner stored nothing before for a page left open (cells Open_Document_LinesVisible_Get and Open_Card_LinesVisible_Get of
/// corpus PR 2805): a read of the stored row needs the assumption, also after a Commit. The variable of the page is gone here;
/// the session still holds the page.
#[test]
fn the_row_of_a_page_left_open_takes_the_assumption() {
    check("LeftOpen", "new/0", true);
    check("LeftOpenCommitted", "new/0", true);
}

#[test]
fn a_save_that_does_more_than_store_the_row_takes_the_assumption_at_once() {
    check("FieldReadStores", "new/0", true);
    check("SaveRunsCode", "new", true);
}

/// The row another part's first call stored is looked at by New() there, which asks for a row with the new row's key: only a
/// stored row with that key answers it (corpus:"LT UJ SubPageLink Tests"/UJ_SubPageLink_ConstEnum_NewRow types line 9, asks for line 0).
#[test]
fn a_part_row_stored_early_takes_the_assumption_only_when_it_can_be_seen() {
    let id = Assumption::FirstPartCallStoresPendingRow;
    check_id(id, "PartRowOtherKey", "0:7 10:0 20:5 ", false);
    check_id(id, "PartRowOfTheNewKey", "0:5 10:0 20:0 ", true);
}
