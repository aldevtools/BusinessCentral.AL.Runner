//! The assumption id of a SetLoadFields request that a subscriber's by-value copy did not take from the publisher's record
//! (`by-value-record-copy`, al-builtins `LoadState::loaded_without`). Reset ends the id of the copy's view, not the one of its loaded
//! fields. The values are the ones of tests/neighbors/by-value-record-copy, `Prepared_PageEvent_LoadThenReset` and
//! `Event_Page_LoadFieldsSameRow`.

use super::record_copy_reports::run;

const SRC: &str = r##"
table 50100 "ELR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "ELR Page"
{
    SourceTable = "ELR Row";

    procedure Raise(var Given: Record "ELR Row")
    begin
        OnRaise(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Given: Record "ELR Row"; Got: Record "ELR Row")
    begin
    end;
}

codeunit 50100 "ELR Log"
{
    SingleInstance = true;

    var
        FullRead: Boolean;
        SecondQuiet: Boolean;
        Turn: Integer;

    procedure Start(NewFullRead: Boolean; NewSecondQuiet: Boolean)
    begin
        FullRead := NewFullRead;
        SecondQuiet := NewSecondQuiet;
        Turn := 0;
    end;

    procedure Handle(var Given: Record "ELR Row"; var Got: Record "ELR Row")
    begin
        Turn += 1;
        case true of
            not FullRead:
                Got.Get(1);
            Turn = 1:
                begin
                    Given.SetLoadFields();
                    Given.Get(1);
                    exit;
                end;
            SecondQuiet and (Turn = 2):
                exit;
        end;
        Got.Reset();
        if not Got.AreFieldsLoaded(Got.Qty) then
            Error('turn %1: Qty is not loaded', Turn);
    end;
}

codeunit 50101 "ELR Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"ELR Page", 'OnRaise', '', false, false)]
    local procedure TakeOne(var Given: Record "ELR Row"; Got: Record "ELR Row")
    var
        Log: Codeunit "ELR Log";
    begin
        Log.Handle(Given, Got);
    end;

    [EventSubscriber(ObjectType::Page, Page::"ELR Page", 'OnRaise', '', false, false)]
    local procedure TakeTwo(var Given: Record "ELR Row"; Got: Record "ELR Row")
    var
        Log: Codeunit "ELR Log";
    begin
        Log.Handle(Given, Got);
    end;

    [EventSubscriber(ObjectType::Page, Page::"ELR Page", 'OnRaise', '', false, false)]
    local procedure TakeThree(var Given: Record "ELR Row"; Got: Record "ELR Row")
    var
        Log: Codeunit "ELR Log";
    begin
        Log.Handle(Given, Got);
    end;
}

codeunit 50102 "ELR Tests"
{
    Subtype = Test;

    /// Each copy reads a whole row, then Reset, then asks.
    [Test]
    procedure OwnGetThenReset()
    var
        Row: Record "ELR Row";
        Pag: Page "ELR Page";
        Log: Codeunit "ELR Log";
    begin
        Fill();
        Log.Start(false, false);
        Row.SetLoadFields(Txt);
        Pag.Raise(Row);
    end;

    /// The first subscriber reads the caller's record in full. The second copy asks after Reset, with no read of its own.
    [Test]
    procedure LaterCopyThenReset()
    var
        Row: Record "ELR Row";
        Pag: Page "ELR Page";
        Log: Codeunit "ELR Log";
    begin
        Fill();
        Log.Start(true, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.Raise(Row);
    end;

    /// Only the third copy asks. It has the second copy's loaded fields, which are not the first one's.
    [Test]
    procedure ThirdCopyThenReset()
    var
        Row: Record "ELR Row";
        Pag: Page "ELR Page";
        Log: Codeunit "ELR Log";
    begin
        Fill();
        Log.Start(true, true);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.Raise(Row);
    end;

    local procedure Fill()
    var
        Row: Record "ELR Row";
    begin
        Row.Id := 1;
        Row.Insert();
        SelectLatestVersion();
    end;
}
"##;

/// Each answer differs from a runner without the rule, so each run passes through the assumption.
#[test]
fn reset_keeps_the_id_of_a_dropped_load_request() {
    let got = run(SRC, "ELR Tests");
    let names: Vec<_> = got.iter().map(|(n, o, f)| (n.as_str(), o.as_str(), *f)).collect();
    assert_eq!(
        names,
        [
            ("OwnGetThenReset", "Pass", true),
            ("LaterCopyThenReset", "Pass", true),
            ("ThirdCopyThenReset", "Pass", true)
        ]
    );
}
