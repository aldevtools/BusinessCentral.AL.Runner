// Review round 2 of the Record.SetView malformed-view change (corpus PR 1838, record/views/SetViewMalformed.al).
// A raising view inside a TestPage action: under a used TryFunction (the runner sets the try aside for the page
// operation, but it still traps the error) it keeps main's result; under asserterror alone it is served.

table 91600 "NSR2 Job"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 91601 "NSR2 Job Card"
{
    PageType = Card;
    SourceTable = "NSR2 Job";
    layout { area(Content) { field("Code"; Rec."Code") { } } }
    actions
    {
        area(Processing)
        {
            action(BadView)
            {
                trigger OnAction()
                var
                    Job: Record "NSR2 Job";
                begin
                    Job.SetView('WHERE()');
                end;
            }
        }
    }
}

codeunit 91602 "NSR2 Tests"
{
    Subtype = Test;

    [TryFunction]
    local procedure TryInvoke(var TP: TestPage "NSR2 Job Card")
    begin
        TP.BadView.Invoke();
    end;

    // A used TryFunction around a TestPage action whose trigger gives SetView a raising view: keeps main's result.
    [Test]
    procedure TestPageActionInUsedTry()
    var
        TP: TestPage "NSR2 Job Card";
    begin
        TP.OpenEdit();
        if TryInvoke(TP) then
            Error('no error');
        if GetLastErrorText() <> 'Invalid expression of type: table view.\WHERE()' then
            Error('text %1', GetLastErrorText());
        TP.Close();
    end;

    // The same action under asserterror, with no TryFunction running: served.
    [Test]
    procedure TestPageActionAssertError()
    var
        TP: TestPage "NSR2 Job Card";
    begin
        TP.OpenEdit();
        asserterror TP.BadView.Invoke();
        if GetLastErrorText() <> 'Invalid expression of type: table view.\WHERE()' then
            Error('text %1', GetLastErrorText());
    end;
}
