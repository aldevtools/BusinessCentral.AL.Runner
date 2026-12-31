// CurrPage.Update and then an error in an action of a host without row triggers that began with an unsaved edit, while the part stands on a
// later line; and a refresh that fails in OnAfterGetCurrRecord, which the runner refuses.
page 80695 "NB SR Bare Update Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field(LinesOf; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdateFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    CurrPage.Update(false);
                    Error('boom');
                end;
            }
            action(UpdateStop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    CurrPage.Update(false);
                    Error('');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'x' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80696 "NB SR Curr Update Host"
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
            action(UpdateRefreshFails)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    FailNext := true;
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        if FailNext then begin
            FailNext := false;
            Error('nine');
        end;
    end;

    var
        Log: Codeunit "NB SR Log";
        FailNext: Boolean;
}

codeunit 80695 "NB SR Round 15 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure DirtyBareHost_SaveKeepsLink_UpdateThenError()
    var
        Host: TestPage "NB SR Bare Update Host";
    begin
        OpenAndEdit(Host, 'y');
        asserterror Host.UpdateFail.Invoke();
        Check('r3 A E => 3 D1', Log.Take() + ' => ' + Host.Lines."Line No.".Value() + ' ' + Host.LinesOf.Value());
    end;

    [Test]
    procedure DirtyBareHost_SaveKeepsLink_UpdateThenEmptyError()
    var
        Host: TestPage "NB SR Bare Update Host";
    begin
        OpenAndEdit(Host, 'y');
        Host.UpdateStop.Invoke();
        Check('r3 A E r3 r5 r3 r1 => 3 D1', Log.Take() + ' => ' + Host.Lines."Line No.".Value() + ' ' + Host.LinesOf.Value());
    end;

    [Test]
    procedure DirtyBareHost_SaveChangesLink_UpdateThenError()
    var
        Host: TestPage "NB SR Bare Update Host";
    begin
        OpenAndEdit(Host, 'x');
        asserterror Host.UpdateFail.Invoke();
        Check('r3 A E => 3 D2', Log.Take() + ' => ' + Host.Lines."Line No.".Value() + ' ' + Host.LinesOf.Value());
    end;

    [Test]
    procedure RefreshFailsInCurrRecord_AsMain()
    var
        Host: TestPage "NB SR Curr Update Host";
        ErrorText: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Log.Take();
        asserterror Host.UpdateRefreshFails.Invoke();
        ErrorText := GetLastErrorText();
        Check('nine r3 A E', ErrorText + ' ' + Log.Take());
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR Bare Update Host"; NewDescr: Text)
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue(NewDescr);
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
