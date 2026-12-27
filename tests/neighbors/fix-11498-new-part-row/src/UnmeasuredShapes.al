// Shapes next to the measured ones that no corpus cell measures. Each keeps the answer of main: a row the test only moved to, a row
// the part's code saved before Update(false), a part whose OnInsertRecord says no, a CardPart.

page 85170 "NPX RS Upd"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 85180 "NPX RS Host Upd"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX RS Upd")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }
}

page 85171 "NPX RS SaveUpd"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 85181 "NPX RS Host SaveUpd"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX RS SaveUpd")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }
}

page 85172 "NPX RS NoIns"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;
}

page 85182 "NPX RS Host NoIns"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX RS NoIns")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }
}

page 85173 "NPX RS NoInsB"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;
}

page 85183 "NPX RS Host NoInsB"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX RS NoInsB")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }
}

page 85174 "NPX RS CardB"
{
    PageType = CardPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Row)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 85184 "NPX RS Host CardB"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX RS CardB")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }
}

codeunit 85190 "NPX RS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        Head: Record "NPX Head";
        Line: Record "NPX Line";
        i: Integer;
    begin
        Line.DeleteAll(false);
        Head.DeleteAll(false);
        Head."No." := 'H1';
        Head.Insert(false);
        for i := 1 to 3 do begin
            Line.Init();
            Line."Doc No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Insert(false);
        end;
    end;

    local procedure Verify(Shown: Text; Expected: Text)
    var
        Line: Record "NPX Line";
        Got: Text;
    begin
        Got := 'line=' + Shown + ' stored=';
        if Line.FindSet() then
            repeat
                Got += ' ' + Format(Line."Line No.") + ':' + Line.Item;
            until Line.Next() = 0;
        if Got <> Expected then
            Error('got <%1>', Got);
    end;

    [Test]
    procedure MovedToRow_UpdateTrue()
    var
        Host: TestPage "NPX RS Host Upd";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ItemF.SetValue('NEW');
        Shown := Host.Lines.LineNoF.Value();
        Host.Close();
        Verify(Shown, 'line=20000 stored= 10000: 20000:NEW 30000:');
    end;

    [Test]
    procedure SavedByCode_ThenUpdateFalse()
    var
        Host: TestPage "NPX RS Host SaveUpd";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Shown := Host.Lines.LineNoF.Value();
        Host.Close();
        Verify(Shown, 'line=15000 stored= 10000: 15000:NEW 20000: 30000:');
    end;

    [Test]
    procedure InsertDenied_UpdateTrue()
    var
        Host: TestPage "NPX RS Host NoIns";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Shown := Host.Lines.LineNoF.Value();
        Host.Close();
        Verify(Shown, '');
    end;

    [Test]
    procedure Both_InsertDenied_UpdateTrue()
    var
        Host: TestPage "NPX RS Host NoInsB";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Shown := Host.Lines.LineNoF.Value();
        Host.Close();
        Verify(Shown, '');
    end;

    [Test]
    procedure Both_CardPart_UpdateFalse()
    var
        Host: TestPage "NPX RS Host CardB";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Shown := Host.Lines.LineNoF.Value();
        Host.Close();
        Verify(Shown, '');
    end;
}
