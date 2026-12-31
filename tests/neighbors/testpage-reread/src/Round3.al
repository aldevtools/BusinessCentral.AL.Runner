// Review round 3: a raising OnModifyRecordEvent subscriber, parts on the gone list row, a request page or report run of
// the table's modify code in the save beside another page's action, and OK after such a save.
table 86680 "R3 Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[30]) { }
        field(3; Must; Text[30]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnModify()
    var
        Log: Codeunit "R3 Log";
    begin
        Log.Add('modify');
        if Log.Is(4) then
            if Report.RunRequestPage(Report::"R3 Report") = '' then;
        if Log.Is(7) then
            Report.RunModal(Report::"R3 Report");
        if Log.Is(8) then
            TestField(Must);
    end;
}

codeunit 86680 "R3 Log"
{
    SingleInstance = true;

    var
        T: Text;
        Kind: Integer;

    procedure Add(S: Text)
    begin
        T += S + ' ';
    end;

    procedure Take() R: Text
    begin
        R := T.TrimEnd();
        T := '';
    end;

    procedure Arm(NewKind: Integer)
    begin
        Kind := NewKind;
        T := '';
    end;

    procedure Is(Asked: Integer): Boolean
    begin
        exit(Asked = Kind);
    end;

    procedure Raise0()
    var
        Row: Record "R3 Row";
    begin
        if Kind = 1 then
            Error('boom');
        if Kind = 2 then
            Row.TestField(Must);
    end;
}

report 86680 "R3 Report"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}

codeunit 86681 "R3 Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"R3 Sub Card", OnModifyRecordEvent, '', false, false)]
    local procedure Card(var Rec: Record "R3 Row")
    var
        Log: Codeunit "R3 Log";
    begin
        Log.Add('sub');
        Log.Raise0();
    end;

    [EventSubscriber(ObjectType::Page, Page::"R3 Sub List", OnModifyRecordEvent, '', false, false)]
    local procedure List(var Rec: Record "R3 Row")
    var
        Log: Codeunit "R3 Log";
    begin
        Log.Add('sub');
        Log.Raise0();
    end;
}

page 86680 "R3 Sub Card"
{
    PageType = Card;
    SourceTable = "R3 Row";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Txt; Rec.Txt) { ApplicationArea = All; } } }
}

page 86681 "R3 Sub List"
{
    PageType = List;
    SourceTable = "R3 Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } field(Txt; Rec.Txt) { ApplicationArea = All; } } } }
}

page 86682 "R3 Card"
{
    PageType = Card;
    SourceTable = "R3 Row";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Txt; Rec.Txt) { ApplicationArea = All; } } }
}

page 86683 "R3 Other"
{
    PageType = Card;
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Log: Codeunit "R3 Log";
                begin
                    Log.Add('action');
                end;
            }
        }
    }
}

page 86684 "R3 Part1"
{
    PageType = ListPart;
    SourceTable = "R3 Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R3 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('1G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('1C' + Rec."No.");
    end;
}

page 86685 "R3 Part2"
{
    PageType = ListPart;
    SourceTable = "R3 Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R3 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('2G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('2C' + Rec."No.");
    end;
}

