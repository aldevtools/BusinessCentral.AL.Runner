// Round 9: an error around a host action after a save that kept the load of the part back. Every test fails on purpose with
// what it saw ("expected [] got [..]"), and neighbor-diff compares that text between main and the head. The step is read as
// "error of the step|host Descr|shown line|first lines the part read|lines after Next". Main reads the part in the save, the
// head at the end of the action, so the order of the reads is not part of the value. Descr D2 makes the save change the link
// from D1 to D2. The rules are the round 9 cells of corpus PR 3123.
codeunit 80611 "NB SR Nine"
{
    SingleInstance = true;

    var
        Mode: Text;
        Reads: Integer;

    procedure Arm(Value: Text)
    begin
        Mode := Value;
        Reads := 0;
    end;

    procedure FirstReads(): Integer
    begin
        exit(Reads);
    end;

    // P in the mode raises an error with a text, Q an empty one.
    procedure Fail(Place: Text)
    begin
        if Mode = Place + 'P' then
            Error('nine');
        if Mode = Place + 'Q' then
            Error('');
    end;

    procedure Read(LineNo: Integer)
    begin
        if LineNo in [10, 15] then
            Reads += 1;
    end;

    procedure ReadAgain()
    begin
        if Mode = 'ARMED' then begin
            Mode := '';
            Error('nine');
        end;
        if Mode = 'ARMEDQ' then begin
            Mode := '';
            Error('');
        end;
    end;

    // Mode 'HG'/'HC' plus P or Q arms at the action; the named host trigger raises on its next run.
    procedure HostRead(Which: Text)
    begin
        if Mode = 'ARMH' + Which + 'P' then begin
            Mode := '';
            Error('nine');
        end;
        if Mode = 'ARMH' + Which + 'Q' then begin
            Mode := '';
            Error('');
        end;
    end;

    procedure Reload()
    begin
        if Mode in ['HGP', 'HGQ', 'HCP', 'HCQ'] then
            Mode := 'ARM' + Mode;
        if Mode = 'RELOAD' then
            Mode := 'ARMED';
        if Mode = 'RELOADQ' then
            Mode := 'ARMEDQ';
    end;
}

page 80690 "NB SR Nine Part"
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

    trigger OnAfterGetRecord()
    begin
        Nine.ReadAgain();
        Nine.Read(Rec."Line No.");
    end;

    var
        Nine: Codeunit "NB SR Nine";
}

page 80691 "NB SR Nine Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Nine Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Bare) { ApplicationArea = All; }
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Nine.Reload();
                    Nine.Fail('O');
                end;
            }
            action(Change)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Descr := 'AFTER';
                end;
            }
            action(ChangeAndDelete)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Line: Record "NB SR Line";
                begin
                    Line.DeleteAll();
                    Rec.Descr := 'AFTER';
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
        if Rec.Descr = 'AFTER' then
            Nine.Fail('M');
    end;

    var
        Nine: Codeunit "NB SR Nine";
}

pageextension 80691 "NB SR Nine Doc Ext" extends "NB SR Nine Doc"
{
    actions
    {
        modify(Bare)
        {
            trigger OnBeforeAction()
            begin
                Nine.Fail('B');
            end;

            trigger OnAfterAction()
            begin
                Nine.Fail('A');
            end;
        }
        modify(Work)
        {
            trigger OnBeforeAction()
            begin
                Nine.Fail('B');
            end;

            trigger OnAfterAction()
            begin
                Nine.Fail('A');
            end;
        }
    }

    var
        Nine: Codeunit "NB SR Nine";
}

page 80692 "NB SR Nine Titled"
{
    PageType = Document;
    SourceTable = "NB SR Head";
    Caption = 'Nine with a caption';

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Nine Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Nine.Reload();
                end;
            }
        }
    }

    var
        Nine: Codeunit "NB SR Nine";
}

// Host row triggers that raise after the action ran: "page has to close" (cells `RWork_HC_P_N`, `RWork_HG_Q_N`).
page 80693 "NB SR Nine Triggers"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Nine Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Nine.Reload();
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
    end;

    trigger OnAfterGetRecord()
    begin
        Nine.HostRead('G');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Nine.HostRead('C');
    end;

    var
        Nine: Codeunit "NB SR Nine";
}

