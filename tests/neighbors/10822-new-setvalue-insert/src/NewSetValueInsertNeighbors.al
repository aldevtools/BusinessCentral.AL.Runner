// Neighbors of al-runner issue 10822 (corpus PR 2241, testpage/new-setvalue-insert/NewSetValueInsertShapes.al): after a
// TestPage New() on a ListPlus, Card or Document page that shows one row, the focused control stands in the new row, so a
// SetValue on another control outside the key inserts the row with the field still blank. Served_* are shapes the probe
// measures (assumption new-row-focus-stays-in-row); Kept_* change one fact the gate reads and keep main's path (the focus
// stays on the old row): the page type, the open, two parts, a Provider part, DelayedInsert, a variable control, the first
// field control not on the key or not plain, a page trigger, a page extension, a field OnValidate of the host table, a host
// table OnInsert that writes a field, a part page with a trigger. The host tables have the code of the probe's host table
// (a log call in OnInsert, OnModify and OnRename, and Show()), so each Kept_* test differs from a served page in one fact.
// Each test fails on purpose with its trace, so the table shows what both binaries did.

table 51600 "NB NSI Host"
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
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2);
    end;
}

table 51601 "NB NSI Line"
{
    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

codeunit 51602 "NB NSI Log"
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

page 51603 "NB NSI Lines"
{
    PageType = ListPart;
    SourceTable = "NB NSI Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Note; Rec.Note) { }
            }
        }
    }
}

page 51604 "NB NSI Card"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51605 "NB NSI ListPlus Part"
{
    PageType = ListPlus;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Lines") { }
        }
    }
}

page 51606 "NB NSI Document Linked"
{
    PageType = Document;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Lines") { SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51613 "NB NSI Card Linked"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Lines") { SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51607 "NB NSI Card FactBox"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB NSI Lines") { }
        }
    }
}

page 51608 "NB NSI Card Delayed"
{
    PageType = Card;
    SourceTable = "NB NSI Host";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51609 "NB NSI Card Two Parts"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Lines") { }
            part(Lines2; "NB NSI Lines") { }
        }
    }
}

page 51610 "NB NSI Card Provider"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Lines") { }
        }
        area(FactBoxes)
        {
            part(Lines2; "NB NSI Lines") { Provider = Lines; SubPageLink = "Doc No." = field("Doc No."); }
        }
    }
}

page 51611 "NB NSI List"
{
    PageType = List;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51612 "NB NSI Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51614 "NB NSI Document Scan"
{
    PageType = Document;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Scan; Input)
                {
                    trigger OnValidate()
                    begin
                        Rec.Name := Input;
                        Rec.Modify();
                    end;
                }
            }
        }
    }

    var
        Input: Text[30];
}

page 51615 "NB NSI Card Name First"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { }
                field("No."; Rec."No.") { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51616 "NB NSI Card Key Hidden"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { Visible = false; }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51617 "NB NSI Card Triggered"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Seen += 1;
    end;

    var
        Seen: Integer;
}

page 51621 "NB NSI Card Extended"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

pageextension 51618 "NB NSI Card Ext" extends "NB NSI Card Extended"
{
    layout
    {
        addlast(General)
        {
            field(ExtNote; Rec.Code2) { Caption = 'Ext'; }
        }
    }
}

table 51619 "NB NSI Valid Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            begin
                Code2 := 'V';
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
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('V.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('V.OnModify:' + Show());
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('V.OnRename:' + xRec."No." + '>' + "No.");
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2);
    end;
}

page 51620 "NB NSI Valid Card"
{
    PageType = Card;
    SourceTable = "NB NSI Valid Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

table 51622 "NB NSI Writing Host"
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
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('W.OnInsert:' + Show());
        Code2 := 'INS';
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('W.OnModify:' + Show());
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('W.OnRename:' + xRec."No." + '>' + "No.");
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2);
    end;
}

page 51623 "NB NSI Writing Card"
{
    PageType = Card;
    SourceTable = "NB NSI Writing Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
        }
    }
}

