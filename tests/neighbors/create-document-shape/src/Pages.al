table 54760 "N12785 Host"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 54761 "N12785 Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; "Ship Code"; Code[10]) { }
        field(5; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "Doc Type", "No.") { Clustered = true; } }
}

table 54762 "N12785 Line"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "Doc No."; Code[10]) { }
        field(3; "Line No."; Integer) { }
    }
    keys { key(PK; "Doc Type", "Doc No.", "Line No.") { Clustered = true; } }
}

codeunit 54760 "N12785 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Doc(Step: Text; var Rec: Record "N12785 Doc")
    begin
        Add(StrSubstNo('%1[%2,%3,%4]', Step, Rec."Doc Type", Rec."Sell-to No.", Rec."Ship Code"));
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Verify(Expected: Text)
    begin
        if DelChr(Entries, '>') <> Expected then
            Error('expected <%1>, got <%2>', Expected, Entries);
    end;
}

page 54760 "N12785 Lines"
{
    PageType = ListPart;
    SourceTable = "N12785 Line";

    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add(StrSubstNo('line[%1,%2]', Rec."Doc Type", Rec."Doc No."));
    end;

    var
        Log: Codeunit "N12785 Log";
}

page 54761 "N12785 Info"
{
    PageType = CardPart;
    SourceTable = "N12785 Host";

    layout { area(Content) { field(Name; Rec.Name) { ApplicationArea = All; } } }
}

// The bare host of the cells, and the host of the reported shape: RefreshOnActivate, a FactBox, a FlowFilter from OnOpenPage.
page 54762 "N12785 HBase"
{
    PageType = Card;
    SourceTable = "N12785 Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(NewCard) { ApplicationArea = All; RunObject = page "N12785 Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(NewList) { ApplicationArea = All; RunObject = page "N12785 List"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(NewDelayed) { ApplicationArea = All; RunObject = page "N12785 Delayed"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(NewSet) { ApplicationArea = All; RunObject = page "N12785 DocSet"; RunPageMode = Create; }
        }
    }
}

// The D6 target of the plain-host cells: the lines link a value the view gave, the FactBox a field OnNewRecord sets.
page 54769 "N12785 DocSet"
{
    PageType = Document;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "N12785 Lines") { ApplicationArea = All; SubPageLink = "Doc Type" = field("Doc Type"); }
        }
        area(FactBoxes) { part(Info; "N12785 InfoLog") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."Sell-to No." := 'H2';
        Log.Doc('new', Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Doc('insert', Rec);
        exit(true);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Doc('cur', Rec);
    end;

    var
        Log: Codeunit "N12785 Log";
}

page 54770 "N12785 InfoLog"
{
    PageType = CardPart;
    SourceTable = "N12785 Host";

    layout { area(Content) { field(Name; Rec.Name) { ApplicationArea = All; } } }

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add(StrSubstNo('info[%1]', Rec."No."));
    end;

    var
        Log: Codeunit "N12785 Log";
}

page 54763 "N12785 HFull"
{
    PageType = Card;
    SourceTable = "N12785 Host";
    RefreshOnActivate = true;

    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Info; "N12785 Info") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    actions
    {
        area(Processing)
        {
            action(NewCard) { ApplicationArea = All; RunObject = page "N12785 Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(NewDoc) { ApplicationArea = All; RunObject = page "N12785 Document"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

page 54764 "N12785 HFiltered"
{
    PageType = Card;
    SourceTable = "N12785 Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(NewCard) { ApplicationArea = All; RunObject = page "N12785 Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("No.", 'H1');
    end;
}

page 54765 "N12785 Card"
{
    PageType = Card;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Log.Doc('validate', Rec);
                end;
            }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            field(ShipOther; Rec."Ship Code")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Rec."Sell-to No." := 'H2';
                end;
            }
            field(ShipOwn; Rec."Ship Code")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Rec."Ship Code" := 'S2';
                end;
            }
            field(ShipError; Rec."Ship Code")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Error('own error');
                end;
            }
            field(ShipUpdate; Rec."Ship Code")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Update(false);
                end;
            }
            field(ShipClose; Rec."Ship Code")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Doc('open', Rec);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Doc('new', Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Doc('insert', Rec);
        exit(true);
    end;

    var
        Log: Codeunit "N12785 Log";
}

page 54766 "N12785 Document"
{
    PageType = Document;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    RefreshOnActivate = true;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Log.Doc('validate', Rec);
                end;
            }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "N12785 Lines") { ApplicationArea = All; SubPageLink = "Doc Type" = field("Doc Type"), "Doc No." = field("No."); }
        }
        area(FactBoxes) { part(Info; "N12785 Info") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnOpenPage()
    begin
        Log.Add(Format(Rec.RecordId()));
        Rec.SetRange("Date Filter", 0D, WorkDate());
        Log.Doc('open', Rec);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Doc('new', Rec);
        if Rec.GetFilter("Sell-to No.") <> '' then
            Rec.Validate("Sell-to No.", Rec.GetRangeMin("Sell-to No."));
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Doc('insert', Rec);
        exit(true);
    end;

    var
        Log: Codeunit "N12785 Log";
}

page 54767 "N12785 List"
{
    PageType = List;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } field(Ship; Rec."Ship Code") { ApplicationArea = All; } } } }
}

page 54768 "N12785 Delayed"
{
    PageType = Card;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    DelayedInsert = true;

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Ship; Rec."Ship Code") { ApplicationArea = All; } } }
}
