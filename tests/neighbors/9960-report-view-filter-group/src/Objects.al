table 70960 "NFG Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; Status; Option) { OptionMembers = Open,Released; }
        field(4; Amt; Integer) { }
        field(5; "Line Filter"; Integer) { FieldClass = FlowFilter; }
        field(6; Lines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NFG Line" where("Row Id" = field(Id), Id = field("Line Filter")));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByKind; Kind, Id) { }
    }

    trigger OnModify()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('modify rec ' + Log.Groups(Rec) + ' xrec amt=' + Format(xRec.Amt));
    end;
}

table 70961 "NFG Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Row Id"; Integer) { }
        field(2; Id; Integer) { }
        field(3; Amt; Integer) { }
    }
    keys
    {
        key(PK; "Row Id", Id) { Clustered = true; }
    }
}

codeunit 70962 "NFG Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(T: Text)
    begin
        Entries += T + '; ';
    end;

    procedure Take() T: Text
    begin
        T := Entries;
        Entries := '';
    end;

    procedure Groups(var R: Record "NFG Row") T: Text
    var
        Old: Integer;
        G: Integer;
    begin
        Old := R.FilterGroup();
        for G := 0 to 6 do
            if G <> 1 then begin
                R.FilterGroup(G);
                if R.GetFilters() <> '' then
                    T += Format(G) + '={' + R.GetFilters() + '} ';
            end;
        R.FilterGroup(Old);
        T += 'n=' + Format(R.Count()) + ' key=' + R.CurrentKey();
    end;

    procedure LineGroups(var R: Record "NFG Line") T: Text
    var
        G: Integer;
    begin
        for G := 0 to 6 do
            if G <> 1 then begin
                R.FilterGroup(G);
                if R.GetFilters() <> '' then
                    T += Format(G) + '={' + R.GetFilters() + '} ';
            end;
        R.FilterGroup(0);
        T += 'n=' + Format(R.Count());
    end;

    procedure RefGroups(var R: RecordRef) T: Text
    begin
        R.FilterGroup(2);
        T := '2={' + R.GetFilters() + '} n=' + Format(R.Count());
        R.FilterGroup(0);
    end;

    procedure ByValue(R: Record "NFG Row"): Text
    begin
        exit(Groups(R));
    end;
}

codeunit 70963 "NFG Row Runner"
{
    TableNo = "NFG Row";

    trigger OnRun()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('codeunit ' + Log.Groups(Rec));
    end;
}

codeunit 70979 "NFG Subscriber"
{
    [EventSubscriber(ObjectType::Report, Report::"NFG Report", 'OnItemRow', '', false, false)]
    local procedure OnItemRow(R: Record "NFG Row")
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('subscriber ' + Log.Groups(R));
    end;
}