page 51624 "NB NSI Traced Lines"
{
    PageType = ListPart;
    SourceTable = "NB NSI Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Note; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('P.OnOpenPage');
    end;

    var
        Log: Codeunit "NB NSI Log";
}

page 51625 "NB NSI Card Traced Part"
{
    PageType = Card;
    SourceTable = "NB NSI Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Code2; Rec.Code2) { }
            }
            part(Lines; "NB NSI Traced Lines") { SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51626 "NB NSI Decimal Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('D.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('D.OnModify:' + Show());
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB NSI Log";
    begin
        Log.Add('D.OnRename:' + xRec."No." + '>' + "No.");
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51627 "NB NSI Decimal Card"
{
    PageType = Card;
    SourceTable = "NB NSI Decimal Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Amount; Rec.Amount) { }
            }
        }
    }
}

codeunit 51613 "NB NSI Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB NSI Log";
        Trace: Text;
        Handled: Text;

    local procedure Initialize()
    var
        Host: Record "NB NSI Host";
        Line: Record "NB NSI Line";
        Valid: Record "NB NSI Valid Host";
        Writing: Record "NB NSI Writing Host";
        DecimalHost: Record "NB NSI Decimal Host";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Valid.DeleteAll();
        Writing.DeleteAll();
        DecimalHost.DeleteAll();
        Log.Take();
        Trace := '';
        Handled := '';
    end;

    local procedure AddHost()
    var
        Host: Record "NB NSI Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB NSI Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name + '/' + Host.Code2;
            until Host.Next() = 0;
        exit(Result);
    end;

    [ModalPageHandler]
    procedure NewInModal(var P: TestPage "NB NSI Card")
    begin
        P.New();
        P.Name.SetValue('N1');
        Handled := 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.OK().Invoke();
        Handled += 'ok=' + Log.Take() + ' rows=' + Rows();
    end;


    [Test]
    procedure Served_Card_NoPart_OpenNew_New()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_ListPlus_Unlinked_HostRow_New()
    var
        P: TestPage "NB NSI ListPlus Part";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Document_Linked_Empty_New()
    var
        P: TestPage "NB NSI Document Linked";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Card_FactBox_OpenNew_New()
    var
        P: TestPage "NB NSI Card FactBox";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Card_Code2Typed()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Card_KeyTyped()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P."No.".SetValue('K1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Card_SameControlBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('E');
        P.New();
        Trace += 'new=' + Log.Take() + ' ';
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Served_Card_OtherControlBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Code2.SetValue('E');
        P.New();
        Trace += 'new=' + Log.Take() + ' ';
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Card_Delayed()
    var
        P: TestPage "NB NSI Card Delayed";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_List_OpenNew_New()
    var
        P: TestPage "NB NSI List";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Worksheet_HostRow_New()
    var
        P: TestPage "NB NSI Worksheet";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Card_TwoParts()
    var
        P: TestPage "NB NSI Card Two Parts";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Card_ProviderPart()
    var
        P: TestPage "NB NSI Card Provider";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Card_Trapped()
    var
        P: TestPage "NB NSI Card";
        Host: Record "NB NSI Host";
    begin
        Initialize();
        AddHost();
        Host.Get('H1');
        P.Trap();
        Page.Run(Page::"NB NSI Card", Host);
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    procedure Kept_Card_ModeSwitched()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenView();
        P.Edit().Invoke();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;


    [Test]
    [HandlerFunctions('NewInModal')]
    procedure Kept_Card_RunModal()
    var
        P: TestPage "NB NSI Card";
        Host: Record "NB NSI Host";
    begin
        Initialize();
        AddHost();
        Host.Get('H1');
        Page.RunModal(Page::"NB NSI Card", Host);
        Trace += Handled;
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Document_VariableControlAfterNew()
    var
        P: TestPage "NB NSI Document Scan";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        asserterror P.Scan.SetValue('S1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' error=' + GetLastErrorText();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_NameFirst()
    var
        P: TestPage "NB NSI Card Name First";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_KeyHidden()
    var
        P: TestPage "NB NSI Card Key Hidden";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_PageTrigger()
    var
        P: TestPage "NB NSI Card Triggered";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_PageExtension()
    var
        P: TestPage "NB NSI Card Extended";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_FieldValidate()
    var
        P: TestPage "NB NSI Valid Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_TableInsertWrites()
    var
        P: TestPage "NB NSI Writing Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_PartPageTrigger()
    var
        P: TestPage "NB NSI Card Traced Part";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_MoveBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        AddSecondHost();
        P.OpenEdit();
        P.Next();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_EditThenMoveBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        AddSecondHost();
        P.OpenEdit();
        P.Code2.SetValue('E');
        P.Next();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_KeyEditBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P."No.".SetValue('H9');
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_ListPlus_PartCallBeforeNew()
    var
        P: TestPage "NB NSI ListPlus Part";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Lines.Note.SetValue('x');
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_DecimalHostField()
    var
        P: TestPage "NB NSI Decimal Card";
        DecimalHost: Record "NB NSI Decimal Host";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Format(DecimalHost.Count()) + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Format(DecimalHost.Count());
        Error('%1', Trace);
    end;

    local procedure AddSecondHost()
    var
        Host: Record "NB NSI Host";
    begin
        Host."No." := 'H2';
        Host.Insert();
        Log.Take();
    end;

    [Test]
    procedure Served_Card_Reopened()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        AddSecondHost();
        P.OpenEdit();
        P.Next();
        P.Close();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_NewTypedNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        P.New();
        Log.Take();
        P.Code2.SetValue('C1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_ActivateAfterNew()
    var
        P: TestPage "NB NSI Card";
        Shown: Boolean;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Code2.Activate();
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_KeyThenNameAfterNew()
    var
        P: TestPage "NB NSI Card";
        Shown: Boolean;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P."No.".SetValue('K1');
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Document_PartCallAfterNew()
    var
        P: TestPage "NB NSI Document Linked";
        Shown: Boolean;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        Shown := P.Lines.Visible();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_NewCloseOnly()
    var
        P: TestPage "NB NSI Card";
        Shown: Boolean;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_StoredBlankKey()
    var
        P: TestPage "NB NSI Card";
        Shown: Boolean;
    begin
        Initialize();
        AddBlankHost();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    local procedure AddBlankHost()
    var
        Host: Record "NB NSI Host";
    begin
        Host.Insert();
        Log.Take();
    end;

    [Test]
    procedure Kept_Card_ValueWriteAfterNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Name.Value := 'N1';
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_ValueWriteBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Code2.Value := 'E';
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_SecondFieldAfterSameControl()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('E');
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        P.Code2.SetValue('C1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Document_PartReadAfterTyped()
    var
        P: TestPage "NB NSI Document Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterTyped()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_FactBox_PartReadAfterTyped()
    var
        P: TestPage "NB NSI Card FactBox";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Kept_Card_FilterBeforeNew()
    var
        P: TestPage "NB NSI Card";
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Filter.Ascending(false);
        P.New();
        Log.Take();
        P.Name.SetValue('N1');
        Trace += 'typed=' + Log.Take() + ' rows=' + Rows() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterSecondTyped()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.SetValue('C1');
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterActivate()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.Activate();
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterValueWrite()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.Value := 'C1';
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterBlankName()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue('');
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Card_PartReadAfterTooLongName()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue(PadStr('', 31, 'x'));
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Refused_Card_PartReadAfterEnabled()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        if P.Code2.Enabled() then;
        Log.Take();
        Trace += 'read=' + P.Lines.Note.Value() + Log.Take() + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Refused_Card_PartTooLongNoteAfterTyped()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Note.SetValue(PadStr('', 31, 'x'));
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Refused_Card_PartTypedGetterAfterEnabled()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Code2.Enabled() then;
        Trace += Format(P.Lines."Line No.".AsInteger()) + ' ';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;

    [Test]
    procedure Refused_Card_PartNoteAssignedAfterTyped()
    var
        P: TestPage "NB NSI Card Linked";
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Note.Value := 'x';
        P.Close();
        Trace += 'close=' + Log.Take() + ' rows=' + Rows();
        Error('%1', Trace);
    end;
}
