// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), Assert (130000)
//
// Probe: written against BC 27.5, 28.5 and 29.0 (same result on all three); reported in BusinessCentral.AL.Runner#10422.
// A page background task worker reads row K of a table by Get or FindFirst. Before it, the test session (or the worker itself)
// may have read K (found or missing), and a transaction step may have written the table. Each test has its own key, so no read is
// answered from an earlier test's read; the value is "<first read>|<worker read after the step>" ('-' = no first read).
// Facts in plain words:
//   - After a first read of a MISSING K (test Get, test FindFirst or an earlier worker read) the worker's next read still sees
//     every COMMITTED change: a commit of an insert of K, of another row, of a modify of another row, ModifyAll or DeleteAll.
//     A commit of an insert of another row does not hide anything (the reported shape: 'missing').
//   - After a first read of a missing K, an UNCOMMITTED insert of K stays invisible to the worker ('missing'); with no first
//     read the worker sees it (control tests NoRead_*).
//   - Every other cell gives the same value as its NoRead control: uncommitted modify and delete of a committed K are not seen;
//     committed modify, delete, ModifyAll and DeleteAll of K are seen.
//   - KUncommitted: the worker sees the caller's own uncommitted insert of K before and after the commit.
// Get and FindFirst give the same value in every cell. Names: <first read>_<state of K>_<step>_<worker read>.

table 50215 "BgCache Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 50216 "BgCache Card"
{
    PageType = Card;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }
}

codeunit 50217 "BgCache Worker"
{
    trigger OnRun()
    var
        Row: Record "BgCache Row";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        KeyValue: Text;
        Mode: Text;
        Found: Boolean;
    begin
        Params := Page.GetBackgroundParameters();
        Params.Get('Key', KeyValue);
        Params.Get('Mode', Mode);
        if Mode = 'Get' then
            Found := Row.Get(KeyValue)
        else begin
            Row.SetRange("Code", KeyValue);
            Found := Row.FindFirst();
        end;
        if Found then
            Results.Add('Read', Format(Row.Value))
        else
            Results.Add('Read', 'missing');
        Page.SetBackgroundTaskResult(Results);
    end;
}

