// A record handed on by value after SetLoadFields and a completed loop, and with a ReadIsolation level on it.
// Fact axes: the kind of object that hands the record on, the first use of the copy, the level and how it was set.

table 50100 "BVP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Amount; Decimal) { }
        field(5; Doc; Code[10]) { }
        field(6; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BVP Line".Amount where("Row Id" = field(Id)));
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByStatusName; Status, Name) { }
    }

    procedure HandRec(Use: Text; var Reading: Text)
    var
        Callee: Codeunit "BVP Callee";
    begin
        Callee.Take(Rec, Use, Reading);
    end;

    procedure HandLocal(Use: Text; Level: Text; var Reading: Text)
    var
        Row: Record "BVP Row";
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Use, Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure SetLevel(Level: Text)
    var
        Tools: Codeunit "BVP Tools";
    begin
        case Level of
            'ReadCommitted':
                Rec.ReadIsolation(IsolationLevel::ReadCommitted);
            'UpdLock':
                Rec.ReadIsolation(IsolationLevel::UpdLock);
            'RepeatableRead':
                Rec.ReadIsolation(IsolationLevel::RepeatableRead);
            'ReadUncommitted':
                Rec.ReadIsolation(IsolationLevel::ReadUncommitted);
            else
                Rec.ReadIsolation(IsolationLevel::Default);
        end;
    end;

    // A table procedure as the callee.
    procedure TakeInTable(Row: Record "BVP Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVP Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

table 50101 "BVP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Row Id"; Integer) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "Row Id", "Line No.") { Clustered = true; }
    }
}

table 50102 "BVP Other"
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

    procedure HandLocal(Use: Text; Level: Text; var Reading: Text)
    var
        Row: Record "BVP Row";
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Use, Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;
}

tableextension 50103 "BVP Row Ext" extends "BVP Row"
{
    procedure HandRecExt(Use: Text; var Reading: Text)
    var
        Callee: Codeunit "BVP Callee";
    begin
        Callee.Take(Rec, Use, Reading);
    end;
}

page 50104 "BVP Page"
{
    PageType = List;
    SourceTable = "BVP Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    procedure HandLocal(Use: Text; Level: Text; var Reading: Text)
    var
        Row: Record "BVP Row";
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Use, Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure HandRec(Use: Text; Level: Text; var Reading: Text)
    var
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Rec, Level);
        Reading := 'before ' + Tools.State(Rec) + ' | ';
        Callee.Take(Rec, Use, Reading);
        Reading += ' | after ' + Tools.State(Rec);
    end;
}

report 50105 "BVP Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "BVP Row")
        {
            DataItemTableView = sorting(Status, Name) where(Status = const(Posted));

            trigger OnPreDataItem()
            begin
                Item.SetLoadFields(Doc);
            end;

            trigger OnAfterGetRecord()
            var
                Callee: Codeunit "BVP Callee";
                Tools: Codeunit "BVP Tools";
            begin
                Result += 'before ' + Tools.State(Item) + ' | ';
                Callee.Take(Item, ItemUse, Result);
                Result += ' | after ' + Tools.State(Item) + ' ## ';
            end;
        }
    }

    var
        ItemUse: Text;
        Result: Text;

    procedure SetUse(NewUse: Text)
    begin
        ItemUse := NewUse;
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    procedure HandLocal(Use: Text; Level: Text; var Reading: Text)
    var
        Row: Record "BVP Row";
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Use, Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;
}

codeunit 50106 "BVP Caller"
{
    var
        GlobalRow: Record "BVP Row";

    procedure HandLocal(Use: Text; Level: Text; var Reading: Text)
    var
        Row: Record "BVP Row";
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Use, Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure HandGlobal(Use: Text; Level: Text; var Reading: Text)
    var
        Callee: Codeunit "BVP Callee";
        Tools: Codeunit "BVP Tools";
    begin
        Tools.LoadedLoop(GlobalRow, Level);
        Reading := 'before ' + Tools.State(GlobalRow) + ' | ';
        Callee.Take(GlobalRow, Use, Reading);
        Reading += ' | after ' + Tools.State(GlobalRow);
    end;
}

codeunit 50107 "BVP Callee"
{
    procedure Take(Row: Record "BVP Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVP Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;

    procedure TakeAndPassOn(Row: Record "BVP Row"; Use: Text; var Reading: Text)
    begin
        Take(Row, Use, Reading);
    end;
}

codeunit 50108 "BVP Tools"
{
    // The view, the load fields and the loop that runs to its end; the record keeps the last row.
    procedure LoadedLoop(var Row: Record "BVP Row"; Level: Text)
    begin
        Row.SetCurrentKey(Status, Name);
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.SetLoadFields(Doc);
        if Level <> '' then
            Row.SetLevel(Level);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
    end;

    // The first statement on the copy is Use; the state is read after it.
    procedure UseCopy(var Row: Record "BVP Row"; Use: Text; var Reading: Text)
    begin
        case Use of
            'Key':
                Row.SetCurrentKey(Status, Name);
            'Range':
                Row.SetRange(Status, Row.Status::Open);
            'CalcFields':
                Row.CalcFields(Total);
            'Count':
                Reading += 'count=' + Format(Row.Count()) + ' ';
            'Filters':
                Reading += 'filters={' + Row.GetFilters() + '} ';
            'Event':
                begin
                    OnBeforeUse(Row, Reading);
                    Row.SetCurrentKey(Status, Name);
                end;
        end;
        // The loaded state is read before the first field read of the copy (runner issue 11265).
        Reading += 'copy ' + State(Row);
        Reading += ' id=' + Format(Row.Id) + ' n=' + Format(Row.Count());
        if Use = 'CalcFields' then
            Reading += ' total=' + Format(Row.Total);
        if Row.FindFirst() then
            Reading += ' first=' + Format(Row.Id) + ' amount=' + Format(Row.Amount);
    end;

    procedure State(var Row: Record "BVP Row"): Text
    begin
        exit('iso=' + Format(Row.ReadIsolation()) + ' f={' + Row.GetFilters() + '} grp=' + Format(Row.FilterGroup())
            + ' key=' + Row.CurrentKey() + ' asc=' + Format(Row.Ascending()) + ' doc loaded=' + Format(Row.AreFieldsLoaded(Row.Doc))
            + ' amount loaded=' + Format(Row.AreFieldsLoaded(Row.Amount)));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeUse(var Row: Record "BVP Row"; var Reading: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnHandByValue(Row: Record "BVP Row"; Use: Text; var Reading: Text)
    begin
    end;
}

codeunit 50109 "BVP Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVP Tools", 'OnBeforeUse', '', false, false)]
    local procedure BeforeUse(var Row: Record "BVP Row"; var Reading: Text)
    begin
        // No field of Row is read here: the copy's state is read after the event.
        Reading += 'event ';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVP Tools", 'OnHandByValue', '', false, false)]
    local procedure HandByValue(Row: Record "BVP Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVP Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}
