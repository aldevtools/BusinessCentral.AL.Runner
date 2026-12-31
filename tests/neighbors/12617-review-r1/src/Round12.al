// The action after the test typed the link field of the host (the part opened by the new link then already), the load after an action of a host with
// OnFindRecord, and the load after Error('').
table 80670 "NB SR Link Doc"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Lines Of"; Code[10]) { }
        field(3; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 80670 "NB SR Link Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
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
            action(ActUpdate)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    CurrPage.Update(false);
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
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H');
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80671 "NB SR Find Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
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
            action(Quiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('');
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80670 "NB SR Round 12 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure TestTypesLinkField_Action_PartOpensInNewLink()
    var
        Host: TestPage "NB SR Link Host";
    begin
        OpenAndEdit(Host);
        Host.Act.Invoke();
        Check('H A E H H r2 r4 r6 r2 => 2', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure TestTypesLinkField_ActionWithUpdate_PartOpensInNewLink()
    var
        Host: TestPage "NB SR Link Host";
    begin
        OpenAndEdit(Host);
        Host.ActUpdate.Invoke();
        Check('H A E H H r2 r4 r6 r2 => 2', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure TestTypesLinkField_EmptyError_PartOpensInNewLink()
    var
        Host: TestPage "NB SR Link Host";
    begin
        OpenAndEdit(Host);
        Host.Quiet.Invoke();
        Log.Take();
        Check('2', Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure FindHost_Action_LoadsPartAgain()
    var
        Host: TestPage "NB SR Find Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Log.Take();
        Host.Act.Invoke();
        Check('r3 A E r3 r5 r3 r1 => 3', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure FindHost_FirstLine_LoadsPartAgain()
    var
        Host: TestPage "NB SR Find Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Log.Take();
        Host.Act.Invoke();
        Check('A E r1 r3 r5 r1 => 1', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure FindHost_EmptyError_LoadsPartAgain()
    var
        Host: TestPage "NB SR Find Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Log.Take();
        Host.Quiet.Invoke();
        Check('r3 A E r3 r5 r3 r1 => 3', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR Link Host")
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host."Lines Of".SetValue('D2');
        Log.Take();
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
        Doc."No." := 'D2';
        Doc."Lines Of" := 'D2';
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
