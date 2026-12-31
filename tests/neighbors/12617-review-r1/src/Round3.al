// A host without row triggers, and an action of it without OnAction whose page extension updates the page.
page 80630 "NB SR Bare Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Bare) { ApplicationArea = All; }
            action(Upd)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

pageextension 80630 "NB SR Bare Doc Ext" extends "NB SR Bare Doc"
{
    actions
    {
        modify(Bare)
        {
            trigger OnBeforeAction()
            begin
                Log.Act();
                CurrPage.Update(false);
            end;
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

// The same action on a host with row triggers.
page 80631 "NB SR Rows Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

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
            action(Bare) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

pageextension 80631 "NB SR Rows Doc Ext" extends "NB SR Rows Doc"
{
    actions
    {
        modify(Bare)
        {
            trigger OnBeforeAction()
            begin
                Log.Act();
                CurrPage.Update(false);
            end;
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

// Both part triggers, for the filters a test sets; a second part hangs on it in a descending view.
page 80632 "NB SR Filtered Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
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

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80633 "NB SR Sorted Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                SubPageView = sorting("Doc No.", "Line No.");
            }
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
    var
        Log: Codeunit "NB SR Log";
}

page 80634 "NB SR Provider Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(Sub; "NB SR Read 2")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Doc No." = field("Doc No.");
                SubPageView = order(descending);
            }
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

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80602 "NB SR Round 3 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    // NoRows_CtlF_dirty: an action on an unsaved edit keeps main's answer. First: main flags every test after a refused one.
    [Test]
    procedure DirtyBareHost_ReadsLineOnce_AsMain()
    var
        Host: TestPage "NB SR Bare Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('x');
        Log.Take();
        Host.Upd.Invoke();
        Check('r10 r20 r30 r10 A E r10 r20 r30 r10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // BC has another answer for the second action (round 9 cells RWork_HG_*), so it keeps main's too.
    [Test]
    procedure DirtyBareHost_SecondAction_AsMain()
    var
        Host: TestPage "NB SR Bare Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('x');
        Host.Upd.Invoke();
        Log.Take();
        Host.Bare.Invoke();
        Check('A E', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // NoRows_NBF
    [Test]
    procedure ActionWithoutOnAction_BareHost_ReadsLineBeforeAction()
    var
        Host: TestPage "NB SR Bare Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Bare.Invoke();
        Check('r20 A E r20 r30 r20 r10', Log.Take(), '20', Host.Lines."Line No.".Value());
    end;

    // NoRows_NBF_del
    [Test]
    procedure ActionWithoutOnAction_BareHost_DeletedLine()
    var
        Host: TestPage "NB SR Bare Doc";
    begin
        Initialize(20, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Bare.Invoke();
        Check('r20 A E r10 r10 r30 r10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // Once the host has left that row, an action is served again.
    [Test]
    procedure DirtyBareHost_ActionAfterHostLeftRow()
    var
        Host: TestPage "NB SR Bare Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Descr.SetValue('x');
        Host.Bare.Invoke();
        Host.GoToKey('D2');
        Host.Lines.GoToKey(25);
        Log.Take();
        Host.Bare.Invoke();
        Check('r25 A E r25 r35 r25 r15', Log.Take(), '25', Host.Lines."Line No.".Value());
    end;

    // Rows_NBF: stays refused.
    [Test]
    procedure ActionWithoutOnAction_HostWithRowTriggers_AsMain()
    var
        Host: TestPage "NB SR Rows Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Bare.Invoke();
        Check('', Log.Take(), '', Host.Lines."Line No.".Value());
    end;

    // kRng_pre_del: the line shown after a delete under a range.
    [Test]
    procedure TestFilterRange_Action_DeletedLine_ShowsPrevious()
    var
        Host: TestPage "NB SR Filtered Doc";
    begin
        Initialize(30, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '10..30');
        Host.Lines.GoToKey(30);
        Host.Act.Invoke();
        Check('', '', '20', Host.Lines."Line No.".Value());
    end;

    // kLst_pre_none: a list keeps the line.
    [Test]
    procedure TestFilterList_Action_KeepsLine()
    var
        Host: TestPage "NB SR Filtered Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '10|30');
        Host.Lines.GoToKey(30);
        Host.Act.Invoke();
        Check('', '', '30', Host.Lines."Line No.".Value());
    end;

    // Not a cell of its own, a chain: the host moves (GoToKey) and the part finds from the line it holds, as cells
    // kRng_pre_next and kRng_pre_prev measured for Next and Previous. kRng_pre_goto itself stays wrong (issue 12665).
    // The trace of this chain is not measured, so only the shown line is checked.
    [Test]
    procedure TestFilterRange_HostMove()
    var
        Host: TestPage "NB SR Filtered Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '15..30');
        Host.Lines.GoToKey(30);
        Log.Take();
        Host.GoToKey('D2');
        Check('', '', '25', Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure TestFilterNotEqual_HostMove_LandsFromHeldLine()
    var
        Host: TestPage "NB SR Filtered Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '<>20');
        Host.Lines.GoToKey(30);
        Host.GoToKey('D2');
        Check('', '', '35', Host.Lines."Line No.".Value());
    end;

    // Past one load of lines: main's answer.
    [Test]
    procedure LongPart_HostMove_AsMain()
    var
        Host: TestPage "NB SR Filtered Doc";
    begin
        Initialize(0, 30);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(250);
        Log.Take();
        Host.GoToKey('D2');
        Check(
            'CD1 CD2 r15 r25 r35 r45 r55 r65 r75 r85 r95 r105 r115 r125 r135 r145 r155 r165 r175 r185 r195 r205 r15 c15',
            Log.Take(), '15', Host.Lines."Line No.".Value());
    end;

    // VW_a00_b00
    [Test]
    procedure SortedViewOneLine_Action()
    var
        Host: TestPage "NB SR Sorted Doc";
    begin
        Initialize(0, 1);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(10);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r10 r10 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // P_desc: the Lines part keeps its line, as BC does. The Provider part in a descending view shows main's line (issue
    // 12648; BC shows another line in the P_desc cells).
    [Test]
    procedure DescendingProviderPart_Action_SubAsMain()
    var
        Host: TestPage "NB SR Provider Doc";
    begin
        Initialize(0, 3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r20 r30 r20 r10 r20 r20 c20', Log.Take(), '10', Host.Sub."Line No.".Value());
    end;

    local procedure Check(Trace: Text; ActualTrace: Text; LineNo: Text; ActualLineNo: Text)
    begin
        if (Trace <> ActualTrace) or (LineNo <> ActualLineNo) then
            Error('OBS:%1 => %2;END', ActualTrace, ActualLineNo);
    end;

    // D1 has 10, 20, .. and D2 has 15, 25, ..
    local procedure Initialize(LineToDelete: Integer; Lines: Integer)
    var
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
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