report 70964 "NFG Report"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Kind, Id) where(Status = const(Released));

            trigger OnPreDataItem()
            begin
                AtPre(Row);
                if Mode = 'value-pre' then
                    Log.Add('callee ' + Log.ByValue(Row));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Id));
                if Done then
                    exit;
                Done := true;
                if Mode in ['value', 'narrow-value', 'other-value', 'clear-value'] then
                    Log.Add('callee ' + Log.ByValue(Row));
                AtRow(Row);
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('post ' + Log.Groups(Row));
            end;
        }
    }

    trigger OnPreReport()
    begin
        Done := false;
        Log.Add('prereport ' + Log.Groups(Row));
    end;

    var
        Log: Codeunit "NFG Log";
        Mode: Text;
        Done: Boolean;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnItemRow(R: Record "NFG Row")
    begin
    end;

    procedure FilterItem(FieldNo: Integer; Value: Text)
    begin
        Row.FilterGroup(2);
        if FieldNo = 3 then
            Row.SetFilter(Status, Value)
        else
            Row.SetFilter(Amt, Value);
        Row.FilterGroup(0);
    end;

    local procedure AtPre(var R: Record "NFG Row")
    begin
        case Mode of
            'narrow', 'narrow-value':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Status, R.Status::Open);
                    R.FilterGroup(0);
                end;
            'clear', 'clear-value':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Status);
                    R.FilterGroup(0);
                end;
            'other', 'other-value':
                begin
                    R.FilterGroup(2);
                    R.SetFilter(Amt, '>20');
                    R.FilterGroup(0);
                end;
            'reset':
                R.Reset();
            'setview':
                R.SetView('sorting(Id) where(Amt=filter(>20))');
        end;
    end;

    local procedure AtRow(var R: Record "NFG Row")
    var
        Other: Record "NFG Row";
        Ref: RecordRef;
        ListPage: Page "NFG List";
        Second: Report "NFG Second";
        Export: XmlPort "NFG Export";
        Nested: XmlPort "NFG Nested Export";
        Blob: Codeunit "NFG Blob";
    begin
        case Mode of
            'var':
                Log.Add('var ' + Log.Groups(R));
            'value-proc':
                Log.Add('callee ' + Log.ByValue(R));
            'copy':
                begin
                    Other.Copy(R);
                    Log.Add('copy ' + Log.Groups(Other));
                end;
            'copy-value':
                begin
                    Other.Copy(R);
                    Log.Add('callee ' + Log.ByValue(Other));
                end;
            'copyfilters':
                begin
                    Other.CopyFilters(R);
                    Log.Add('copyfilters ' + Log.Groups(Other));
                end;
            'assign':
                begin
                    Other := R;
                    Log.Add('assign ' + Log.Groups(Other));
                end;
            'ref':
                begin
                    Ref.GetTable(R);
                    Log.Add('ref ' + Log.RefGroups(Ref));
                end;
            'codeunit':
                Codeunit.Run(Codeunit::"NFG Row Runner", R);
            'page':
                Page.Run(Page::"NFG List", R);
            'viewpage':
                Page.Run(Page::"NFG View List", R);
            'pagevar':
                begin
                    ListPage.SetTableView(R);
                    ListPage.Run();
                end;
            'second':
                begin
                    Second.SetTableView(R);
                    Second.Run();
                end;
            'xmlport':
                begin
                    Export.SetTableView(R);
                    Log.Add('xml ' + Blob.Export(Export));
                end;
            'xmlport-copy':
                begin
                    Other.Copy(R);
                    Export.SetTableView(Other);
                    Log.Add('xml ' + Blob.Export(Export));
                end;
            'nested-copy':
                begin
                    Other.Copy(R);
                    Nested.SetTableView(Other);
                    Log.Add('xml ' + Blob.ExportNested(Nested));
                end;
            'event':
                OnItemRow(R);
            'nested':
                begin
                    Nested.SetTableView(R);
                    Log.Add('xml ' + Blob.ExportNested(Nested));
                end;
            'modify':
                begin
                    R.Amt += 1;
                    R.Modify(true);
                end;
            'setrecfilter':
                begin
                    Other.Copy(R);
                    Other.SetRecFilter();
                    Log.Add('setrecfilter ' + Log.Groups(Other));
                end;
            'modifyall':
                begin
                    Other.Copy(R);
                    Other.ModifyAll(Amt, 99);
                    Other.Reset();
                    Other.SetRange(Amt, 99);
                    Log.Add('modified ' + Format(Other.Count()));
                end;
            'getview':
                Log.Add('view ' + R.GetView(false) + ' has=' + Format(R.HasFilter()));
            'refind':
                begin
                    Other.Copy(R);
                    Log.Add('last ' + Format(Other.FindLast()) + Format(Other.Id));
                end;
        end;
    end;
}

report 70977 "NFG Extended"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Line; "NFG Line")
        {
            DataItemTableView = where("Row Id" = const(1), Id = const(1));
        }
    }
}

