codeunit 60900 "NB12354 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

table 60900 "NB12354 Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Factor; Integer) { }
    }
}

table 60901 "NB12354 Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Figure; Integer) { }
    }
}

page 60900 "NB12354 Plain"
{
    PageType = ListPart;
    SourceTable = "NB12354 Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB12354 Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec.Figure));
    end;

    procedure Build(NewFactor: Integer; Asks: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec.Insert();
        for i := 1 to Asks do
            CurrPage.Update(false);
    end;
}
page 60901 "NB12354 Curr"
{
    PageType = ListPart;
    SourceTable = "NB12354 Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB12354 Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec.Figure));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C');
    end;

    procedure Build(NewFactor: Integer; Asks: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec.Insert();
        for i := 1 to Asks do
            CurrPage.Update(false);
    end;
}
page 60902 "NB12354 Stored"
{
    PageType = ListPart;
    SourceTable = "NB12354 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB12354 Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec.Figure));
    end;

    procedure Build(NewFactor: Integer; Asks: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec.Insert();
        for i := 1 to Asks do
            CurrPage.Update(false);
    end;
}
page 60903 "NB12354 Viewed"
{
    PageType = ListPart;
    SourceTable = "NB12354 Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB12354 Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec.Figure));
    end;

    procedure Build(NewFactor: Integer; Asks: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec.Insert();
        for i := 1 to Asks do
            CurrPage.Update(false);
    end;
}
page 60910 "NB12354 Card"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60911 "NB12354 ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60912 "NB12354 Curr Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Curr")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60913 "NB12354 Stored Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Stored")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60914 "NB12354 View Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Viewed")
            {
                ApplicationArea = All;
                SubPageView = sorting("Line No.");
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60915 "NB12354 Three Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 3);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60916 "NB12354 Field Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; Rec.Factor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(Rec.Factor, 1);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60917 "NB12354 Update Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                    CurrPage.Update(false);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60918 "NB12354 Two Parts"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                    CurrPage.More.Page.Build(ShownFactor, 1);
                end;
            }
            part(More; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60919 "NB12354 Temp Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Shown; ShownFactor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(ShownFactor, 1);
                end;
            }
            part(Lines; "NB12354 Plain")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        ShownFactor: Integer;

    trigger OnOpenPage()
    begin
        Rec."No." := 'A';
        Rec.Insert();
        CurrPage.Lines.Page.Build(1, 0);
    end;
}
page 60920 "NB12354 Rows Part"
{
    PageType = ListPart;
    SourceTable = "NB12354 Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB12354 Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec.Figure));
    end;

    procedure Build(NewFactor: Integer; Asks: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Rec.DeleteAll();
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Line No." := i;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        for i := 1 to Asks do
            CurrPage.Update(false);
    end;
}
page 60921 "NB12354 Quiet Host"
{
    PageType = Card;
    SourceTable = "NB12354 Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Shown; Shown)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(Shown, 1);
                end;
            }
            // No OnValidate.
            field(Quiet; Quiet) { ApplicationArea = All; }
            part(Lines; "NB12354 Rows Part") { ApplicationArea = All; }
        }
    }

    var
        Shown: Integer;
        Quiet: Integer;

    trigger OnOpenPage()
    begin
        Shown := 1;
        CurrPage.Lines.Page.Build(1, 0);
    end;
}

codeunit 60901 "NB12354 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB12354 Log";

    [Test]
    procedure MeasuredShape()
    var
        Card: TestPage "NB12354 Card";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure ListPlusHost()
    var
        Card: TestPage "NB12354 ListPlus Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure CardOpenView()
    var
        Card: TestPage "NB12354 Card";
        Seen: Text;
    begin
        Initialize();
        Card.OpenView();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure PartWithCurrTrigger()
    var
        Card: TestPage "NB12354 Curr Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure StoredPart()
    var
        Card: TestPage "NB12354 Stored Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure LinkWithView()
    var
        Card: TestPage "NB12354 View Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure ThreeAsks()
    var
        Card: TestPage "NB12354 Three Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure RecordFieldControl()
    var
        Card: TestPage "NB12354 Field Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure HostAsksItsOwnUpdate()
    var
        Card: TestPage "NB12354 Update Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure TwoPartsBothFilled()
    var
        Card: TestPage "NB12354 Two Parts";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure TemporaryHost()
    var
        Card: TestPage "NB12354 Temp Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            Seen += Card.Lines.Figure.Value();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure QuietControlSetBeforeClose()
    var
        Card: TestPage "NB12354 Quiet Host";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Log.Take();
        Card.Shown.SetValue(2);
        Seen := Log.Take();
        if Card.Lines.First() then
            if Card.Lines.Next() then
                Seen += Card.Lines.Figure.Value();
        Card.Quiet.SetValue(5);
        Log.Take();
        Card.Close();
        Error('seen %1 %2', Seen, Log.Take());
    end;

    [Test]
    procedure OpensAlike()
    var
        Card: TestPage "NB12354 Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.Close();
    end;

    local procedure Initialize()
    var
        Head: Record "NB12354 Head";
        Row: Record "NB12354 Row";
    begin
        Head.DeleteAll();
        Row.DeleteAll();
        Head."No." := 'A';
        Head.Insert();
        Log.Take();
    end;
}
