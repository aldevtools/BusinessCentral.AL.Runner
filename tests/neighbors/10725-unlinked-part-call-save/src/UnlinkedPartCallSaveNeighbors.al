// Neighbors of al-runner issue 10725 (corpus PR 2213, pages/parts/NewHostTypedPartCallShapes.al): on a TestPage that holds
// an unsaved edit of its stored row, the first call on a part without a link saves the edit, and a failing save there is
// swallowed. Served_* are members of that class the probe measures; Kept_* change one fact no probe varies (or whose answer
// is main's, Kept_Card_FactBox) and keep main's path; Swallowed_* are the failing save; Refused_* an error code or a call
// after the swallow that no cell measures. Each test fails on purpose with its trace, so the table shows what both
// binaries did.

table 51500 "NB UPS Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
    end;
}

table 51501 "NB UPS Fail Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        Error('NB UPS modify failed');
    end;
}

table 51502 "NB UPS TestField Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        TestField(Code2);
    end;
}

table 51503 "NB UPS Writing Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Mark: Record "NB UPS Mark";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        Mark.Id := 1;
        Mark.Insert();
        Error('NB UPS modify failed');
    end;
}

table 51504 "NB UPS Changing Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        Code2 := 'M';
        Error('NB UPS modify failed');
    end;
}

table 51505 "NB UPS Divide Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Zero: Integer;
        Result: Integer;
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        Result := 1 div Zero;
    end;
}

table 51506 "NB UPS Validated Fail Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB UPS Log";
            begin
                Log.Add('H.Name.OnValidate:' + Name);
            end;
        }
        field(3; Code2; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
        Error('NB UPS modify failed');
    end;
}

table 51507 "NB UPS Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51508 "NB UPS Mark"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 51509 "NB UPS Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit('[' + Result + ']');
    end;
}

page 51510 "NB UPS Lines"
{
    PageType = ListPart;
    SourceTable = "NB UPS Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 51511 "NB UPS Traced Lines"
{
    PageType = ListPart;
    SourceTable = "NB UPS Line";
    UsageCategory = None;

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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('L.OnOpenPage');
    end;
}

page 51520 "NB UPS Card"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51521 "NB UPS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51522 "NB UPS Document"
{
    PageType = Document;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51523 "NB UPS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51524 "NB UPS FactBox"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51525 "NB UPS TwoParts"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
            part(Others; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51526 "NB UPS PartTrigger"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Traced Lines") { ApplicationArea = All; }
        }
    }
}

page 51527 "NB UPS HostTrigger"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('P.OnAfterGetCurrRecord');
    end;
}

page 51528 "NB UPS Fail"
{
    PageType = Card;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51529 "NB UPS TestField"
{
    PageType = Card;
    SourceTable = "NB UPS TestField Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51530 "NB UPS Writing"
{
    PageType = Card;
    SourceTable = "NB UPS Writing Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51531 "NB UPS Changing"
{
    PageType = Card;
    SourceTable = "NB UPS Changing Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51532 "NB UPS Divide"
{
    PageType = Card;
    SourceTable = "NB UPS Divide Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51533 "NB UPS ValidatedFail"
{
    PageType = Card;
    SourceTable = "NB UPS Validated Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51534 "NB UPS FailListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51535 "NB UPS FailDocument"
{
    PageType = Document;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 51550 "NB UPS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB UPS Log";

    local procedure Initialize()
    var
        Ref: RecordRef;
        Line: Record "NB UPS Line";
        Mark: Record "NB UPS Mark";
        TableNo: Integer;
    begin
        foreach TableNo in TableNos() do begin
            Ref.Open(TableNo);
            Ref.DeleteAll();
            Ref.Close();
        end;
        Line.DeleteAll();
        Mark.DeleteAll();
        Log.Take();
    end;

    local procedure TableNos() Result: List of [Integer]
    begin
        Result.Add(51500);
        Result.Add(51501);
        Result.Add(51502);
        Result.Add(51503);
        Result.Add(51504);
        Result.Add(51505);
        Result.Add(51506);
    end;

    local procedure AddHost()
    var
        Host: Record "NB UPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure Marks(): Text
    var
        Mark: Record "NB UPS Mark";
    begin
        exit(Format(Mark.Count()));
    end;

    local procedure Rows(TableNo: Integer): Text
    var
        Ref: RecordRef;
        Result: Text;
    begin
        Ref.Open(TableNo);
        Result := Format(Ref.Count());
        if Ref.FindSet() then
            repeat
                Result += '|' + Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Format(Ref.Field(3).Value);
            until Ref.Next() = 0;
        Ref.Close();
        exit(Result);
    end;

    local procedure NewLine(var P: TestPage "NB UPS Card"): Text
    begin
        P.Lines.New();
        exit('new');
    end;

    [Test]
    procedure Served_Card_PartLast()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_PartNew()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + NewLine(P) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Document_ColumnEditable()
    var
        P: TestPage "NB UPS Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Note.Editable()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEditStored_PartEditable()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Editable()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_CodeTyped()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_FactBox()
    var
        P: TestPage "NB UPS FactBox";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoParts()
    var
        P: TestPage "NB UPS TwoParts";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTrigger()
    var
        P: TestPage "NB UPS PartTrigger";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTrigger()
    var
        P: TestPage "NB UPS HostTrigger";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Worksheet_PartVisible()
    var
        P: TestPage "NB UPS Worksheet";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartNext()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Next()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_LastError()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenTypedAgain()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Name.SetValue('N2');
        R += ' typed2 ' + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_TestFieldClose()
    var
        P: TestPage "NB UPS TestField";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_WritingKeepsRow()
    var
        P: TestPage "NB UPS Writing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        R += ' marks ' + Marks();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ChangingShown()
    var
        P: TestPage "NB UPS Changing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_ListPlus_ColumnValue()
    var
        P: TestPage "NB UPS ListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + '<' + P.Lines.Note.Value() + '>' + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_ListPlus_LastError()
    var
        P: TestPage "NB UPS FailListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Document_ThenEditable()
    var
        P: TestPage "NB UPS FailDocument";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' again ' + Format(P.Lines.Editable()) + Log.Take();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_OtherErrorCode()
    var
        P: TestPage "NB UPS Divide";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ThenNext()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Next();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_TestFieldThenPartVisible()
    var
        P: TestPage "NB UPS TestField";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        R += ' again ' + Format(P.Lines.Visible());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ThenTypedValidated()
    var
        P: TestPage "NB UPS ValidatedFail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Validated Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Validated Fail Host");
        P.Name.SetValue('N2');
        Error('trace: %1', R);
    end;
}
