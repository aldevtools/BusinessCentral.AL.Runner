// The mark `dialog-close-refused` on a read of a released Page variable form: none where main's kept form answers the same.

table 64670 "NBM Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 64750 "NBM Opens"
{
    SingleInstance = true;

    var
        Opens: Integer;
        InsertOnSecond: Boolean;

    procedure Reset(Insert: Boolean)
    begin
        Opens := 0;
        InsertOnSecond := Insert;
    end;

    procedure Opened()
    var
        Row: Record "NBM Row";
    begin
        Opens += 1;
        if InsertOnSecond and (Opens = 2) then begin
            Row.Id := 0;
            Row.Insert();
        end;
    end;
}

page 64666 "NBM Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NBM Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Opens: Codeunit "NBM Opens";
    begin
        Opens.Opened();
    end;
}

page 64667 "NBM Temp Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NBM Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Tag: Text;

    procedure SetTag(NewTag: Text)
    begin
        Tag := NewTag;
    end;

    procedure ReadRec(): Integer
    begin
        exit(Rec.Count());
    end;

    procedure ReadTag(): Text
    begin
        exit(Tag);
    end;
}

codeunit 64751 "NBM Tests 64751"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Opens: Codeunit "NBM Opens";
        Shown: Text;

    local procedure Seed(Rows: Integer; InsertOnSecondOpen: Boolean)
    var
        Row: Record "NBM Row";
        i: Integer;
    begin
        Opens.Reset(InsertOnSecondOpen);
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Insert();
        end;
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure OnlyRow_RunTwice()
    var
        Row: Record "NBM Row";
        P: Page "NBM Card";
    begin
        Seed(1, false);
        Row.Get(1);
        P.SetRecord(Row);
        P.Run();
        P.Run();
    end;

    [Test]
    [HandlerFunctions('HCardShows')]
    procedure SecondOfTwoRows_RunTwice()
    var
        Row: Record "NBM Row";
        P: Page "NBM Card";
    begin
        Seed(2, false);
        Row.Get(2);
        P.SetRecord(Row);
        Shown := '';
        P.Run();
        P.Run();
        // Business Central shows row 2, then row 1 (BC 28.5, probe cell P6_Co_2).
        if Shown <> '2;1;' then
            Error('shows %1', Shown);
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure OnlyRow_RunThenGetRecord()
    var
        Row: Record "NBM Row";
        P: Page "NBM Card";
    begin
        Seed(1, false);
        Row.Get(1);
        P.SetRecord(Row);
        P.Run();
        Clear(Row);
        P.GetRecord(Row);
        Error('%1', Row.Id);
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure OnlyRow_SecondOpenInsertsRow()
    var
        Row: Record "NBM Row";
        P: Page "NBM Card";
    begin
        Seed(1, true);
        Row.Get(1);
        P.SetRecord(Row);
        P.Run();
        P.Run();
    end;

    [Test]
    [HandlerFunctions('HTemp')]
    procedure TempVars_CallReadingNoVar()
    var
        P: Page "NBM Temp Card";
    begin
        P.SetTag('doc');
        P.Run();
        if P.ReadRec() <> 0 then
            Error('rows');
    end;

    [Test]
    [HandlerFunctions('HTemp')]
    procedure TempVars_CallReadingVar()
    var
        P: Page "NBM Temp Card";
    begin
        P.SetTag('doc');
        P.Run();
        Error('[%1]', P.ReadTag());
    end;

    [Test]
    [HandlerFunctions('HTemp')]
    procedure TempVars_UnreadThenReadingVar()
    var
        P: Page "NBM Temp Card";
    begin
        P.SetTag('doc');
        P.Run();
        P.ReadRec();
        Error('[%1]', P.ReadTag());
    end;

    [Test]
    [HandlerFunctions('HTemp')]
    procedure TempVars_UnreadThenRun()
    var
        P: Page "NBM Temp Card";
    begin
        P.SetTag('doc');
        P.Run();
        P.ReadRec();
        P.Run();
    end;

    [PageHandler]
    procedure HCard(var P: TestPage "NBM Card")
    begin
    end;

    [PageHandler]
    procedure HCardShows(var P: TestPage "NBM Card")
    begin
        Shown += P.Id.Value() + ';';
    end;

    [PageHandler]
    procedure HTemp(var P: TestPage "NBM Temp Card")
    begin
    end;
}
