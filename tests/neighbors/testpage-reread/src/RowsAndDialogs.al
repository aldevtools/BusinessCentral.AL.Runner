// Rows gone under a list with a content part (cells A_*), a Card with OnFindRecord over a deleted row (B), and a save
// before an action whose modify code runs a dialog without a handler (cells SM_N_*).
table 86673 "RG Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Description; Text[30]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnModify()
    var
        Choice: Integer;
    begin
        if Description = 'menu' then
            Choice := StrMenu('a,b');
    end;
}
table 86674 "RG Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "No.", "Line No.") { } }
}
page 86673 "RG Lines"
{
    PageType = ListPart;
    SourceTable = "RG Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }
}
page 86674 "RG List"
{
    PageType = List;
    SourceTable = "RG Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { } }
            part(Lines; "RG Lines") { SubPageLink = "No." = field("No."); }
        }
    }
}
page 86675 "RG Two Parts"
{
    PageType = List;
    SourceTable = "RG Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { } }
            part(First; "RG Lines") { SubPageLink = "No." = field("No."); }
            part(Second; "RG Lines") { SubPageLink = "No." = field("No."); }
        }
    }
}
page 86676 "RG Find Card"
{
    PageType = Card;
    SourceTable = "RG Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(Description; Rec.Description) { } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Rec.Find(Which) then;
        exit(true);
    end;
}
codeunit 86673 "RG Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Row: Record "RG Row";
        Line: Record "RG Line";
        No: Code[10];
        I: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for I := 1 to 3 do begin
            No := CopyStr('ABC', I, 1);
            Row."No." := No;
            Row.Description := No;
            Row.Insert();
            Line."No." := No;
            Line."Line No." := I;
            Line.Insert();
        end;
    end;

    local procedure Delete(No: Code[10])
    var
        Row: Record "RG Row";
    begin
        Row.Get(No);
        Row.Delete();
    end;

    [Test]
    procedure ContentPart_RowDeleted_MovesToPrevious()
    var
        P: TestPage "RG List";
    begin
        Init();
        P.OpenEdit();
        P.GoToKey('B');
        Delete('B');
        P.View().Invoke();
        if (P."No.".Value() <> 'A') or (P.Lines."No.".Value() <> 'A') then
            Error('%1 %2', P."No.".Value(), P.Lines."No.".Value());
    end;

    [Test]
    procedure OpenView_RowDeleted_Edit()
    var
        P: TestPage "RG List";
    begin
        Init();
        P.OpenView();
        P.GoToKey('B');
        Delete('B');
        P.View().Invoke();
        P.Edit().Invoke();
        Error('%1', P."No.".Value());
    end;

    [Test]
    procedure TwoContentParts_RowDeleted_View()
    var
        P: TestPage "RG Two Parts";
    begin
        Init();
        P.OpenEdit();
        P.GoToKey('B');
        Delete('B');
        P.View().Invoke();
        Error('%1', P."No.".Value());
    end;

    [Test]
    procedure CardWithFind_RowDeleted_StaysOpen()
    var
        P: TestPage "RG Find Card";
    begin
        Init();
        P.OpenEdit();
        P.GoToKey('B');
        Delete('B');
        P.View().Invoke();
        P.Close();
    end;

    [Test]
    procedure DialogWithoutHandler_OtherPageAction()
    var
        P: TestPage "RG Find Card";
        O: TestPage "RS Other";
        Log: Codeunit "RS Log";
        Other: Record "RS Row";
    begin
        Init();
        Other."Line No." := 1;
        if Other.Insert() then;
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey('B');
        P.Description.SetValue('menu');
        O.Ping.Invoke();
        if P.ValidationErrorCount() <> 1 then
            Error('%1', P.ValidationErrorCount());
    end;
}
