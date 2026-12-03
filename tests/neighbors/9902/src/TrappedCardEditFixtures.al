// local object: the enum values, filter, relation, insert and page callbacks form the behavior under test.
// local object: the trace records host and part callback counts without inspecting system tables.
enum 50867 "PG Trapped Card Kind"
{
    value(0; Other) { }
    value(1; Selected) { }
}

table 50867 "PG Trapped Card Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Title; Text[30]) { }
        field(3; Note; Text[30]) { }
        field(4; Description; Text[30]) { }
        field(5; "Kind Filter"; Enum "PG Trapped Card Kind") { FieldClass = FlowFilter; }
        field(6; Target; Code[10])
        {
            TableRelation = "PG Trapped Card Target".Code where(Kind = field("Kind Filter"));
        }
        field(7; Choice; Code[10])
        {
            trigger OnValidate()
            begin
                Validate(Target, Choice);
            end;
        }
    }

    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    begin
        if Id = 0 then
            Id := 10;
    end;
}

table 50868 "PG Trapped Card Detail"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Header Id"; Integer) { }
        field(2; Id; Integer) { }
        field(3; DetailText; Text[30]) { }
    }
    keys { key(PK; "Header Id", Id) { Clustered = true; } }
}

table 50869 "PG Trapped Card Target"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Kind; Enum "PG Trapped Card Kind") { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

page 50867 "PG Trapped Card"
{
    PageType = Card;
    SourceTable = "PG Trapped Card Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Fields)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Title; Rec.Title) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Choice; Rec.Choice) { ApplicationArea = All; }
                field(Target; Rec.Target) { ApplicationArea = All; }
            }
            part(Entries; "PG Trapped Card Part")
            {
                ApplicationArea = All;
                SubPageLink = "Header Id" = field(Id);
            }
            part(OtherEntries; "PG Trapped Card Part")
            {
                ApplicationArea = All;
                SubPageLink = "Header Id" = field(Id);
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Trace.HostNew();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        // Keep the host current-record callback in the trapped Card lifecycle under test.
        CurrentId := Rec.Id;
    end;

    var
        CurrentId: Integer;
}

page 50868 "PG Trapped Card Part"
{
    PageType = ListPart;
    SourceTable = "PG Trapped Card Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field(DetailText; Rec.DetailText) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Trace.PartCurrent();
    end;
}

codeunit 50868 "PG Trapped Card Trace"
{
    SingleInstance = true;

    var
        HostNewCalls: Integer;
        PartCurrentCalls: Integer;

    procedure Reset()
    begin
        Clear(HostNewCalls);
        Clear(PartCurrentCalls);
    end;

    procedure HostNew()
    begin
        HostNewCalls += 1;
    end;

    procedure PartCurrent()
    begin
        PartCurrentCalls += 1;
    end;

    procedure HostNewCount(): Integer
    begin
        exit(HostNewCalls);
    end;

    procedure PartCurrentCount(): Integer
    begin
        exit(PartCurrentCalls);
    end;
}
