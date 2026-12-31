// Kind 1: Report.RunModal. 2: RunRequestPage. Where 1: table OnModify. 2: page OnModifyRecord.
codeunit 50110 "R4 State"
{
    SingleInstance = true;
    var
        Kind: Integer;
        Where: Integer;
        On: Boolean;
        DbFlag: Boolean;
        ClearIt: Boolean;
        Modifies: Integer;
        Acted: Integer;

    procedure Arm(K: Integer; W: Integer; Start: Boolean; Db: Boolean; Clear: Boolean)
    begin
        Kind := K;
        Where := W;
        On := Start;
        DbFlag := Db;
        ClearIt := Clear;
        Modifies := 0;
        Acted := 0;
    end;

    procedure Modify(W: Integer)
    var
        Flag: Record "R4 Flag";
        Run: Boolean;
    begin
        if (Where <> W) or (Kind = 0) then
            exit;
        Modifies += 1;
        if DbFlag then
            Run := Flag.Get(1) and Flag.On
        else
            Run := On;
        if not Run then
            exit;
        if Kind = 1 then
            Report.RunModal(Report::"R4 Rep")
        else
            if Report.RunRequestPage(Report::"R4 Rep") = '' then;
    end;

    procedure Act()
    var
        Flag: Record "R4 Flag";
    begin
        Acted += 1;
        if not ClearIt then
            exit;
        On := false;
        if DbFlag then begin
            Flag.Get(1);
            Flag.On := false;
            Flag.Modify();
        end;
    end;

    procedure Counts(): Text
    begin
        exit(StrSubstNo('modify=%1 acted=%2', Modifies, Acted));
    end;

    procedure Disarm()
    begin
        Kind := 0;
    end;
}

report 50110 "R4 Rep"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}

table 50110 "R4 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var
        State: Codeunit "R4 State";
    begin
        State.Modify(1);
    end;
}

table 50111 "R4 Flag"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; On; Boolean) { }
    }
    keys { key(PK; Id) { } }
}

table 50112 "R4 Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

page 50130 "R4 Card"
{
    PageType = Card;
    SourceTable = "R4 Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
    trigger OnModifyRecord(): Boolean
    var
        State: Codeunit "R4 State";
    begin
        State.Modify(2);
    end;
}

page 50131 "R4 Other Card"
{
    PageType = Card;
    SourceTable = "R4 Other";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    State: Codeunit "R4 State";
                begin
                    State.Act();
                end;
            }
        }
    }
}

codeunit 50111 "R4 Report Tests"
{
    Subtype = Test;

    var
        State: Codeunit "R4 State";

    local procedure Drive(K: Integer; W: Integer; Start: Boolean; Db: Boolean; Clear: Boolean; Times: Integer; UseOk: Boolean)
    var
        Row: Record "R4 Rec";
        Flag: Record "R4 Flag";
        P: TestPage "R4 Card";
        O: TestPage "R4 Other Card";
        R: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Flag.DeleteAll();
        Flag.Id := 1;
        Flag.On := Start;
        Flag.Insert();
        Commit();
        State.Disarm();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        State.Arm(K, W, Start, Db, Clear);
        for I := 1 to Times do begin
            O.Ping.Invoke();
            Row.Get(1);
            R += StrSubstNo('act%1: %2 vec=%3 stored=%4; ', I, State.Counts(), P.ValidationErrorCount(), Row.Txt);
        end;
        ClearLastError();
        asserterror
        begin
            if UseOk then
                P.OK().Invoke()
            else
                P.Close();
            Row.Get(1);
            R += StrSubstNo('closed(stored=%1) ', Row.Txt);
            Error('NOERR');
        end;
        Row.Get(1);
        Error('%1close:%2 %3 after=%4', R, GetLastErrorText(), State.Counts(), Row.Txt);
    end;

    [Test]
    procedure RunModalStateCleared() begin Drive(1, 1, true, false, true, 1, false); end;
    [Test]
    procedure RequestPageStateCleared() begin Drive(2, 1, true, false, true, 1, false); end;
    [Test]
    procedure RunModalAlways() begin Drive(1, 1, true, false, false, 1, false); end;
    [Test]
    procedure RequestPageAlways() begin Drive(2, 1, true, false, false, 1, false); end;
    [Test]
    procedure RunModalNever() begin Drive(1, 1, false, false, false, 1, false); end;
    [Test]
    procedure RunModalDbStateCleared() begin Drive(1, 1, true, true, true, 1, false); end;
    [Test]
    procedure RunModalStateClearedTwoActions() begin Drive(1, 1, true, false, true, 2, false); end;
    [Test]
    procedure RunModalStateClearedOk() begin Drive(1, 1, true, false, true, 1, true); end;
    [Test]
    procedure PageTriggerStateCleared() begin Drive(1, 2, true, false, true, 1, false); end;
    [Test]
    procedure PageTriggerAlways() begin Drive(1, 2, true, false, false, 1, false); end;
}
