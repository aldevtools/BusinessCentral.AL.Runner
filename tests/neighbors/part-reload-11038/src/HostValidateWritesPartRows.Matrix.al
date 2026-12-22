// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-designing-parts
// Scope: in-scope. A TestPage host whose field validate writes the rows its ListPart shows: the neighbors of the cells of
//   HostValidateWritesPartRows.al (open pull request 2420: ModifyAll, Modify, Insert, Delete, two controls, a linked and an unlinked part on a Card).
// Fixtures used: NB Trace and NB Observer (own helpers, NbHelpers.Codeunit.al); own objects 94744 to 94757
// Probe: al-runner issue 11038 (the repro tests A to D of the issue are cells A_ to D_).
// Rows: heads H1 (OLD1) and H2 (OLD2). Lines H1/B (OLD1, 1), H2/B (OLD2, 2), H2/D (OLD2, 3). Each cell opens the host, filters it to H2,
//   (reads the part), sets one host field, and then observes: open log (the part's triggers up to the edit), setvalue log, part (the part's
//   current row at the first read after the edit), read log, rows (every row of the part from First() on), stored (every stored line).
// Controls: O_ cells change the rows from the test codeunit itself, with no page involved, and no host field writes a line.
// Measured (local BC 27.5, 28.5 and 29.0, identical on all three; the pull request run confirms): every cell below, with the trigger logs.
// Not measured here (open pull request 2420 measures them): on a Card host ModifyAll, Modify of one row, Insert, Delete of the part's row,
//   the other head's rows, no line written, a part linked on the edited field, an unlinked part; and ModifyAll with a Document host (one part),
//   a ListPlus host with the part read first, and a part made visible later and read first (so this file has no cell of those two shapes). Not measured at all: a temporary part (6465),
//   a validate followed by the host's own CurrPage.Update (pinned by lt-th-part-update-cursor/WfHostUpdatePartRow.al), a card action writing rows
//   (expression-refresh/Y17ExprRefresh.al).
// BC versions: 27, 28, 29 by CI

table 94744 "LT HVP Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Group Code"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Group Code");
            end;
        }
        field(3; Plain; Text[30]) { }
        field(4; "Err Code"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Err Code");
                Error('stop');
            end;
        }
        field(5; "Page Code"; Code[20]) { }
        field(6; "Upd First"; Code[20]) { }
        field(7; "Upd True"; Code[20]) { }
        field(8; "Mod Code"; Code[20]) { }
        field(10; "Mark Code"; Code[20])
        {
            trigger OnValidate()
            var
                Mark: Record "LT HVP Mark";
            begin
                Mark.Key := "Mark Code";
                Mark.Insert();
            end;
        }
        field(11; "Read Only"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", "No.");
                if Line.FindSet() then;
            end;
        }
        field(12; "Zero Rows"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", 'NONE');
                Line.ModifyAll("Group Code", "Zero Rows");
            end;
        }
        field(13; "Commit Code"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Commit Code");
                Commit();
            end;
        }
        field(14; "Add One"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line."Head No." := "No.";
                Line.Book := 'C';
                Line."Group Code" := "Add One";
                Line.Qty := 9;
                Line.Insert();
            end;
        }
        field(15; "Add Two"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line."Head No." := "No.";
                Line.Book := 'C';
                Line."Group Code" := "Add Two";
                Line.Qty := 9;
                Line.Insert();
                Line.Book := 'E';
                Line.Qty := 8;
                Line.Insert();
            end;
        }
        field(16; "Del All"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.SetRange("Head No.", "No.");
                Line.DeleteAll();
            end;
        }
        field(9; "Del Row"; Boolean)
        {
            trigger OnValidate()
            var
                Line: Record "LT HVP Line";
            begin
                Line.Get("No.", 'D');
                Line.Delete();
            end;
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    var
        Line: Record "LT HVP Line";
    begin
        if "Mod Code" <> xRec."Mod Code" then begin
            Line.SetRange("Head No.", "No.");
            Line.ModifyAll("Group Code", "Mod Code");
        end;
    end;
}