page 86686 "R3 Parts2"
{
    PageType = List;
    SourceTable = "R3 Row";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(P1; "R3 Part1") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
            part(P2; "R3 Part2") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R3 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

codeunit 86682 "R3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "R3 Log";

    // M02CardTestField
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Subscriber_Card_TestField()
    var
        C: TestPage "R3 Sub Card";
        O: TestPage "R3 Other";
    begin
        Rows();
        C.OpenEdit();
        C.GoToKey('A');
        O.OpenEdit();
        Log.Arm(2);
        C.Txt.SetValue('typed');
        O.Act.Invoke();
        Same('sub action', Log.Take());
        Same('1', Format(C.ValidationErrorCount()));
        C.Close();
        Same('sub', Log.Take());
        Same('a', Stored());
    end;

    // M04ListError
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Subscriber_List_Error()
    var
        L: TestPage "R3 Sub List";
        O: TestPage "R3 Other";
    begin
        Rows();
        L.OpenEdit();
        O.OpenEdit();
        Log.Arm(1);
        L.Txt.SetValue('typed');
        O.Act.Invoke();
        Same('sub action', Log.Take());
        Same('1', Format(L.ValidationErrorCount()));
        L.Close();
        Same('', Log.Take());
        Same('a', Stored());
    end;

    // G01MiddleGone2PartsView
    [Test]
    procedure GoneRow_TwoParts_View()
    var
        P: TestPage "R3 Parts2";
        Row: Record "R3 Row";
    begin
        Rows();
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Log.Take();
        P.View().Invoke();
        Same('GA GA CA 1GA 1GA 1CA 2GA 2GA 2CA GA CA GA CA', Log.Take());
        Same('A', P."No.".Value());
    end;

    // RR_N_O_nowrite
    [Test]
    procedure RequestPage_NoHandler_OtherPage()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
    begin
        Edit(P, O, 4);
        O.Act.Invoke();
        Same('modify action', Log.Take());
        Same('1', Format(P.ValidationErrorCount()));
        P.Close();
        Same('', Log.Take());
        Same('a', Stored());
    end;

    [Test]
    procedure RunModal_OtherPage()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
    begin
        Edit(P, O, 7);
        O.Act.Invoke();
        O.Act.Invoke();
        Same('modify action action', Log.Take());
        P.Close();
        Same('', Log.Take());
        Same('a', Stored());
    end;

    // A request page handler is bound: not measured. Records what runs, to compare with main.
    [Test]
    [HandlerFunctions('ReportHandler')]
    procedure RequestPage_Handler_OtherPage()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
        R: Text;
    begin
        Edit(P, O, 4);
        O.Act.Invoke();
        O.Act.Invoke();
        R := Log.Take();
        ClearLastError();
        asserterror
        begin
            P.Close();
            Error('closed');
        end;
        Same('', R + '|' + GetLastErrorText() + '|' + Log.Take() + '|' + Stored());
        Commit();
        if Report.RunRequestPage(Report::"R3 Report") = '' then;
    end;

    // BC: a SetValue after the held run saves nothing (cell SetRunModalAlways). Main stores 'again'.
    [Test]
    procedure SetValue_AfterStoppedRun()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
    begin
        Edit(P, O, 7);
        O.Act.Invoke();
        Log.Arm(0);
        P.Txt.SetValue('again');
        P.Close();
        Same('', Log.Take());
        Same('a', Stored());
    end;

    // OK after a held TestField of the table: not measured. OK closes without an error, as on main; OnModify runs once
    // more than on main, because the held error was raised by a save before the action.
    [Test]
    procedure OK_AfterHeldTestField()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
        R: Text;
    begin
        Edit(P, O, 8);
        O.Act.Invoke();
        ClearLastError();
        if TryOK(P) then
            R := 'closed'
        else
            R := GetLastErrorText();
        Same('', R + '|' + Log.Take() + '|' + Stored());
    end;

    // OK after a stopped report run: not measured. OK closes without an error, as on main; OnModify runs before the action.
    [Test]
    procedure OK_AfterStoppedRun()
    var
        P: TestPage "R3 Card";
        O: TestPage "R3 Other";
        R: Text;
    begin
        Edit(P, O, 7);
        O.Act.Invoke();
        ClearLastError();
        if TryOK(P) then
            R := 'closed'
        else
            R := GetLastErrorText();
        Same('', R + '|' + Log.Take() + '|' + Stored());
    end;

    [RequestPageHandler]
    procedure ReportHandler(var R: TestRequestPage "R3 Report")
    begin
        R.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryOK(var P: TestPage "R3 Card")
    begin
        P.OK().Invoke();
    end;

    local procedure Edit(var P: TestPage "R3 Card"; var O: TestPage "R3 Other"; Kind: Integer)
    begin
        Rows();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey('A');
        P.Txt.SetValue('typed');
        Log.Arm(Kind);
    end;

    local procedure Rows()
    var
        Row: Record "R3 Row";
        L: List of [Text];
        S: Text;
    begin
        Log.Arm(0);
        Row.DeleteAll();
        L.Add('A');
        L.Add('B');
        L.Add('D');
        foreach S in L do begin
            Row."No." := CopyStr(S, 1, 10);
            Row.Txt := 'a';
            Row.Insert();
        end;
    end;

    local procedure Stored(): Text
    var
        Row: Record "R3 Row";
    begin
        Row.Get('A');
        exit(Row.Txt);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] actual [%2]', Expected, Actual);
    end;
}
