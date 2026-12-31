// Round 5: an action that fails after it saved an edit of the host, and a host that walks past a record while the part has a
// page filter of several values. Every row keeps main's answer.

table 80604 "NB SR Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Descr; Text[30]) { }
        field(3; "Lines Of"; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A host without row triggers whose save changes the link when the test types D2 into Descr.
page 80670 "NB SR Fail Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('failed');
                end;
            }
            action(Quiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('');
                end;
            }
            action(Relink)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec."Lines Of" := 'D1';
                    Error('');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80604 "NB SR Round 5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure FailingAction_ChangedLink_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Check('15/25', Host);
    end;

    [Test]
    procedure FailingAction_SameLink_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('new');
        asserterror Host.Fail.Invoke();
        Check('10/20', Host);
    end;

    [Test]
    procedure EmptyError_ChangedLink_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Check('15/25', Host);
    end;

    [Test]
    procedure EmptyError_SameLink_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('new');
        Host.Quiet.Invoke();
        Check('10/20', Host);
    end;

    // The part was read by the save, so it shows the line that the action deletes before it fails.
    [Test]
    procedure FailingAction_DeletesTheFirstLine_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 15);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Check('15/25', Host);
    end;

    [Test]
    procedure EmptyError_DeletesTheFirstLine_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 15);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Check('15/25', Host);
    end;

    // The link is the one that was saved, not the one the action left on Rec.
    [Test]
    procedure EmptyError_ActionChangesTheLinkField_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Relink.Invoke();
        Check('15/25', Host);
    end;

    // Nothing of the failed action is left for the next action.
    [Test]
    procedure FailingActionTwice_AsMain()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        OpenOnLine30(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Host.Lines.Next();
        Host.Quiet.Invoke();
        Check('25/35', Host);
    end;

    // The page filter twin of TestFilterRange_HostWalksPastARow_AsMain.
    [Test]
    procedure PageRange_HostWalksPastARow_AsMain()
    var
        Host: TestPage "NB SR Rng4 Doc";
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Initialize(5, 0);
        Doc."No." := 'D0';
        Doc.Insert();
        for I := 1 to 5 do begin
            Line."Line No." := I * 10 + 1;
            Line."Doc No." := 'D0';
            Line.Insert();
        end;
        Commit();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(40);
        Host.GoToKey('D2');
        Host.GoToKey('D1');
        if Host.Lines."Line No.".Value() <> '20' then
            Error('OBS:%1;END', Host.Lines."Line No.".Value());
    end;

    local procedure Check(Lines: Text; var Host: TestPage "NB SR Fail Doc")
    var
        Actual: Text;
    begin
        Actual := Host.Lines."Line No.".Value();
        Host.Lines.Next();
        Actual += '/' + Host.Lines."Line No.".Value();
        if Actual <> Lines then
            Error('OBS:%1;END', Actual);
    end;

    local procedure OpenOnLine30(var Host: TestPage "NB SR Fail Doc"; LineToDelete: Integer)
    begin
        Initialize(5, LineToDelete);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(30);
    end;

    // D1 has 10, 20, .. and D2 has 15, 25, ..; H1 shows the lines of D1.
    local procedure Initialize(Lines: Integer; LineToDelete: Integer)
    var
        Doc: Record "NB SR Doc";
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Head.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        Head."No." := 'H1';
        Head."Lines Of" := 'D1';
        Head.Insert();
        for I := 1 to Lines do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            Line."Line No." := I * 10 + 5;
            Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(LineToDelete);
        Log.Take();
    end;
}
