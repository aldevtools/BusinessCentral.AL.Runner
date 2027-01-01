// The save before an action changes the link of the part (the host's OnModifyRecord sets the link field), and the action ends without an error.
page 80680 "NB SR Modify Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80680 "NB SR Round 13 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure SaveChangesLink_Action_LandsFromHeldLine()
    var
        Host: TestPage "NB SR Modify Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
        Log.Take();
        Host.Act.Invoke();
        Check('r3 A E r4 r6 r4 r2 => 4', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('OBS:%1;END', Actual);
    end;

    // D1 has 1, 3, 5 and D2 has 2, 4, 6.
    local procedure Initialize()
    var
        Doc: Record "NB SR Link Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc."Lines Of" := 'D1';
        Doc.Insert();
        for I := 1 to 6 do begin
            Line."Line No." := I;
            if I mod 2 = 1 then
                Line."Doc No." := 'D1'
            else
                Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
    end;
}
