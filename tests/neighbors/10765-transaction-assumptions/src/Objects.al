table 50100 "NB TT Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Commit Now"; Boolean)
        {
            trigger OnValidate()
            begin
                Commit();
            end;
        }
        field(3; "Other No."; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Other: Record "NB TT Row";
    begin
        Other."Entry No." := "Other No.";
        Other.Insert();
    end;
}

report 50101 "NB TT Commit Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Commit();
    end;
}

report 50102 "NB TT Plain Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

report 50103 "NB TT Update Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Update;

    trigger OnPreReport()
    var
        Marker: Record "NB TT Row";
    begin
        Marker."Entry No." := MarkerNo;
        Marker.Insert();
    end;

    var
        MarkerNo: Integer;

    procedure SetMarker(NewMarkerNo: Integer)
    begin
        MarkerNo := NewMarkerNo;
    end;
}

codeunit 50104 "NB TT Committer"
{
    trigger OnRun()
    begin
        Commit();
    end;

    procedure CommitNow()
    begin
        Commit();
    end;

    [TryFunction]
    procedure TryCommit()
    begin
        Commit();
    end;
}

query 50106 "NB TT Rows"
{
    elements
    {
        dataitem(Row; "NB TT Row")
        {
            column(EntryNo; "Entry No.") { }
        }
    }
}

table 50110 "NB TT Content"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Content; Blob) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

page 50108 "NB TT Row List"
{
    PageType = List;
    SourceTable = "NB TT Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

xmlport 50109 "NB TT Row Export"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB TT Row")
            {
                MinOccurs = Zero;
                fieldelement(EntryNo; Row."Entry No.") { }
            }
        }
    }
}

codeunit 50107 "NB TT Setter"
{
    trigger OnRun()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [TryFunction]
    procedure TrySet()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;
}

codeunit 50108 "NB TT Empty"
{
}

codeunit 50105 "NB TT Check"
{
    procedure TypeIs(Expected: Text)
    begin
        if Format(CurrentTransactionType()) <> Expected then
            Error('type %1, expected %2', CurrentTransactionType(), Expected);
    end;

    procedure CodeIs(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('code %1, expected %2', GetLastErrorCode(), Expected);
    end;

    procedure SetBack()
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
}

report 50110 "NB TT Start Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

report 50111 "NB TT After Read Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

report 50112 "NB TT Reading Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset { dataitem(Row; "NB TT Row") { } }
}

report 50113 "NB TT Storage Write Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        IsolatedStorage.Set('NBTT', '1');
    end;
}

report 50114 "NB TT Storage Read Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        if IsolatedStorage.Contains('NBTT') then;
    end;
}

report 50115 "NB TT Sequence Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        if NumberSequence.Exists('NBTT') then;
    end;
}

codeunit 50109 "NB TT Runs Report"
{
    trigger OnRun()
    var
        PlainReport: Report "NB TT Plain Report";
    begin
        PlainReport.Run();
    end;
}

codeunit 50129 "NB TT Isolated"
{
    [IntegrationEvent(false, false, true)]
    procedure OnRunReport()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnNothing()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB TT Isolated", 'OnRunReport', '', false, false)]
    local procedure RunReport()
    var
        PlainReport: Report "NB TT Plain Report";
    begin
        PlainReport.Run();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB TT Isolated", 'OnNothing', '', false, false)]
    local procedure DoNothing()
    begin
    end;
}
