// CurrPage.Update in an action, while the part stands on a later line, in the shapes the runner refuses: the action ends with an error after a
// save that changed the link, the refresh ends with an error, and the action leaves more lines than one load. The texts are what BC gives.
page 80690 "NB SR Update Host"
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
            action(UpdateAddsLines)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Line: Record "NB SR Line";
                    I: Integer;
                begin
                    Log.Act();
                    for I := 101 to 119 do begin
                        Line."Line No." := I;
                        Line."Doc No." := Rec."Lines Of";
                        Line.Insert();
                    end;
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'x' then
            Rec."Lines Of" := 'D2';
    end;

    trigger OnAfterGetRecord()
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

codeunit 80690 "NB SR Round 14 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    // First in the codeunit: after a refused test the head flags it ran-after-refused-step.
    [Test]
    procedure SaveKeepsLink_UpdateThenError()
    var
        Host: TestPage "NB SR Update Host";
    begin
        OpenAndEdit(Host, 'y');
        asserterror Host.UpdateFail.Invoke();
        Check('r3 A E => 3 D1', Log.Take() + ' => ' + Host.Lines."Line No.".Value() + ' ' + Host.LinesOf.Value());
    end;

    [Test]
    procedure SaveChangesLink_UpdateThenError_AsMain()
    var
        Host: TestPage "NB SR Update Host";
    begin
        OpenAndEdit(Host, 'x');
        asserterror Host.UpdateFail.Invoke();
        Check('r3 A E => 3 D2', Log.Take() + ' => ' + Host.Lines."Line No.".Value() + ' ' + Host.LinesOf.Value());
    end;

    [Test]
    procedure SaveChangesLink_UpdateRefreshFails_AsMain()
    var
        Host: TestPage "NB SR Update Host";
        ErrorText: Text;
    begin
        OpenAndEdit(Host, 'x');
        asserterror Host.UpdateRefreshFails.Invoke();
        ErrorText := GetLastErrorText();
        Check('nine r3 A E', ErrorText + ' ' + Log.Take());
    end;

    [Test]
    procedure SaveKeepsLink_UpdateRefreshFails_AsMain()
    var
        Host: TestPage "NB SR Update Host";
        ErrorText: Text;
    begin
        OpenAndEdit(Host, 'y');
        asserterror Host.UpdateRefreshFails.Invoke();
        ErrorText := GetLastErrorText();
        Check('nine r3 A E', ErrorText + ' ' + Log.Take());
    end;

    [Test]
    procedure UpdateAddsLines_MoreThanOneLoad_AsMain()
    var
        Host: TestPage "NB SR Update Host";
    begin
        Open(Host);
        Host.UpdateAddsLines.Invoke();
        Check('r3 A E r3 r5 r101 r102 r103 r104 r105 r106 r107 r108 r109 r110 r111 r112 r113 r114 r115 r116 r117 r118 r3 r1 r3 r118 r119 => 3', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR Update Host"; NewDescr: Text)
    begin
        Open(Host);
        Host.Descr.SetValue(NewDescr);
        Log.Take();
    end;

    local procedure Open(var Host: TestPage "NB SR Update Host")
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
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
