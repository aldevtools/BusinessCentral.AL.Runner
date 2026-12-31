// Round 16: the first call in a part after a failed action, a chain of three parts, and Error('') without OnAction. The shapes
// are those of the local BC cells H0.k_F_1, H0.k_N_9, H1.k_F_1, H1.k_N_9, p_0_cm_CR and H0.t_NoA_q (review round 12).
page 80700 "NB SR Bare Lines"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 80701 "NB SR Curr Lines"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 80702 "NB SR First Call Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Bare Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Sub; "NB SR Bare Lines") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line No." = field("Line No."); }
            part(SubSub; "NB SR Bare Lines") { ApplicationArea = All; Provider = Sub; SubPageLink = "Line No." = field("Line No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Commit();
                    Error('boom');
                end;
            }
            action(NoCode) { ApplicationArea = All; }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;
}

pageextension 80703 "NB SR First Call Ext" extends "NB SR First Call Host"
{
    actions
    {
        modify(NoCode)
        {
            trigger OnAfterAction()
            begin
                Error('');
            end;
        }
    }
}

page 80704 "NB SR First Call Curr Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Curr Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Commit();
                    Error('boom');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;
}

codeunit 80700 "NB SR Round 16 Tests"
{
    Subtype = Test;

    [Test]
    procedure CommitThenError_FirstAndNextAreUsedUpByTheLoad()
    var
        Host: TestPage "NB SR First Call Host";
        First: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Host.Lines.First();
        First := Host.Lines."Line No.".Value();
        Host.Close();
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Host.Lines.Next();
        Check('4 4', First + ' ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure CommitThenError_CurrRecordPart_LoadsFromTheLineTheMoveReached()
    var
        Host: TestPage "NB SR First Call Curr Host";
        First: Text;
    begin
        OpenAndEditCurr(Host);
        asserterror Host.CommitFail.Invoke();
        Host.Lines.First();
        First := Host.Lines."Line No.".Value();
        Host.Close();
        OpenAndEditCurr(Host);
        asserterror Host.CommitFail.Invoke();
        Host.Lines.Next();
        Check('2 6', First + ' ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure CommitThenError_ReadOfTheThirdPartLoadsTheChain()
    var
        Host: TestPage "NB SR First Call Host";
        Third: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Third := Host.SubSub."Line No.".Value();
        Check('4 4 4', Third + ' ' + Host.Sub."Line No.".Value() + ' ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure NoOnAction_ExtensionTriggerEmptyError_LoadsTheNewLink()
    var
        Host: TestPage "NB SR First Call Host";
    begin
        OpenAndEdit(Host);
        Host.NoCode.Invoke();
        Check('4', Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure CommitThenError_LastLoadsOnlyWhereTheSaveDidBefore()
    var
        Host: TestPage "NB SR First Call Host";
        RowsHost: TestPage "NB SR First Call Curr Host";
        Bare: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Host.Lines.Last();
        Bare := Host.Lines."Line No.".Value();
        Host.Close();
        // This host has a row trigger: its save before the action loads no part, so Last stays on the old link.
        OpenAndEditCurr(RowsHost);
        asserterror RowsHost.CommitFail.Invoke();
        RowsHost.Lines.Last();
        Check('6 5', Bare + ' ' + RowsHost.Lines."Line No.".Value());
    end;

    [Test]
    procedure CommitThenError_FindFirstFieldLoadsOnlyWhereTheSaveDidBefore()
    var
        Host: TestPage "NB SR First Call Host";
        RowsHost: TestPage "NB SR First Call Curr Host";
        Bare: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Bare := Format(Host.Lines.FindFirstField("Line No.", 6)) + ' ' + Host.Lines."Line No.".Value();
        Host.Close();
        OpenAndEditCurr(RowsHost);
        asserterror RowsHost.CommitFail.Invoke();
        Check('Yes 6 No 3', Bare + ' ' + Format(RowsHost.Lines.FindFirstField("Line No.", 6)) + ' ' + RowsHost.Lines."Line No.".Value());
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR First Call Host")
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
    end;

    local procedure OpenAndEditCurr(var Host: TestPage "NB SR First Call Curr Host")
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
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
    end;
}
