// Each page varies one fact from the measured trapped Card.
page 50869 "PG Card Subscriber Part"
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
            part(OtherEntries; "PG Card Part Subscriber Only")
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

page 50870 "PG Card Split Part"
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
            part(OtherEntries; "PG Card Part AutoSplitKey")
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

page 50871 "PG Card Control Validate"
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
                field(Title; Rec.Title)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Description := 'Changed by control';
                    end;
                }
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

page 50872 "PG Card View Filter"
{
    PageType = Card;
    SourceTable = "PG Trapped Card Header";
    SourceTableView = where("Kind Filter" = const(Selected));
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

page 50873 "PG Card Part Subscriber Only"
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
}

page 50874 "PG Card Part AutoSplitKey"
{
    PageType = ListPart;
    AutoSplitKey = true;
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

codeunit 50869 "PG Card Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"PG Card Part Subscriber Only", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure PartCurrent(var Rec: Record "PG Trapped Card Detail")
    var
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Trace.PartCurrent();
    end;
}