codeunit 50218 "BgCache Cell"
{
    procedure Run(Fill: Text; State: Text; Act: Text; Read: Text; KeyValue: Code[20]): Text
    begin
        exit(RunOn('Card', Fill, State, Act, Read, KeyValue));
    end;

    // Page kind: Card (TestPage.RunPageBackgroundTask on a Card page), List, NoType (a page with no PageType property), EqCard,
    // EqList, EqPart (the page, or the CardPart of a host Card, enqueues the task itself in OnAfterGetCurrRecord).
    procedure RunOn(Page: Text; Fill: Text; State: Text; Act: Text; Read: Text; KeyValue: Code[20]): Text
    var
        First: Text;
    begin
        Setup(State, KeyValue);
        case Fill of
            'TG':
                First := TestRead(KeyValue, 'Get');
            'TF':
                First := TestRead(KeyValue, 'First');
            'W':
                First := WorkerRead(Page, KeyValue, Read);
            else
                First := '-';
        end;
        Perform(Act, KeyValue);
        exit(First + '|' + WorkerRead(Page, KeyValue, Read));
    end;

    local procedure Setup(State: Text; KeyValue: Code[20])
    var
        Row: Record "BgCache Row";
    begin
        Row.DeleteAll();
        Commit();
        Add(KeyValue + 'M', 10);
        if State = 'F' then
            Add(KeyValue, 1);
        Commit();
        if State = 'U' then
            Add(KeyValue, 1);
    end;

    local procedure Add(KeyValue: Code[20]; NewValue: Integer)
    var
        Row: Record "BgCache Row";
    begin
        Row.Code := KeyValue;
        Row.Value := NewValue;
        Row.Insert();
    end;

    local procedure Rename(OldKey: Code[20]; NewKey: Code[20])
    var
        Row: Record "BgCache Row";
    begin
        Row.Get(OldKey);
        Row.Rename(NewKey);
        Commit();
    end;

    local procedure Change(KeyValue: Code[20]; NewValue: Integer)
    var
        Row: Record "BgCache Row";
    begin
        Row.Get(KeyValue);
        Row.Value := NewValue;
        Row.Modify();
    end;

    local procedure Perform(Act: Text; KeyValue: Code[20])
    var
        Row: Record "BgCache Row";
    begin
        case Act of
            'commit':
                Commit();
            'nothing':
                ;
            'insL':
                begin
                    Add(KeyValue + 'L', 5);
                    Commit();
                end;
            'insL_nc':
                Add(KeyValue + 'L', 5);
            'modM':
                begin
                    Change(KeyValue + 'M', 11);
                    Commit();
                end;
            'insK':
                begin
                    Add(KeyValue, 2);
                    Commit();
                end;
            'insK_nc':
                Add(KeyValue, 2);
            'insL_insK':
                begin
                    Add(KeyValue + 'L', 5);
                    Commit();
                    Add(KeyValue, 2);
                end;
            'modK':
                begin
                    Change(KeyValue, 2);
                    Commit();
                end;
            'modK_nc':
                Change(KeyValue, 2);
            'delK':
                begin
                    Row.Get(KeyValue);
                    Row.Delete();
                    Commit();
                end;
            'delK_nc':
                begin
                    Row.Get(KeyValue);
                    Row.Delete();
                end;
            'modAll':
                begin
                    Row.ModifyAll(Value, 99);
                    Commit();
                end;
            'modAll_insK':
                begin
                    Row.ModifyAll(Value, 99);
                    Commit();
                    Add(KeyValue, 2);
                end;
            'delAll_insK':
                begin
                    Row.DeleteAll();
                    Commit();
                    Add(KeyValue, 2);
                end;
            'delM', 'delM_insK':
                begin
                    Row.Get(KeyValue + 'M');
                    Row.Delete();
                    Commit();
                    if Act = 'delM_insK' then
                        Add(KeyValue, 2);
                end;
            'renM', 'renM_insK':
                begin
                    Rename(KeyValue + 'M', KeyValue + 'R');
                    if Act = 'renM_insK' then
                        Add(KeyValue, 2);
                end;
            'modM_insK':
                begin
                    Change(KeyValue + 'M', 11);
                    Commit();
                    Add(KeyValue, 2);
                end;
            'renLtoK', 'renLtoK_renKtoL2', 'renLtoK_renKtoL2_insK', 'renLtoK_delK', 'renLtoK_delK_insK':
                begin
                    Add(KeyValue + 'L', 5);
                    Commit();
                    Rename(KeyValue + 'L', KeyValue);
                    if Act in ['renLtoK_renKtoL2', 'renLtoK_renKtoL2_insK'] then
                        Rename(KeyValue, KeyValue + 'Q');
                    if Act in ['renLtoK_delK', 'renLtoK_delK_insK'] then begin
                        Row.Get(KeyValue);
                        Row.Delete();
                        Commit();
                    end;
                    if Act in ['renLtoK_renKtoL2_insK', 'renLtoK_delK_insK'] then
                        Add(KeyValue, 2);
                end;
            'delAll':
                begin
                    Row.DeleteAll();
                    Commit();
                end;
        end;
    end;

    local procedure TestRead(KeyValue: Code[20]; Mode: Text): Text
    var
        Row: Record "BgCache Row";
        Found: Boolean;
    begin
        if Mode = 'Get' then
            Found := Row.Get(KeyValue)
        else begin
            Row.SetRange("Code", KeyValue);
            Found := Row.FindFirst();
        end;
        if Found then
            exit(Format(Row.Value));
        exit('missing');
    end;

    local procedure WorkerRead(Page: Text; KeyValue: Code[20]; Mode: Text): Text
    var
        Params: Codeunit "BgCache Params";
    begin
        case Page of
            'Card':
                exit(RunCard(KeyValue, Mode));
            'List':
                exit(RunList(KeyValue, Mode));
            'NoType':
                exit(RunNoType(KeyValue, Mode));
            'EqCard':
                begin
                    Params.Start(KeyValue, Mode);
                    OpenEqCard();
                end;
            'EqList':
                begin
                    Params.Start(KeyValue, Mode);
                    OpenEqList();
                end;
            'EqPart':
                begin
                    Params.Start(KeyValue, Mode);
                    OpenEqHost();
                end;
        end;
        exit(Params.Result());
    end;

    local procedure OpenEqCard()
    var
        Page: TestPage "BgCache EqCard";
    begin
        Page.OpenView();
        Page.Close();
    end;

    local procedure OpenEqList()
    var
        Page: TestPage "BgCache EqList";
    begin
        Page.OpenView();
        Page.Close();
    end;

    local procedure OpenEqHost()
    var
        Page: TestPage "BgCache EqHost";
    begin
        Page.OpenView();
        Page.Close();
    end;

    local procedure RunList(KeyValue: Code[20]; Mode: Text): Text
    var
        Page: TestPage "BgCache RunList";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Params.Add('Key', KeyValue);
        Params.Add('Mode', Mode);
        Page.OpenView();
        Results := Page.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Page.Close();
        Results.Get('Read', Value);
        exit(Value);
    end;

    local procedure RunNoType(KeyValue: Code[20]; Mode: Text): Text
    var
        Page: TestPage "BgCache RunNoType";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Params.Add('Key', KeyValue);
        Params.Add('Mode', Mode);
        Page.OpenView();
        Results := Page.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Page.Close();
        Results.Get('Read', Value);
        exit(Value);
    end;

    local procedure RunCard(KeyValue: Code[20]; Mode: Text): Text
    var
        Card: TestPage "BgCache Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Params.Add('Key', KeyValue);
        Params.Add('Mode', Mode);
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Card.Close();
        Results.Get('Read', Value);
        exit(Value);
    end;
}
