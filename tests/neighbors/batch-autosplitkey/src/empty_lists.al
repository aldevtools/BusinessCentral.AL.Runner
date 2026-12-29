// An empty list on every kind of page that keeps the pinned AutoSplitKey rule: which number the first line gets after each way
// to its blank line. The pins are "LT QJ Part Propagation Tests" QT_ValPartSplit_Empty_Last_ThenType (10000) and
// QT_ValPartSplit_Empty_New_ThenType (20000), on a part of a Card. A test ends with "OBS": the text must be what main shows.
// The parts have OnNewRecord: Last() on an empty part starts the blank line again only then.
page 50135 "ANU Trigger Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;
}

page 50142 "ANU New Record Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 50136 "ANU Trigger Card"
{
    PageType = Card;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANU Trigger Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

page 50137 "ANU Trigger Document"
{
    PageType = Document;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANU Trigger Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

// A measured part on a host no cell has.
page 50138 "ANU List Plus Host"
{
    PageType = ListPlus;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANU New Record Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

page 50139 "ANU Empty Temp Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    SourceTableTemporary = true;
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", 0, '', BelowxRec);
    end;
}

page 50140 "ANU Empty Temp Document"
{
    PageType = Document;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANU Empty Temp Part") { }
        }
    }
}

page 50141 "ANU Trigger Worksheet"
{
    PageType = Worksheet;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;
}

codeunit 50124 "ANU Empty Lists"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "ANA Row";
        Head: Record "ANA Head";
        Log: Codeunit "ANA Log";
    begin
        Row.DeleteAll();
        Head.DeleteAll();
        Head.Code := 'H';
        Head.Insert();
        Log.Clear();
        Commit();
    end;

    // The numbers of the stored lines, or those OnInsertRecord saw over a temporary table.
    local procedure Numbers(Step: Integer): Text
    var
        Row: Record "ANA Row";
        Log: Codeunit "ANA Log";
        Found: Text;
    begin
        if Row.FindSet() then
            repeat
                Found += ' ' + Format(Row."Line No.", 0, 9);
            until Row.Next() = 0
        else
            Found := ' ' + Log.Get();
        exit(StrSubstNo('%1:%2|', Step, Found));
    end;

    [Test]
    procedure CardPart_FirstLine()
    var
        P: TestPage "ANU Trigger Card";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 8 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Lines.Last();
                3:
                    begin
                        P.Lines.Last();
                        P.Lines.Last();
                    end;
                4:
                    begin
                        P.Lines.Last();
                        P.Lines.New();
                    end;
                5:
                    P.Lines.New();
                6:
                    begin
                        P.Lines.New();
                        P.Lines.New();
                    end;
                7:
                    P.Lines.First();
                8:
                    P.Lines.Next();
            end;
            P.Lines.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure CardPart_NewThenLast()
    var
        P: TestPage "ANU Trigger Card";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.New();
        P.Lines.Last();
        P.Lines.Name.SetValue('n');
        P.Close();
        Error('OBS %1', Numbers(1));
    end;

    [Test]
    procedure CardPart_SecondLineAfterLast()
    var
        P: TestPage "ANU Trigger Card";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.Last();
        P.Lines.Name.SetValue('n');
        P.Lines.Next();
        P.Lines.Name.SetValue('o');
        P.Close();
        Error('OBS %1', Numbers(1));
    end;

    [Test]
    procedure DocumentPart_FirstLine()
    var
        P: TestPage "ANU Trigger Document";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Lines.Last();
                3:
                    begin
                        P.Lines.Last();
                        P.Lines.Last();
                    end;
                4:
                    begin
                        P.Lines.Last();
                        P.Lines.New();
                    end;
                5:
                    P.Lines.New();
            end;
            P.Lines.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListPlusPart_FirstLine()
    var
        P: TestPage "ANU List Plus Host";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Lines.Last();
                3:
                    begin
                        P.Lines.Last();
                        P.Lines.Last();
                    end;
                4:
                    begin
                        P.Lines.Last();
                        P.Lines.New();
                    end;
                5:
                    P.Lines.New();
            end;
            P.Lines.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure TempDocumentPart_FirstLine()
    var
        P: TestPage "ANU Empty Temp Document";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Lines.Last();
                3:
                    begin
                        P.Lines.Last();
                        P.Lines.Last();
                    end;
                4:
                    begin
                        P.Lines.Last();
                        P.Lines.New();
                    end;
                5:
                    P.Lines.New();
            end;
            P.Lines.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListPlus_FirstLine()
    var
        P: TestPage "ANU List Plus";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Last();
                3:
                    begin
                        P.Last();
                        P.Last();
                    end;
                4:
                    begin
                        P.Last();
                        P.New();
                    end;
                5:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListWithAnotherTrigger_FirstLine()
    var
        P: TestPage "ANU Trigger List";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Last();
                3:
                    begin
                        P.Last();
                        P.Last();
                    end;
                4:
                    begin
                        P.Last();
                        P.New();
                    end;
                5:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    // The blank line of a list whose key field has a filter takes the filter's value.
    [Test]
    procedure ListWithAKeyFilter_FirstLine()
    var
        P: TestPage "ANU Trigger List";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 5 do begin
            Seed();
            P.OpenEdit();
            P.Filter.SetFilter("Head Code", 'H');
            case Step of
                2:
                    P.Last();
                3:
                    begin
                        P.Last();
                        P.Last();
                    end;
                4:
                    begin
                        P.Last();
                        P.New();
                    end;
                5:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListWithAnotherProperty_FirstLine()
    var
        P: TestPage "ANU Property List";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 3 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Last();
                3:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListWithAnExtension_FirstLine()
    var
        P: TestPage "ANU Extended List";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 3 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Last();
                3:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure WorksheetWithAnotherTrigger_FirstLine()
    var
        P: TestPage "ANU Trigger Worksheet";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 3 do begin
            Seed();
            P.OpenEdit();
            case Step of
                2:
                    P.Last();
                3:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListRunOnATempRecord_FirstLine()
    var
        TempRow: Record "ANA Row" temporary;
        P: TestPage "ANA Insert List";
        Seen: Text;
        Step: Integer;
    begin
        for Step := 1 to 3 do begin
            Seed();
            TempRow.DeleteAll();
            P.Trap();
            Page.Run(Page::"ANA Insert List", TempRow);
            case Step of
                2:
                    P.Last();
                3:
                    P.New();
            end;
            P.Name.SetValue('n');
            P.Close();
            Seen += Numbers(Step);
        end;
        Error('OBS %1', Seen);
    end;
}