table 94755 "LT HVP Mark"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Key"; Code[20]) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

table 94745 "LT HVP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head No.", Book) { Clustered = true; }
    }
}

page 94747 "LT HVP Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('open');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('agr ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('agcr ' + Rec.Book);
    end;
}

page 94748 "LT HVP Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
                field("Err Code"; Rec."Err Code") { }
                field("Page Code"; Rec."Page Code")
                {
                    trigger OnValidate()
                    var
                        Line: Record "LT HVP Line";
                    begin
                        Line.SetRange("Head No.", Rec."No.");
                        Line.ModifyAll("Group Code", Rec."Page Code");
                    end;
                }
                field("Upd First"; Rec."Upd First")
                {
                    trigger OnValidate()
                    var
                        Line: Record "LT HVP Line";
                    begin
                        CurrPage.Update(false);
                        Line.SetRange("Head No.", Rec."No.");
                        Line.ModifyAll("Group Code", Rec."Upd First");
                    end;
                }
                field("Upd True"; Rec."Upd True")
                {
                    trigger OnValidate()
                    var
                        Line: Record "LT HVP Line";
                    begin
                        CurrPage.Update(true);
                        Line.SetRange("Head No.", Rec."No.");
                        Line.ModifyAll("Group Code", Rec."Upd True");
                    end;
                }
                field("Mod Code"; Rec."Mod Code") { }
                field("Mark Code"; Rec."Mark Code") { }
                field("Read Only"; Rec."Read Only") { }
                field("Zero Rows"; Rec."Zero Rows") { }
                field("Del Row"; Rec."Del Row") { }
                field("Commit Code"; Rec."Commit Code") { }
                field("Add One"; Rec."Add One") { }
                field("Add Two"; Rec."Add Two") { }
                field("Del All"; Rec."Del All") { }
                field("Save Code"; Rec."Page Code")
                {
                    trigger OnValidate()
                    var
                        Line: Record "LT HVP Line";
                    begin
                        Line.SetRange("Head No.", Rec."No.");
                        Line.ModifyAll("Group Code", Rec."Page Code");
                        CurrPage.SaveRecord();
                    end;
                }
                field(ShowBooks; ShowBooksTxt)
                {
                    Editable = false;

                    trigger OnDrillDown()
                    begin
                        Multi := true;
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Always; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(Shown; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }

    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94749 "LT HVP Doc"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(Lines1; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(Lines2; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94750 "LT HVP ListPlus"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(Lines; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94751 "LT HVP Sheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(Lines; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94752 "LT HVP Find Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('open');
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('find ' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB Trace";
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('next ' + Format(Steps) + '>' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('agr ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB Trace";
    begin
        Log.Add('agcr ' + Rec.Book);
    end;
}

page 94753 "LT HVP Find Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
            }
            part(Lines; "LT HVP Find Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94758 "LT HVP Doc One"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
            }
            part(Lines1; "LT HVP Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94759 "LT HVP Unlinked Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
            }
            part(Lines1; "LT HVP Lines") { }
        }
    }
}

page 94760 "LT HVP NoSrc Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Info)
            {
                field(Note; NoteTxt) { }
            }
        }
    }

    var
        NoteTxt: Text;
}

page 94761 "LT HVP NoSrc Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "LT HVP Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
            }
            part(Info; "LT HVP NoSrc Part") { }
        }
    }
}

