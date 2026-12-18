// Neighbors of al-runner issue 10511 (corpus PR 2053, pages/parts/TypedHostPartReadSaves.al): on a TestPage opened with
// OpenNew, a typed host field outside the key inserts the host, and the first Visible() of a part without a link saves the
// edit. The two Measured_* tests are the probe's shape. Issue 10725 (corpus PR 2213, NewHostTypedPartCallShapes.al) measures
// the facts the others change and serves those that save too: differences.tsv names them. The rest keep main's behavior (the
// edit saved at Close). Each neighbor test fails on purpose with its trace, so the table shows what both binaries did.

table 51100 "NB THV Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;
        }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Note2; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB THV Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB THV Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

table 51101 "NB THV Validated Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            begin
                Note2 := 'V';
            end;
        }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Note2; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB THV Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB THV Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

table 51102 "NB THV Failing Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;
        }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Note2; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB THV Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB THV Log";
    begin
        Error('NB THV modify failed');
    end;
}

table 51103 "NB THV Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; "Host No."; Code[20]) { DataClassification = SystemMetadata; }
        field(3; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 51104 "NB THV Log"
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

page 51110 "NB THV Lines"
{
    PageType = ListPart;
    SourceTable = "NB THV Line";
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

page 51111 "NB THV ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

page 51112 "NB THV Document"
{
    PageType = Document;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

page 51113 "NB THV Card"
{
    PageType = Card;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

page 51114 "NB THV Linked Document"
{
    PageType = Document;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 51115 "NB THV Validated Document"
{
    PageType = Document;
    SourceTable = "NB THV Validated Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

page 51116 "NB THV Failing Document"
{
    PageType = Document;
    SourceTable = "NB THV Failing Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

page 51117 "NB THV View Document"
{
    PageType = Document;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; SubPageView = where(Note = const('A')); }
        }
    }
}

page 51118 "NB THV Traced Document"
{
    PageType = Document;
    SourceTable = "NB THV Host";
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
                field(Note2; Rec.Note2) { ApplicationArea = All; }
            }
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}


page 51119 "NB THV FactBox Document"
{
    PageType = Document;
    SourceTable = "NB THV Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB THV Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 51120 "NB THV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB THV Log";

    local procedure Initialize()
    var
        Host: Record "NB THV Host";
        Line: Record "NB THV Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Log.Take();
    end;

    local procedure InsertLine()
    var
        Line: Record "NB THV Line";
    begin
        Line."Line No." := 10000;
        Line.Note := 'A';
        Line.Insert();
    end;

    local procedure InsertHost()
    var
        Host: Record "NB THV Host";
    begin
        Host."No." := 'H1';
        Host.Insert();
        Log.Take();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB THV Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    // The values corpus PR 2053 measures (TypedHostPartReadSaves.al:181-192).
    local procedure Expect(Trace: Text)
    begin
        if Trace <> 'typed [H.OnInsert:/;]1|/ read [H.OnModify:/N1;]1|/N1 close []1|/N1' then
            Error('trace: %1', Trace);
    end;

    [Test]
    procedure Measured_ListPlus_PartVisible()
    var
        P: TestPage "NB THV ListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Expect(R);
    end;

    [Test]
    procedure Measured_Document_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Expect(R);
    end;

    [Test]
    procedure Card_PartVisible()
    var
        P: TestPage "NB THV Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;


    [Test]
    procedure FieldLinkedPart_Document_PartVisible()
    var
        P: TestPage "NB THV Linked Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure ViewPart_Document_PartVisible()
    var
        P: TestPage "NB THV View Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure HostTrigger_Document_PartVisible()
    var
        P: TestPage "NB THV Traced Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure HostFieldOnValidate_Document_PartVisible()
    var
        P: TestPage "NB THV Validated Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_PartEditable()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Editable();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_PartFirst()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.First();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_ColumnVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Note.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_PartVisibleTwice()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_TwoFieldsTyped_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Note2.SetValue('X');
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_CodeFieldTyped_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_KeyTypedThenName_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P."No.".SetValue('K1');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_HostValueRead_ThenPartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' value ' + P.Name.Value();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_PartShowsRow_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        InsertLine();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_OpenEditStoredRow_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        InsertHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Document_WriteBetween_PartVisible()
    var
        P: TestPage "NB THV Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        InsertLine();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;


    [Test]
    procedure FactBoxPart_Document_PartVisible()
    var
        P: TestPage "NB THV FactBox Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

// A save at the part call that fails is refused; it has a codeunit of its own, so no other test runs after it.
codeunit 51121 "NB THV Failing Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB THV Log";

    [Test]
    procedure FailingSave_Document_PartVisible()
    var
        P: TestPage "NB THV Failing Document";
        R: Text;
    begin
        Log.Take();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        if P.Lines.Visible() then
            R += ' visible';
        R += ' read ' + Log.Take();
        Error('trace: %1', R);
    end;
}
