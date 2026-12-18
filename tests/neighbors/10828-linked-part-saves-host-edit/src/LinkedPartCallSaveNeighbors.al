// Neighbors of al-runner issue 10828 (corpus PR 2245, pages/parts/LinkedPartCallSavesHostEdit.al): on a TestPage that holds
// an unsaved edit of its stored row, the first call on its one ListPart, linked to the host's key by SubPageLink, saves the
// edit (`linked_part_saves_host_edit.rs`). Served_* are shapes the probe measures; Kept_* change one fact the probe holds
// fixed and keep main's path; Refused_* is a failing save at the call, which no cell measures. Each test fails on purpose
// with its trace, so the table shows what both binaries did.

table 51700 "NB LPS Host"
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
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name + '/' + Code2);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name + '/' + Code2);
    end;
}

table 51701 "NB LPS Line"
{
    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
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
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
    end;

    trigger OnModify()
    begin
        Error('NB LPS modify failed');
    end;
}

table 51731 "NB LPS Validate Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30])
        {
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
    begin
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field(Code2); }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                field(Code2; Rec.Code2) { ApplicationArea = All; }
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
                Result += '|' + Host."No." + '/' + Host.Name + '/' + Host.Code2;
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
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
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
                Result += '|' + Host."No." + '/' + Host.Name + '/' + Host.Code2;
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

// A failing save at the call, which no cell measures: the head refuses it, apart from the tests above.
codeunit 51742 "NB LPS Refused Tests"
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
                Result += '|' + Host."No." + '/' + Host.Name + '/' + Host.Code2;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Refused_Card_FailingSave()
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
