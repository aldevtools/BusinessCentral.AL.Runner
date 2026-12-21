// Neighbors of al-runner issue 10828 (corpus PR 2245, pages/parts/LinkedPartCallSavesHostEdit.al): on a TestPage that holds
// an unsaved edit of its stored row, the first call on its one ListPart, linked to the host's key by SubPageLink, saves the
// edit (`linked_part_saves_host_edit.rs`). Served_* are shapes the probe measures; Kept_* change one fact the probe holds
// fixed and keep main's path: the host and part tables must read line for line as the probe's (its trigger bodies and field
// properties included), so a host table with a failing, writing or extra field, or a part table with a trigger, keeps main's
// path. Each test fails on purpose with its trace, so the table shows what both binaries did.

table 51700 "NB LPS Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51701 "NB LPS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

codeunit 51702 "NB LPS Log"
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

table 51720 "NB LPS Fail Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error('NB LPS modify failed');
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51731 "NB LPS Validate Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NB LPS Log";
            begin
                Log.Add('H.Name.OnValidate');
            end;
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51730 "NB LPS Other"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 51732 "NB LPS Validate Card"
{
    PageType = Card;
    SourceTable = "NB LPS Validate Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51703 "NB LPS Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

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

page 51711 "NB LPS Line Card"
{
    PageType = CardPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

page 51713 "NB LPS Lines Trig"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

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
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('L.OnAfterGetCurrRecord');
    end;
}

page 51704 "NB LPS Card"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51705 "NB LPS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51706 "NB LPS Document"
{
    PageType = Document;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51707 "NB LPS Card NonKeyLink"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field(Name); }
        }
    }
}

page 51708 "NB LPS Card View"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); SubPageView = sorting("Doc No.", "Line No."); }
        }
    }
}

page 51709 "NB LPS Card HostTrigger"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('P.OnModifyRecord');
        exit(true);
    end;
}

page 51710 "NB LPS Card TwoParts"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(Lines2; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51712 "NB LPS Card CardPart"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Line Card") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51714 "NB LPS Card PartTrig"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines Trig") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51717 "NB LPS Card ConstLink"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."), "Line No." = const(0); }
        }
    }
}

page 51721 "NB LPS Fail Card"
{
    PageType = Card;
    SourceTable = "NB LPS Fail Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51733 "NB LPS Code Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51734 "NB LPS Code Card"
{
    PageType = Card;
    SourceTable = "NB LPS Code Host";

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
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51735 "NB LPS Write Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Name := 'W';
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51736 "NB LPS Write Card"
{
    PageType = Card;
    SourceTable = "NB LPS Write Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51737 "NB LPS Modify Other Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
        Other: Record "NB LPS Other";
    begin
        Log.Add('H.OnModify:' + Show());
        Other.Get('O1');
        Other.Modify();
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51738 "NB LPS Modify Other Card"
{
    PageType = Card;
    SourceTable = "NB LPS Modify Other Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51739 "NB LPS NotBlank Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; NotBlank = true; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51743 "NB LPS NotBlank Card"
{
    PageType = Card;
    SourceTable = "NB LPS NotBlank Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51744 "NB LPS InitValue Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; InitValue = 'I'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51745 "NB LPS InitValue Card"
{
    PageType = Card;
    SourceTable = "NB LPS InitValue Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51746 "NB LPS Trig Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('L.OnInsert');
    end;
}

page 51747 "NB LPS Trig Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPS Trig Line";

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

page 51748 "NB LPS Card TrigLine"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Trig Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

// The shapes main and the head both run; Kept_* keep main's answer.
codeunit 51740 "NB LPS Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_Card_OpenEdit_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_PartNew()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.New();
        R += ' read ' + '' + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Document_OpenNew_New_PartLast()
    var
        P: TestPage "NB LPS Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Document_OpenEdit_ColumnValue()
    var
        P: TestPage "NB LPS Document";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OpenEdit_New_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostReadBefore()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := P.Name.Value();
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoSetValues()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N0');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_CodeTyped()
    var
        V: Record "NB LPS Code Host";
        P: TestPage "NB LPS Code Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTriggerWritesField()
    var
        V: Record "NB LPS Write Host";
        P: TestPage "NB LPS Write Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTriggerModifiesOther()
    var
        V: Record "NB LPS Modify Other Host";
        P: TestPage "NB LPS Modify Other Card";
        R: Text;
    begin
        Initialize();
        InsertOther();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldNotBlank()
    var
        V: Record "NB LPS NotBlank Host";
        P: TestPage "NB LPS NotBlank Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldInitValue()
    var
        V: Record "NB LPS InitValue Host";
        P: TestPage "NB LPS InitValue Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTableTrigger()
    var
        V: Record "NB LPS Host";
        P: TestPage "NB LPS Card TrigLine";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartShowsRow()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1');
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OtherDocRow()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X9');
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_NonKeyLink()
    var
        P: TestPage "NB LPS Card NonKeyLink";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_ConstLinkEntry()
    var
        P: TestPage "NB LPS Card ConstLink";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_SubPageView()
    var
        P: TestPage "NB LPS Card View";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTrigger()
    var
        P: TestPage "NB LPS Card HostTrigger";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTrigger()
    var
        P: TestPage "NB LPS Card PartTrig";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoParts()
    var
        P: TestPage "NB LPS Card TwoParts";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_CardPart()
    var
        P: TestPage "NB LPS Card CardPart";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_ColumnVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines."Line No.".Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFiltered()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'H1');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_WriteBetween()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        InsertOther();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldValidate()
    var
        VHost: Record "NB LPS Validate Host";
        P: TestPage "NB LPS Validate Card";
        R: Text;
    begin
        Initialize();
        VHost.DeleteAll();
        VHost."No." := 'H1';
        VHost.Name := 'Stored';
        VHost.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Trapped()
    var
        Host: Record "NB LPS Host";
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        Host.Get('H1');
        P.Trap();
        Page.Run(Page::"NB LPS Card", Host);
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;


    local procedure InsertOther()
    var
        Other: Record "NB LPS Other";
    begin
        Other."No." := 'O1';
        Other.Insert();
    end;
}

// A shape the probe measures that main refuses (a first field read on a ListPlus): apart, so that refusal on main does
// not reach the tests above.
codeunit 51741 "NB LPS Main Refused Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_ListPlus_OpenNew_ColumnValue()
    var
        P: TestPage "NB LPS ListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

// A failing OnModify, which no cell measures: the host table is not the probe's, so main's path, the error at Close. Apart
// from the tests above, as its error ends the transaction.
codeunit 51742 "NB LPS Fail Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Kept_Card_FailingSave()
    var
        FailHost: Record "NB LPS Fail Host";
        P: TestPage "NB LPS Fail Card";
        R: Text;
    begin
        Initialize();
        FailHost."No." := 'H1';
        FailHost.Name := 'Stored';
        FailHost.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;
}