codeunit 80612 "NB SR Round 9 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bare_Before_Error_SameLink()
    begin
        Run('S', 'BP', 'Bare', '');
    end;

    [Test]
    procedure Bare_Before_Error_NewLink()
    begin
        Run('D2', 'BP', 'Bare', '');
    end;

    [Test]
    procedure Bare_Before_EmptyError_SameLink()
    begin
        Run('S', 'BQ', 'Bare', '');
    end;

    [Test]
    procedure Bare_Before_EmptyError_NewLink()
    begin
        Run('D2', 'BQ', 'Bare', '');
    end;

    [Test]
    procedure Bare_After_Error_SameLink()
    begin
        Run('S', 'AP', 'Bare', '');
    end;

    [Test]
    procedure Bare_After_Error_NewLink()
    begin
        Run('D2', 'AP', 'Bare', '');
    end;

    [Test]
    procedure Bare_After_EmptyError_SameLink()
    begin
        Run('S', 'AQ', 'Bare', '');
    end;

    [Test]
    procedure Bare_After_EmptyError_NewLink()
    begin
        Run('D2', 'AQ', 'Bare', '');
    end;

    [Test]
    procedure Work_Before_Error_NewLink()
    begin
        Run('D2', 'BP', 'Work', '');
    end;

    [Test]
    procedure Work_After_EmptyError_NewLink()
    begin
        Run('D2', 'AQ', 'Work', '');
    end;

    [Test]
    procedure SaveAfter_Error_SameLink()
    begin
        Run('S', 'MP', 'Change', '');
    end;

    [Test]
    procedure SaveAfter_Error_NewLink()
    begin
        Run('D2', 'MP', 'Change', '');
    end;

    [Test]
    procedure SaveAfter_EmptyError_NewLink()
    begin
        Run('D2', 'MQ', 'Change', '');
    end;

    [Test]
    procedure SaveAfter_Error_ActionDeletedLines()
    begin
        Run('D2', 'MP', 'ChangeAndDelete', '');
    end;

    [Test]
    procedure PartReadAfter_Error_SameLink()
    begin
        Run('S', 'RELOAD', 'Work', '');
    end;

    [Test]
    procedure PartReadAfter_Error_NewLink()
    begin
        Run('D2', 'RELOAD', 'Work', '');
    end;

    [Test]
    procedure Work_Action_Error_NewLink()
    begin
        Run('D2', 'OP', 'Work', '');
    end;

    [Test]
    procedure Work_Action_EmptyError_NewLink()
    begin
        Run('D2', 'OQ', 'Work', '');
    end;

    [Test]
    procedure SaveAfter_EmptyError_SameLink()
    begin
        Run('S', 'MQ', 'Change', '');
    end;

    [Test]
    procedure PartReadAfter_EmptyError_NewLink()
    begin
        Run('D2', 'RELOADQ', 'Work', '');
    end;

    [Test]
    procedure PartReadAfter_Error_CaptionedHost()
    var
        Host: TestPage "NB SR Nine Titled";
        Got: Text;
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('S');
        Nine.Arm('RELOAD');
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText();
        Nine.Arm('');
        Error('got [%1] then [%2]', Got, Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure HostGet_Error_NewLink()
    begin
        RunTriggers('HGP');
    end;

    [Test]
    procedure HostGet_EmptyError_NewLink()
    begin
        RunTriggers('HGQ');
    end;

    [Test]
    procedure HostCurr_Error_NewLink()
    begin
        RunTriggers('HCP');
    end;

    [Test]
    procedure HostCurr_EmptyError_NewLink()
    begin
        RunTriggers('HCQ');
    end;

    local procedure RunTriggers(Mode: Text)
    var
        Host: TestPage "NB SR Nine Triggers";
        Got: Text;
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('D2');
        Nine.Arm(Mode);
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText();
        Nine.Arm('');
        Error('got [%1] then [%2]', Got, Host.Lines."Line No.".Value());
    end;

    local procedure Run(Value: Text; Mode: Text; Step: Text; Expected: Text)
    var
        Host: TestPage "NB SR Nine Doc";
        Got: Text;
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue(Value);
        Nine.Arm(Mode);
        asserterror
        begin
            case Step of
                'Bare':
                    Host.Bare.Invoke();
                'Work':
                    Host.Work.Invoke();
                'Change':
                    Host.Change.Invoke();
                'ChangeAndDelete':
                    Host.ChangeAndDelete.Invoke();
            end;
            Error('no error');
        end;
        Got := GetLastErrorText() + '|' + Format(Nine.FirstReads());
        Nine.Arm('');
        Got += '|' + Host.Descr.Value() + '|' + Host.Lines."Line No.".Value();
        // Main refuses Next after a failed save and after the failed read of the part.
        if (Step in ['Bare', 'Work']) and not (Mode in ['RELOAD', 'RELOADQ']) then begin
            if Host.Lines.Next() then;
            Got += '|' + Host.Lines."Line No.".Value();
        end;
        if Got <> Expected then
            Error('expected [%1] got [%2]', Expected, Got);
    end;

    // H1 links D1 with lines 10, 20 and 30; D2 has 15, 25 and 35.
    local procedure Data()
    var
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head."Lines Of" := 'D1';
        Head.Insert();
        for I := 1 to 3 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            Line."Line No." := I * 10 + 5;
            Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Nine.Arm('');
    end;

    var
        Nine: Codeunit "NB SR Nine";
}
