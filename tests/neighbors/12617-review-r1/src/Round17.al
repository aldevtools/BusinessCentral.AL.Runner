// An action ends with Error() after the save before it changed the link of the part: the values the test reads afterwards. Hosts
// without row triggers, one part: without row triggers, and with OnAfterGetRecord alone.
page 80710 "NB SR One Bare Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Amount Bare") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteCommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Writer.Run();
                    Commit();
                    Error('boom');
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
        Writer: Codeunit "NB SR Amount Writer";
}

page 80711 "NB SR One Read Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Amount Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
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
                    Error('boom');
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

codeunit 80710 "NB SR Round 17 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure ValuesOnly_ReadPart_ActionFails()
    var
        Host: TestPage "NB SR One Read Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(30);
        Host.Descr.SetValue('x');
        asserterror Host.Fail.Invoke();
        Check('20/20', Host.Lines."Line No.".Value() + '/' + Host.Lines.Amount.Value());
    end;

    [Test]
    procedure ValuesOnly_BarePart_InsertsBeforeThenFails()
    var
        Host: TestPage "NB SR One Bare Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(30);
        Host.Descr.SetValue('x');
        asserterror Host.WriteCommitFail.Invoke();
        Check('20/20', Host.Lines."Line No.".Value() + '/' + Host.Lines.Amount.Value());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('OBS:%1;END', Actual);
    end;

    // D1 has 10, 30, 50, D2 has 20, 40, 60.
    local procedure Initialize()
    var
        Doc: Record "NB SR Link Doc";
        Line: Record "NB SR Amount Line";
        LineNo: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc."Lines Of" := 'D1';
        Doc.Insert();
        for LineNo := 1 to 6 do begin
            Line."Line No." := LineNo * 10;
            if LineNo mod 2 = 1 then
                Line."Doc No." := 'D1'
            else
                Line."Doc No." := 'D2';
            Line.Amount := Line."Line No.";
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
    end;
}
