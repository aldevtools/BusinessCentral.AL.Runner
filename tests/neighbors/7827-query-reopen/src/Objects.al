table 50100 "NRO Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Code[10]) { }
        field(3; Txt; Text[30]) { }
        field(4; Amt; Decimal) { }
        field(5; Flag; Boolean) { }
        field(6; Day; Date) { }
        field(7; Num; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "NRO Other"
{
    fields { field(1; Id; Integer) { } field(2; RowId; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    procedure OpenIt(var P: Query "NRO Rows")
    begin
        P.Open();
    end;
}

table 50103 "NRO Blob"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50102 "NRO Extended"
{
    fields { field(1; Id; Integer) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50102 "NRO Extended Ext" extends "NRO Extended"
{
    fields { field(50102; More; Integer) { } }
}

query 50100 "NRO Rows" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 50101 "NRO Sum" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { filter(IdFilter; Id) { } column(Id; Id) { } column(Total; Num) { Method = Sum; } } } }
query 50102 "NRO Types" { elements { dataitem(Row; "NRO Row") { column(Id; Id) { } column(Txt; Txt) { } column(Amt; Amt) { } column(Flag; Flag) { } filter(NumF; Num) { } } } }
query 50103 "NRO Trigger"
{
    QueryType = Normal;
    elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } }

    trigger OnBeforeOpen()
    var
        R: Record "NRO Row";
    begin
        Opens += 1;
        if Opens = 1 then
            exit;
        if Mode = 1 then
            CurrQuery.SetRange(Id, 2);
        if Mode = 2 then
            Error('stop');
        if Mode = 3 then
            R.Insert();
        if Mode = 4 then
            CurrQuery.SetFilter(Id, '2..');
        if Mode = 5 then
            CurrQuery.TopNumberOfRows(1);
        if Mode = 6 then
            Limit := CurrQuery.TopNumberOfRows();
        if Mode = 7 then
            if TryFail() then;
        if Mode = 8 then
            if TryNegativeLimit() then;
    end;

    var
        Limit: Integer;
        Mode: Integer;
        Opens: Integer;

    [TryFunction]
    local procedure TryFail()
    begin
        Error('stop');
    end;

    [TryFunction]
    local procedure TryNegativeLimit()
    begin
        CurrQuery.TopNumberOfRows(-1);
    end;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure Count(): Integer
    begin
        exit(Opens);
    end;
}
query 50104 "NRO Join" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } dataitem(Child; "NRO Other") { DataItemLink = RowId = Row.Id; column(ChildId; Id) { } } } } }
query 50105 "NRO Top" { QueryType = Normal; TopNumberOfRows = 3; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50106 "NRO Order" { QueryType = Normal; OrderBy = descending(Id); elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50107 "NRO Table Filter" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { DataItemTableFilter = Id = filter(> 0); column(Id; Id) { } } } }
query 50108 "NRO Caption" { QueryType = Normal; Caption = 'Rows'; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50109 "NRO Date" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } column(Day; Day) { } } } }
query 50110 "NRO Count" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } column(Cnt) { Method = Count; } } } }
query 50111 "NRO Column Filter" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { ColumnFilter = Id = filter(> 0); } } } }
query 50113 "NRO Extended Pair" { QueryType = Normal; elements { dataitem(Row; "NRO Extended") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 50114 "NRO Read State" { QueryType = Normal; ReadState = ReadUncommitted; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50115 "NRO Reverse" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { column(Id; Id) { ReverseSign = true; } } } }
query 50117 "NRO Root Join" { QueryType = Normal; elements { dataitem(Row; "NRO Row") { SqlJoinType = InnerJoin; column(Id; Id) { } } } }
query 50116 "NRO Platform" { QueryType = Normal; elements { dataitem(Row; AllObj) { column(Id; "Object ID") { } } } }
query 50112 "NRO Extended Rows" { QueryType = Normal; elements { dataitem(Row; "NRO Extended") { column(Id; Id) { } } } }

codeunit 50101 "NRO Holder"
{
    SingleInstance = true;

    var
        Q: Query "NRO Rows";

    procedure Reset()
    begin
        Clear(Q);
    end;

    procedure OpenAndReadOne(): Integer
    begin
        Q.Open();
        Q.Read();
        exit(Q.Id);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NRO Publisher", OnOpenAgain, '', false, false)]
    local procedure HandleOpenAgain()
    begin
        Q.Open();
    end;
}

codeunit 50102 "NRO Publisher"
{
    procedure Raise()
    begin
        OnOpenAgain();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOpenAgain()
    begin
    end;
}
query 50118 "NRO Read Shared" { QueryType = Normal; ReadState = ReadShared; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50119 "NRO Properties" { QueryType = Normal; Access = Internal; DataAccessIntent = ReadWrite; Permissions = tabledata "NRO Row" = r; UsageCategory = Lists; AboutText = 'text'; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }
query 50120 "NRO Obsolete" { QueryType = Normal; ObsoleteState = Pending; ObsoleteReason = 'x'; elements { dataitem(Row; "NRO Row") { column(Id; Id) { } } } }

table 50104 "NRO Trigger Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    var
        Q: Query "NRO Rows";
    begin
        Rows := '';
        Q.Open();
        Q.Read();
        Q.Open();
        while Q.Read() do
            Rows += Format(Q.Id) + ',';
    end;

    procedure GetRows(): Text
    begin
        exit(Rows);
    end;

    var
        Rows: Text;
}

page 50100 "NRO Card"
{
    PageType = Card;
    SourceTable = "NRO Row";
    layout { area(Content) { field(Rows; Rows) { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    var
        Q: Query "NRO Rows";
    begin
        Rows := '';
        Q.Open();
        Q.Read();
        Q.Open();
        while Q.Read() do
            Rows += Format(Q.Id) + ',';
    end;

    var
        Rows: Text;
}

report 50100 "NRO Report"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NRO Row")
        {
            trigger OnAfterGetRecord()
            var
                Q: Query "NRO Rows";
            begin
                Rows := '';
                Q.Open();
                Q.Read();
                Q.Open();
                while Q.Read() do
                    Rows += Format(Q.Id) + ',';
            end;
        }
    }

    procedure GetRows(): Text
    begin
        exit(Rows);
    end;

    var
        Rows: Text;
}

xmlport 50100 "NRO Xmlport"
{
    Direction = Export;
    schema { textelement(Root) { textelement(Line) { } } }

    trigger OnPreXmlPort()
    var
        Q: Query "NRO Rows";
    begin
        Rows := '';
        Q.Open();
        Q.Read();
        Q.Open();
        while Q.Read() do
            Rows += Format(Q.Id) + ',';
    end;

    procedure GetRows(): Text
    begin
        exit(Rows);
    end;

    var
        Rows: Text;
}
