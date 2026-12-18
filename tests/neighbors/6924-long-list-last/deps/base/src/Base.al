// The base app of the neighbors of al-runner issue 6924: the tables, the log and a list page the way a base application
// ships one (OnOpenPage, three FactBoxes on two tables, one of them hidden, a control hidden by a global, a row trigger that
// assigns a field of Rec and calls a codeunit). The test app extends the page with a page extension of its own.
table 63490 "NB LL Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 63491 "NB LL Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 63492 "NB LL Log"
{
    SingleInstance = true;

    var
        Kinds: List of [Text];
        Ids: List of [Integer];

    procedure Add(Kind: Text; Id: Integer)
    begin
        Kinds.Add(Kind);
        Ids.Add(Id);
    end;

    procedure Take() Result: Text
    var
        Kind: Text;
        Index: Integer;
        Last: Integer;
        Step: Integer;
    begin
        Result := Format(Ids.Count()) + ':';
        Index := 1;
        while Index <= Ids.Count() do begin
            Kind := Kinds.Get(Index);
            Last := Index;
            Step := 0;
            while Continues(Last, Kind, Step) do begin
                if Step = 0 then
                    Step := Ids.Get(Last + 1) - Ids.Get(Last);
                Last += 1;
            end;
            Result += ' ' + Kind + RunText(Ids.Get(Index), Ids.Get(Last));
            Index := Last + 1;
        end;
        Clear(Kinds);
        Clear(Ids);
    end;

    local procedure Continues(At: Integer; Kind: Text; Step: Integer): Boolean
    begin
        if At >= Ids.Count() then
            exit(false);
        if Kinds.Get(At + 1) <> Kind then
            exit(false);
        if Step = 0 then
            exit(Abs(Ids.Get(At + 1) - Ids.Get(At)) = 1);
        exit(Ids.Get(At + 1) - Ids.Get(At) = Step);
    end;

    local procedure RunText(First: Integer; Last: Integer): Text
    begin
        if First = Last then
            exit(Format(First));
        exit(Format(First) + '..' + Format(Last));
    end;
}

page 63520 "NB LL Rich"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; Visible = ShowName; }
            }
        }
        area(FactBoxes)
        {
            part(Same; "NB LL RichSame")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
            part(Other; "NB LL RichOther")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
            part(Hidden; "NB LL RichSame")
            {
                ApplicationArea = All;
                Visible = false;
                SubPageLink = Id = field(Id);
            }
        }
    }

    trigger OnOpenPage()
    begin
        ShowName := true;
        Opened += 1;
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.Name := 'X' + Format(Rec.Id);
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
        ShowName: Boolean;
        Opened: Integer;
}

page 63521 "NB LL RichSame"
{
    PageType = CardPart;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(PartId; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('P', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63522 "NB LL RichOther"
{
    PageType = CardPart;
    SourceTable = "NB LL Other";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(PartId; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('O', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}
