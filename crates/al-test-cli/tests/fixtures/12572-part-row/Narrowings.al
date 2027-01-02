// A temporary ListPart below its first row, rebuilt by the host's control OnValidate with the part's Rec left on the row the
// client stands on. The shapes no cell measured keep the read of that row before the window.
codeunit 50100 "NRW Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Updates: Integer;
        Saves: Boolean;

    procedure Plan(NewUpdates: Integer; NewSaves: Boolean)
    begin
        Updates := NewUpdates;
        Saves := NewSaves;
    end;

    procedure UpdateCount(): Integer
    begin
        exit(Updates);
    end;

    procedure UpdateSaves(): Boolean
    begin
        exit(Saves);
    end;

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

table 50100 "NRW Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "NRW Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Figure; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 50100 "NRW Part"
{
    PageType = ListPart;
    SourceTable = "NRW Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NRW Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Build(NewFactor: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Log.Add('B');
        Rec.DeleteAll();
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Line No." := i;
            Rec.Insert();
        end;
        if Rec.Get(2) then;
        for i := 1 to Log.UpdateCount() do
            CurrPage.Update(Log.UpdateSaves());
        Log.Add('b');
    end;
}

page 50101 "NRW Card"
{
    PageType = Card;
    SourceTable = "NRW Head";

    layout
    {
        area(Content)
        {
            field(Factor; Factor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(Factor);
                end;
            }
            part(Lines; "NRW Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OneLog)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
        }
    }

    var
        Log: Codeunit "NRW Log";
        Factor: Integer;

    trigger OnOpenPage()
    begin
        Factor := 1;
        CurrPage.Lines.Page.Build(Factor);
    end;
}

codeunit 50102 T
{
    Subtype = Test;

    var
        Log: Codeunit "NRW Log";

    // Business Central's reads (corpus PR 3317, codeunit "PAG HA Grid Tests", Action and LaterSet with Rec on row two), but for
    // the two tests that say otherwise.
    [Test]
    procedure UpdateFalseAfterAction()
    begin
        Check(true, true, 1, false, 'B;b;R2;R3;R2;R1;|R2;');
    end;

    // Issue 13038: Business Central reads row two once before row three, not twice; the runner does not know where the code left Rec.
    [Test]
    procedure NoUpdateAfterAction()
    begin
        Check(true, true, 0, false, 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure UpdateTrueAfterAction()
    begin
        Check(true, true, 1, true, 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure TwoUpdatesAfterAction()
    begin
        Check(true, true, 2, false, 'B;b;R2;R3;R2;R1;|R2;');
    end;

    // The answer given before, for an action while the client is on row one (issue 13038).
    [Test]
    procedure FirstRowAfterAction()
    begin
        Check(false, true, 1, false, 'B;b;|');
    end;

    [Test]
    procedure UpdateFalseWithoutAction()
    begin
        Check(true, false, 1, false, 'B;b;R2;R3;R2;R1;|R2;');
    end;

    local procedure Check(Below: Boolean; Act: Boolean; Updates: Integer; Saves: Boolean; Expected: Text)
    var
        Head: Record "NRW Head";
        Card: TestPage "NRW Card";
        Trace: Text;
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Commit();
        Log.Plan(1, false);
        Card.OpenEdit();
        Card.Lines.Next();
        Card.Factor.SetValue(2);
        if not Below then
            Card.Lines.First();
        if Act then
            Card.OneLog.Invoke();
        if Log.Take() <> '' then;
        Log.Plan(Updates, Saves);
        Card.Factor.SetValue(3);
        Trace := Log.Take();
        Card.Close();
        Trace += '|' + Log.Take();
        if Trace <> Expected then
            Error('GOT<%1>', Trace);
    end;
}