reportextension 70978 "NFG Extended Ext" extends "NFG Extended"
{
    dataset
    {
        addlast(Line)
        {
            dataitem(Row; "NFG Row")
            {
                DataItemTableView = sorting(Kind, Id) where(Status = const(Released));

                trigger OnAfterGetRecord()
                begin
                    ExtLog.Add('added row ' + Format(Id) + ' ' + ExtLog.Groups(Row));
                end;
            }
        }
    }

    var
        ExtLog: Codeunit "NFG Log";
}

report 70965 "NFG Second"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = filter(Open | Released), Amt = filter(< 40));

            trigger OnPreDataItem()
            begin
                Log.Add('second ' + Log.Groups(Row));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('second row ' + Format(Id));
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
}

report 70966 "NFG Linked"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where("Line Filter" = filter(1 .. 2));

            dataitem(Line; "NFG Line")
            {
                DataItemLink = "Row Id" = field(Id);
                DataItemTableView = where("Row Id" = filter(1 | 3), Id = filter(2 ..));

                trigger OnPreDataItem()
                begin
                    Log.Add('line ' + Log.LineGroups(Line));
                end;
            }

            trigger OnAfterGetRecord()
            begin
                CalcFields(Lines);
                Log.Add('row ' + Format(Id) + ' lines=' + Format(Lines));
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
}

report 70967 "NFG Temporary"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            UseTemporary = true;
            DataItemTableView = sorting(Id) where(Status = const(Released));

            trigger OnAfterGetRecord()
            begin
                Log.Add('temp row ' + Format(Id) + ' ' + Log.Groups(Row));
            end;
        }
    }

    trigger OnPreReport()
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Insert();
        end;
    end;

    var
        Log: Codeunit "NFG Log";
}

report 70968 "NFG Request"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = const(Released));
            RequestFilterFields = Amt, Status;

            trigger OnPreDataItem()
            begin
                Log.Add('pre ' + Log.Groups(Row));
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
}

report 70969 "NFG Sort Only"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Kind, Id);

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Id) + ' ' + Log.Groups(Row) + ' callee ' + Log.ByValue(Row));
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
}

page 70970 "NFG List"
{
    PageType = List;
    SourceTable = "NFG Row";
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('page ' + Log.Groups(Rec));
    end;
}

page 70971 "NFG View List"
{
    PageType = List;
    SourceTable = "NFG Row";
    SourceTableView = sorting(Id) where(Status = filter(Open | Released), Amt = filter(< 40));
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('page ' + Log.Groups(Rec));
    end;
}

xmlport 70972 "NFG Export"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NFG Row")
            {
                fieldelement(Id; Row.Id) { }
            }
        }
    }
}

xmlport 70973 "NFG Nested Export"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Line; "NFG Line")
            {
                fieldelement(LineId; Line.Id) { }
                tableelement(Row; "NFG Row")
                {
                    SourceTableView = sorting(Id) where(Amt = filter(< 40));
                    fieldelement(Id; Row.Id) { }
                }
            }
        }
    }
}

table 70974 "NFG Blob"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

codeunit 70975 "NFG Blob"
{
    procedure Export(var Port: XmlPort "NFG Export"): Text
    var
        B: Record "NFG Blob" temporary;
        O: OutStream;
    begin
        B.Data.CreateOutStream(O, TextEncoding::UTF8);
        Port.SetDestination(O);
        Port.Export();
        exit(Ids(B));
    end;

    procedure ExportNested(var Port: XmlPort "NFG Nested Export"): Text
    var
        B: Record "NFG Blob" temporary;
        O: OutStream;
    begin
        B.Data.CreateOutStream(O, TextEncoding::UTF8);
        Port.SetDestination(O);
        Port.Export();
        exit(Ids(B));
    end;

    local procedure Ids(var B: Record "NFG Blob" temporary) T: Text
    var
        I: InStream;
        L: Text;
    begin
        B.Data.CreateInStream(I, TextEncoding::UTF16);
        while not I.EOS() do begin
            I.ReadText(L);
            if L.Contains('Id>') then
                T += DelChr(L, '=', ' ');
        end;
    end;
}