codeunit 94754 "LT HVP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NB Observer";
        Log: Codeunit "NB Trace";

    local procedure Initialize()
    var
        Head: Record "LT HVP Head";
        Line: Record "LT HVP Line";
        Mark: Record "LT HVP Mark";
    begin
        Observer.Reset();
        Mark.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'OLD1');
        AddHead('H2', 'OLD2');
        AddLine('H1', 'B', 'OLD1', 1);
        AddLine('H2', 'B', 'OLD2', 2);
        AddLine('H2', 'D', 'OLD2', 3);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20]; GroupCode: Code[20])
    var
        Head: Record "LT HVP Head";
    begin
        Head."No." := No;
        Head."Group Code" := GroupCode;
        Head.Insert();
    end;

    local procedure AddLine(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "LT HVP Line";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure OutsideWrite(GroupCode: Code[20])
    var
        Line: Record "LT HVP Line";
    begin
        Line.SetRange("Head No.", 'H2');
        Line.ModifyAll("Group Code", GroupCode);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "LT HVP Line";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + '/' + Format(Line.Qty) + ';';
            until Line.Next() = 0;
    end;

    local procedure CardText(var Host: TestPage "LT HVP Card"; Which: Integer): Text
    begin
        case Which of
            1:
                exit(Host.Always.Book.Value() + '/' + Host.Always."Group Code".Value() + '/' + Host.Always.Qty.Value());
            2:
                exit(Host.Shown.Book.Value() + '/' + Host.Shown."Group Code".Value() + '/' + Host.Shown.Qty.Value());
        end;
    end;

    local procedure CardRows(var Host: TestPage "LT HVP Card"; Which: Integer) Rows: Text
    begin
        case Which of
            1:
                if Host.Always.First() then
                    repeat
                        Rows += CardText(Host, 1) + ';';
                    until not Host.Always.Next();
            2:
                if Host.Shown.First() then
                    repeat
                        Rows += CardText(Host, 2) + ';';
                    until not Host.Shown.Next();
        end;
    end;

    local procedure CardObserve(Name: Text; var Host: TestPage "LT HVP Card"; Which: Integer)
    begin
        Observer.Observe(Name + ' part', CardText(Host, Which));
        Observer.Observe(Name + ' read log', Log.Take());
        Observer.Observe(Name + ' rows', CardRows(Host, Which));
    end;

    local procedure DocText(var Host: TestPage "LT HVP Doc"; Which: Integer): Text
    begin
        case Which of
            1:
                exit(Host.Lines1.Book.Value() + '/' + Host.Lines1."Group Code".Value() + '/' + Host.Lines1.Qty.Value());
            2:
                exit(Host.Lines2.Book.Value() + '/' + Host.Lines2."Group Code".Value() + '/' + Host.Lines2.Qty.Value());
        end;
    end;

    local procedure DocRows(var Host: TestPage "LT HVP Doc"; Which: Integer) Rows: Text
    begin
        case Which of
            1:
                if Host.Lines1.First() then
                    repeat
                        Rows += DocText(Host, 1) + ';';
                    until not Host.Lines1.Next();
            2:
                if Host.Lines2.First() then
                    repeat
                        Rows += DocText(Host, 2) + ';';
                    until not Host.Lines2.Next();
        end;
    end;

    local procedure DocObserve(Name: Text; var Host: TestPage "LT HVP Doc"; Which: Integer)
    begin
        Observer.Observe(Name + ' part', DocText(Host, Which));
        Observer.Observe(Name + ' read log', Log.Take());
        Observer.Observe(Name + ' rows', DocRows(Host, Which));
    end;

    local procedure LPText(var Host: TestPage "LT HVP ListPlus"; Which: Integer): Text
    begin
        case Which of
            1:
                exit(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
        end;
    end;

    local procedure LPRows(var Host: TestPage "LT HVP ListPlus"; Which: Integer) Rows: Text
    begin
        case Which of
            1:
                if Host.Lines.First() then
                    repeat
                        Rows += LPText(Host, 1) + ';';
                    until not Host.Lines.Next();
        end;
    end;

    local procedure LPObserve(Name: Text; var Host: TestPage "LT HVP ListPlus"; Which: Integer)
    begin
        Observer.Observe(Name + ' part', LPText(Host, Which));
        Observer.Observe(Name + ' read log', Log.Take());
        Observer.Observe(Name + ' rows', LPRows(Host, Which));
    end;

    local procedure WSText(var Host: TestPage "LT HVP Sheet"; Which: Integer): Text
    begin
        case Which of
            1:
                exit(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
        end;
    end;

    local procedure WSRows(var Host: TestPage "LT HVP Sheet"; Which: Integer) Rows: Text
    begin
        case Which of
            1:
                if Host.Lines.First() then
                    repeat
                        Rows += WSText(Host, 1) + ';';
                    until not Host.Lines.Next();
        end;
    end;

    local procedure WSObserve(Name: Text; var Host: TestPage "LT HVP Sheet"; Which: Integer)
    begin
        Observer.Observe(Name + ' part', WSText(Host, Which));
        Observer.Observe(Name + ' read log', Log.Take());
        Observer.Observe(Name + ' rows', WSRows(Host, Which));
    end;

    local procedure CardNext(var Host: TestPage "LT HVP Card"): Text
    begin
        exit(Format(Host.Always.Next()));
    end;

    local procedure Opened(var Card: TestPage "LT HVP Card")
    begin
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", 'H2');
    end;

    // The issue's C: always visible part, read before the edit.
    // CLAIM: a part read before the edit shows NEW2 after a host OnValidate wrote its rows (log and rows as asserted).
    [Test]
    procedure C_AlwaysPart_ReadBefore()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Both parts of one host, both read before the edit; after it the shown part is read first.
    // CLAIM: both parts of one host show NEW2; the write reloaded both in the SetValue (log and rows as asserted).
    [Test]
    procedure E_TwoParts_BothReadBefore()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Card.ShowBooks.DrillDown();
        Observer.Observe('before always', CardText(Card, 1));
        Observer.Observe('before shown', CardText(Card, 2));
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('shown', Card, 2);
        CardObserve('always', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before always', 'B/OLD2/2');
        Observer.Expect('before shown', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('shown part', 'B/NEW2/2');
        Observer.Expect('shown read log', '');
        Observer.Expect('shown rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('always part', 'B/NEW2/2');
        Observer.Expect('always read log', 'agr D;agr D;agcr D;agcr ;');
        Observer.Expect('always rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Control: the test codeunit changes the rows, no host field is edited.
    // CLAIM: rows written by the test codeunit, with no host edit: the part's current row stays OLD2 (no reload), a row reached by Next shows the stored value (log and rows as asserted).
    [Test]
    procedure O1_OutsideWrite_ReadTwice()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        OutsideWrite('OUT2');
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OUT2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OUT2/2;H2/D/OUT2/3;');
        Observer.Verify();
    end;

    // Control: the test codeunit changes the rows, then a host field that writes nothing is edited.
    // CLAIM: a host validate that writes nothing does not reload the part: the current row stays OLD2, no trigger ran in the SetValue (log and rows as asserted).
    [Test]
    procedure O2_OutsideWrite_ThenNoWriteValidate()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        OutsideWrite('OUT2');
        Card.Plain.SetValue('x');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OUT2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OUT2/2;H2/D/OUT2/3;');
        Observer.Verify();
    end;

    // The part's cursor is on its second row when the validate writes every row.
    // CLAIM: the reload keeps the part's cursor on its second row (D, NEW2) (log and rows as asserted).
    [Test]
    procedure Pos1_CursorOnSecondRow_ModifyAll()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('first', CardText(Card, 1));
        Observer.Observe('next', CardNext(Card));
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('first', 'B/OLD2/2');
        Observer.Expect('next', 'Yes');
        Observer.Expect('before', 'D/OLD2/3');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr D;agr D;agcr D;');
        Observer.Expect('setvalue log', 'agr D;agr B;agr D;agr D;agcr D;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'D/NEW2/3');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // The write is in the page field's OnValidate, not in the table field's.
    // CLAIM: a write in the page field's OnValidate reloads the part like one in the table field's OnValidate (log and rows as asserted).
    [Test]
    procedure Src1_PageFieldTrigger()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Page Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // The write is in the host table's OnModify, which the edit of a field without a validate trigger runs.
    // CLAIM: a write in the host table's OnModify does not run at SetValue (stored rows stay OLD2) and the part stays OLD2 (log and rows as asserted).
    [Test]
    procedure Src2_HostOnModify()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Mod Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Src2, then a second host field that writes nothing is edited before the part is read.
    // CLAIM: editing a second host field does not run the pending OnModify either; the part stays OLD2 (log and rows as asserted).
    [Test]
    procedure Src2b_HostOnModify_ThenOtherField()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Mod Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        Card.Plain.SetValue('y');
        Observer.Observe('second setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('second setvalue log', '');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Src2, then the host leaves the record (filter to H1) and returns (filter to H2) before the part is read.
    // CLAIM: the OnModify runs when the host leaves the record; the part then shows NEW2 after the host returns (log and rows as asserted).
    [Test]
    procedure Src2c_HostOnModify_ThenFilterAwayAndBack()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Mod Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        Card.Filter.SetFilter("No.", 'H1');
        Card.Filter.SetFilter("No.", 'H2');
        Observer.Observe('filter log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('filter log', 'agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // The validate inserts a row of a table the part does not show.
    // CLAIM: a validate that writes a table the part does not show does not reload the part (log and rows as asserted).
    [Test]
    procedure Src3_ValidateWritesOtherTable()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Mark Code".SetValue('M1');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Verify();
    end;

    // The validate reads the part table (FindSet) and writes nothing.
    // CLAIM: a validate that only reads the part's table does not reload the part (log and rows as asserted).
    [Test]
    procedure Src4_ValidateOnlyReadsLines()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Read Only".SetValue('x');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Verify();
    end;

    // The validate runs ModifyAll on the part table over a filter that matches no row.
    // CLAIM: a validate whose ModifyAll on the part's table matches no row reloads the part anyway (the triggers ran in the SetValue) (log and rows as asserted).
    [Test]
    procedure Src5_ValidateModifyAllZeroRows()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Zero Rows".SetValue('x');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Verify();
    end;

    // The validate writes every row and then raises an error.
    // CLAIM: a validate that writes and then raises an error rolls its writes back and does not reload the part (log and rows as asserted).
    [Test]
    procedure Err1_ValidateWritesThenRaises()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        asserterror Card."Err Code".SetValue('ERR2');
        Observer.ObserveError('error');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('stored at setvalue', Stored());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('error|text', 'Validation error for Field: Err Code,  Message = ''stop (Select Refresh to discard errors)''');
        Observer.Expect('error|code', 'TestValidation');
        Observer.Expect('setvalue log', '');
        Observer.Expect('stored at setvalue', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;D/OLD2/3;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OLD2/2;H2/D/OLD2/3;');
        Observer.Verify();
    end;

    // The validate calls CurrPage.Update(false) and then writes every row.
    // CLAIM: CurrPage.Update(false) before the write in the validate: the part shows NEW2 (the reload follows the write) (log and rows as asserted).
    [Test]
    procedure Upd1_UpdateFalseThenWrite()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Upd First".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // The validate calls CurrPage.Update(true) and then writes every row.
    // CLAIM: CurrPage.Update(true) before the write in the validate: the part shows NEW2 (log and rows as asserted).
    [Test]
    procedure Upd2_UpdateTrueThenWrite()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Upd True".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Document host, two linked parts, both read before the edit.
    // CLAIM: a Document host reloads both parts after the write (NEW2) (log and rows as asserted).
    [Test]
    procedure Doc1_TwoParts_BothReadBefore()
    var
        Doc: TestPage "LT HVP Doc";
    begin
        Initialize();
        Doc.OpenEdit();
        Doc.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before 1', DocText(Doc, 1));
        Observer.Observe('before 2', DocText(Doc, 2));
        Observer.Observe('open log', Log.Take());
        Doc."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        DocObserve('part 1', Doc, 1);
        DocObserve('part 2', Doc, 2);
        Doc.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('part 1 part', 'B/NEW2/2');
        Observer.Expect('part 1 read log', '');
        Observer.Expect('part 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('part 2 part', 'B/NEW2/2');
        Observer.Expect('part 2 read log', 'agr D;agr D;agcr D;agcr ;');
        Observer.Expect('part 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Document host, no part read before the edit; the second part is read first after it.
    // CLAIM: a Document host with no part read before the edit shows NEW2 in the second part, read first, and in the first (log and rows as asserted).
    [Test]
    procedure Doc2_TwoParts_NoReadBefore()
    var
        Doc: TestPage "LT HVP Doc";
    begin
        Initialize();
        Doc.OpenEdit();
        Doc.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Doc."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        DocObserve('part 2', Doc, 2);
        DocObserve('part 1', Doc, 1);
        Doc.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('part 2 part', 'B/NEW2/2');
        Observer.Expect('part 2 read log', '');
        Observer.Expect('part 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('part 1 part', 'B/NEW2/2');
        Observer.Expect('part 1 read log', 'agr D;agr D;agcr D;agcr ;');
        Observer.Expect('part 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // CLAIM: a Worksheet host reloads its part after the write (NEW2) (log and rows as asserted).
    [Test]
    procedure WS1_Worksheet_ReadBefore()
    var
        Host: TestPage "LT HVP Sheet";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before', WSText(Host, 1));
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        WSObserve('after', Host, 1);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Neighbor cells (not pins). Values only; the trigger logs of these shapes are not measured on BC.
    // NB1: Insert of one line: a view of three rows after the write.
    // CLAIM: the part reloads to B/C/D after a validate that inserts one line (three rows).
    [Test]
    procedure NB1_InsertOne_ThreeRows()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Card."Add One".SetValue('NEW2');
        Observer.Observe('after part', CardText(Card, 1));
        Observer.Observe('after rows', PartRowsOf(Card));
        Card.Close();
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after rows', 'B/OLD2/2;C/NEW2/9;D/OLD2/3;//0;');
        Observer.Verify();
    end;

    // NB2: Insert of two lines: a view of four rows after the write.
    // CLAIM: the part reloads to B/C/D/E after a validate that inserts two lines (four rows).
    [Test]
    procedure NB2_InsertTwo_FourRows()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Card."Add Two".SetValue('NEW2');
        Observer.Observe('after part', CardText(Card, 1));
        Observer.Observe('after rows', PartRowsOf(Card));
        Card.Close();
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after rows', 'B/OLD2/2;C/NEW2/9;D/OLD2/3;E/NEW2/8;//0;');
        Observer.Verify();
    end;

    // NB3: an unlinked part (all stored lines, three rows), the validate writes the head's two lines.
    // CLAIM: the unlinked part standing on its first row (H1/B, not written) shows NEW2 on the later rows.
    [Test]
    procedure NB3_UnlinkedPart_ThreeRows()
    var
        Card: TestPage "LT HVP Unlinked Card";
        Rows: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before', Card.Lines1.Book.Value() + '/' + Card.Lines1."Group Code".Value());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('after part', Card.Lines1.Book.Value() + '/' + Card.Lines1."Group Code".Value());
        if Card.Lines1.First() then
            repeat
                Rows += Card.Lines1.Book.Value() + '/' + Card.Lines1."Group Code".Value() + ';';
            until not Card.Lines1.Next();
        Observer.Observe('after rows', Rows);
        Card.Close();
        Observer.Expect('before', 'B/OLD1');
        Observer.Expect('after part', 'B/OLD1');
        Observer.Expect('after rows', 'B/OLD1;B/NEW2;D/NEW2;/;');
        Observer.Verify();
    end;

    // NB4: the validate commits after writing: the transaction log is incomplete, main's path.
    // CLAIM: the part shows NEW2 (not measured: main's result stays).
    [Test]
    procedure NB4_ValidateCommits()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Card."Commit Code".SetValue('NEW2');
        Observer.Observe('after part', CardText(Card, 1));
        Card.Close();
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Verify();
    end;

    // NB5: the validate calls CurrPage.SaveRecord after writing: main's path.
    // CLAIM: the part shows NEW2 (not measured: main's result stays).
    [Test]
    procedure NB5_ValidateSavesRecord()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Card."Save Code".SetValue('NEW2');
        Observer.Observe('after part', CardText(Card, 1));
        Card.Close();
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Verify();
    end;

    // NB6: Document host with one part: read again as on a Card (corpus PR 2470).
    // CLAIM: the part shows NEW2 (not measured: main's result stays).
    [Test]
    procedure NB6_DocumentHost_OnePart()
    var
        Doc: TestPage "LT HVP Doc One";
    begin
        Initialize();
        Doc.OpenEdit();
        Doc.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before', Doc.Lines1.Book.Value() + '/' + Doc.Lines1."Group Code".Value());
        Doc."Group Code".SetValue('NEW2');
        Observer.Observe('after part', Doc.Lines1.Book.Value() + '/' + Doc.Lines1."Group Code".Value());
        Doc.Close();
        Observer.Expect('before', 'B/OLD2');
        Observer.Expect('after part', 'B/NEW2');
        Observer.Verify();
    end;

    // NB7: the validate deletes every line: an empty view, main's path.
    // CLAIM: the part shows no row (not measured: main's result stays).
    [Test]
    procedure NB7_DeleteAll_EmptyView()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('before', CardText(Card, 1));
        Card."Del All".SetValue('X');
        Observer.Observe('after rows', PartRowsOf(Card));
        Card.Close();
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('after rows', '//0;');
        Observer.Verify();
    end;


    // NB8: the part's page has no source table: the shape does not apply, nothing panics, main's path.
    // CLAIM: the SetValue goes through and the host shows NEW2 (not measured: main's result stays).
    [Test]
    procedure NB8_PartWithoutSourceTable()
    var
        Card: TestPage "LT HVP NoSrc Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", 'H2');
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('host', Card."Group Code".Value());
        Card.Close();
        Observer.Expect('host', 'NEW2');
        Observer.Verify();
    end;

    // The issue's A: always visible part, no read before the edit.
    // CLAIM: a part never read before the host edit shows NEW2 at its first read after a host field's OnValidate wrote its rows; the part's triggers re-ran inside the SetValue (log and rows as asserted).
    [Test]
    procedure Z_A_AlwaysPart_NoReadBefore()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // The part's cursor is on its second row when the validate deletes that row.
    // CLAIM: when the validate deletes the part's current row the part moves to the first row (B) (log and rows as asserted).
    [Test]
    procedure Z_Pos2_CursorOnSecondRow_DeleteIt()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Observer.Observe('first', CardText(Card, 1));
        Observer.Observe('next', CardNext(Card));
        Observer.Observe('before', CardText(Card, 1));
        Observer.Observe('open log', Log.Take());
        Card."Del Row".SetValue(true);
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 1);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('first', 'B/OLD2/2');
        Observer.Expect('next', 'Yes');
        Observer.Expect('before', 'D/OLD2/3');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr D;agr D;agcr D;');
        Observer.Expect('setvalue log', 'agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/OLD2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/OLD2/2;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/OLD2/2;');
        Observer.Verify();
    end;

    // CLAIM: a ListPlus host with no part read before shows NEW2 at the first read (log and rows as asserted).
    [Test]
    procedure Z_LP2_ListPlus_NoReadBefore()
    var
        Host: TestPage "LT HVP ListPlus";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        LPObserve('after', Host, 1);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'open;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // CLAIM: a Worksheet host with no part read before shows NEW2 at the first read (log and rows as asserted).
    [Test]
    procedure Z_WS2_Worksheet_NoReadBefore()
    var
        Host: TestPage "LT HVP Sheet";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        WSObserve('after', Host, 1);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'open;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    local procedure PartRowsOf(var Host: TestPage "LT HVP Card") Rows: Text
    begin
        exit(CardRows(Host, 1));
    end;


    // The issue's B: part shown by a drilldown with CurrPage.Update(false), no read before the edit.
    // CLAIM: the same for a part shown by a drilldown with CurrPage.Update(false): NEW2, reloaded inside the SetValue (log and rows as asserted).
    [Test]
    procedure Z_B_ShownPart_NoReadBefore()
    var
        Card: TestPage "LT HVP Card";
    begin
        Initialize();
        Opened(Card);
        Card.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        CardObserve('after', Card, 2);
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // Document host, only the first part read before the edit; the second part is read first after it.
    // CLAIM: a Document host with only the first part read before shows NEW2 in the second part, read first after the edit (log and rows as asserted).
    [Test]
    procedure Z_Doc3_TwoParts_FirstReadBefore()
    var
        Doc: TestPage "LT HVP Doc";
    begin
        Initialize();
        Doc.OpenEdit();
        Doc.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before 1', DocText(Doc, 1));
        Observer.Observe('open log', Log.Take());
        Doc."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        DocObserve('part 2', Doc, 2);
        DocObserve('part 1', Doc, 1);
        Doc.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('open log', 'open;open;agr B;agr B;agcr B;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;agr B;agr D;agr B;agr B;agcr B;');
        Observer.Expect('part 2 part', 'B/NEW2/2');
        Observer.Expect('part 2 read log', '');
        Observer.Expect('part 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('part 1 part', 'B/NEW2/2');
        Observer.Expect('part 1 read log', 'agr D;agr D;agcr D;agcr ;');
        Observer.Expect('part 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;

    // A part with OnOpenPage, OnFindRecord and OnNextRecord: the same write, read before the edit.
    // CLAIM: a part with OnFindRecord and OnNextRecord shows NEW2 and logs the reload in the SetValue (log and rows as asserted).
    [Test]
    procedure Z_F1_PartFindNextTriggers()
    var
        Card: TestPage "LT HVP Find Card";
        Rows: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", 'H2');
        Observer.Observe('before', Card.Lines.Book.Value() + '/' + Card.Lines."Group Code".Value() + '/' + Card.Lines.Qty.Value());
        Observer.Observe('open log', Log.Take());
        Card."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('after part', Card.Lines.Book.Value() + '/' + Card.Lines."Group Code".Value() + '/' + Card.Lines.Qty.Value());
        Observer.Observe('after read log', Log.Take());
        if Card.Lines.First() then
            repeat
                Rows += Card.Lines.Book.Value() + '/' + Card.Lines."Group Code".Value() + '/' + Card.Lines.Qty.Value() + ';';
            until not Card.Lines.Next();
        Observer.Observe('after rows', Rows);
        Observer.Observe('after rows log', Log.Take());
        Card.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('open log', 'open;find =><;agr B;next 1>0;next -1>0;find =;agr B;agcr B;find =><;agr B;next 1>1;agr D;next 1>0;agr B;next -1>0;find =;agr B;agcr B;');
        Observer.Expect('setvalue log', 'agr B;agr D;agr B;agr B;agcr B;find =>;agr B;next 1>1;agr D;next 1>0;agr B;next -1>0;find =;agr B;agcr B;');
        Observer.Expect('after part', 'B/NEW2/2');
        Observer.Expect('after read log', '');
        Observer.Expect('after rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after rows log', 'agr D;find =;agr D;agcr D;agcr ;');
        Observer.Expect('stored', 'H1/B/OLD1/1;H2/B/NEW2/2;H2/D/NEW2/3;');
        Observer.Verify();
    end;
}
