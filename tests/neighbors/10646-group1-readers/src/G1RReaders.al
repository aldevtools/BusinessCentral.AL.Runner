// A report, an XmlPort and a page are handed a variable that never had a filter, while another variable set, took back or
// changed a filter in filter group 1. Data items, table elements (nested ones too) and the page ask for the set at each read;
// a report extension's data item keeps what main does.
codeunit 97969 "G1R Reader Log"
{
    SingleInstance = true;

    var
        Ids: Text;

    procedure Start()
    begin
        Ids := '';
    end;

    procedure Add(Id: Integer)
    begin
        Ids += Format(Id) + ' ';
    end;

    procedure Seen(): Text
    begin
        exit(Ids);
    end;
}

report 97960 "G1R Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Rows; "G1R Row")
        {
            trigger OnAfterGetRecord()
            var
                Log: Codeunit "G1R Reader Log";
            begin
                Log.Add(Rows.Id);
            end;
        }
    }
}

report 97961 "G1R Nested Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(One; Integer)
        {
            DataItemTableView = where(Number = const(1));
            dataitem(Rows; "G1R Row")
            {
                trigger OnAfterGetRecord()
                var
                    Log: Codeunit "G1R Reader Log";
                begin
                    Log.Add(Rows.Id);
                end;
            }
        }
    }
}

xmlport 97960 "G1R Port"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1R Row")
            {
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var
                    Log: Codeunit "G1R Reader Log";
                begin
                    Log.Add(Rows.Id);
                end;
            }
        }
    }
}

xmlport 97961 "G1R Nested Port"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(One; Integer)
            {
                SourceTableView = where(Number = const(1));
                tableelement(Rows; "G1R Row")
                {
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var
                        Log: Codeunit "G1R Reader Log";
                    begin
                        Log.Add(Rows.Id);
                    end;
                }
            }
        }
    }
}

page 97960 "G1R Page"
{
    PageType = List;
    SourceTable = "G1R Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

table 97968 "G1R Blob"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 97965 "G1R Reader Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // How: 'Live' the filter stays; 'Back' taken back after SetTableView; 'Other' replaced there; 'New' first set there.
    local procedure Before(How: Text)
    var
        Row: Record "G1R Row";
        Log: Codeunit "G1R Reader Log";
        I: Integer;
    begin
        NoFilter();
        Row.DeleteAll();
        for I := 1 to 5 do begin
            Row.Init();
            Row.Id := I;
            Row.Tag := 6 - I;
            Row.Flag := I mod 2 = 0;
            Row.Name := 'N' + Format(I);
            Row.Insert();
        end;
        Log.Start();
        if How <> 'New' then
            FlagFilter();
        Commit();
    end;

    local procedure After(How: Text)
    var
        Row: Record "G1R Row";
    begin
        case How of
            'Back':
                NoFilter();
            'Other':
                begin
                    Row.FilterGroup(1);
                    Row.SetRange(Flag);
                    Row.SetRange(Tag, 1, 3);
                    Row.FilterGroup(0);
                end;
            'New':
                FlagFilter();
        end;
    end;

    local procedure FlagFilter()
    var
        Row: Record "G1R Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
    end;

    local procedure NoFilter()
    var
        Row: Record "G1R Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange(Flag);
        Row.SetRange(Tag);
        Row.FilterGroup(0);
    end;

    local procedure Check(Want: Text)
    var
        Log: Codeunit "G1R Reader Log";
    begin
        NoFilter();
        if Log.Seen() <> Want then
            Error('got %1, want %2', Log.Seen(), Want);
    end;

    local procedure RunReport(How: Text; Want: Text)
    var
        Row: Record "G1R Row";
        Rep: Report "G1R Rep";
    begin
        Before(How);
        Rep.SetTableView(Row);
        After(How);
        Rep.Run();
        Check(Want);
    end;

    local procedure RunPort(How: Text; Want: Text)
    var
        Row: Record "G1R Row";
        Blob: Record "G1R Blob" temporary;
        Port: XmlPort "G1R Port";
        Os: OutStream;
    begin
        Before(How);
        Blob.Data.CreateOutStream(Os);
        Port.SetTableView(Row);
        After(How);
        Port.SetDestination(Os);
        Port.Export();
        Check(Want);
    end;

    local procedure RunNestedRep(How: Text; Want: Text)
    var
        Rep: Report "G1R Nested Rep";
    begin
        Before(How);
        After(How);
        Rep.Run();
        Check(Want);
    end;

    local procedure RunNestedPort(How: Text; Want: Text)
    var
        Blob: Record "G1R Blob" temporary;
        Port: XmlPort "G1R Nested Port";
        Os: OutStream;
    begin
        Before(How);
        Blob.Data.CreateOutStream(Os);
        After(How);
        Port.SetDestination(Os);
        Port.Export();
        Check(Want);
    end;

    local procedure RunPage(How: Text; Want: Text)
    var
        Row: Record "G1R Row";
        Pg: Page "G1R Page";
    begin
        Before(How);
        Pg.SetTableView(Row);
        After(How);
        Pg.RunModal();
        Check(Want);
    end;

    [Test]
    procedure GetViewBoolean_Record()
    var
        Row: Record "G1R Ref Row";
    begin
        Row.SetRange(Flag, true);
        if not Row.GetView(false).EndsWith('=1(1))') then
            Error('got %1', Row.GetView(false));
    end;

    [Test]
    procedure GetViewBoolean_Named()
    var
        Row: Record "G1R Ref Row";
    begin
        Row.SetRange(Flag, true);
        if not Row.GetView(true).EndsWith('WHERE(Flag=FILTER(true))') then
            Error('got %1', Row.GetView(true));
    end;

    [Test]
    procedure Report_Live()
    begin
        RunReport('Live', '2 4 ');
    end;

    [Test]
    procedure Report_Back()
    begin
        RunReport('Back', '1 2 3 4 5 ');
    end;

    [Test]
    procedure Report_Other()
    begin
        RunReport('Other', '3 4 5 ');
    end;

    [Test]
    procedure Report_New()
    begin
        RunReport('New', '2 4 ');
    end;

    [Test]
    procedure XmlPort_Live()
    begin
        RunPort('Live', '2 4 ');
    end;

    [Test]
    procedure XmlPort_Back()
    begin
        RunPort('Back', '1 2 3 4 5 ');
    end;

    [Test]
    procedure XmlPort_Other()
    begin
        RunPort('Other', '3 4 5 ');
    end;

    [Test]
    procedure XmlPort_New()
    begin
        RunPort('New', '2 4 ');
    end;

    [Test]
    [HandlerFunctions('ReadRows')]
    procedure Page_Live()
    begin
        RunPage('Live', '2 4 0 ');
    end;

    [Test]
    [HandlerFunctions('ReadRows')]
    procedure Page_Back()
    begin
        RunPage('Back', '1 2 3 4 5 0 ');
    end;

    [Test]
    [HandlerFunctions('ReadRows')]
    procedure Page_Other()
    begin
        RunPage('Other', '3 4 5 0 ');
    end;

    [Test]
    [HandlerFunctions('ReadRows')]
    procedure Page_New()
    begin
        RunPage('New', '2 4 0 ');
    end;

    [Test]
    procedure NestedDataItem_Live()
    begin
        RunNestedRep('Live', '2 4 ');
    end;

    [Test]
    procedure NestedDataItem_Back()
    begin
        RunNestedRep('Back', '1 2 3 4 5 ');
    end;

    [Test]
    procedure NestedDataItem_New()
    begin
        RunNestedRep('New', '2 4 ');
    end;

    [Test]
    procedure NestedTableElement_Live()
    begin
        RunNestedPort('Live', '2 4 ');
    end;

    [Test]
    procedure NestedTableElement_Back()
    begin
        RunNestedPort('Back', '1 2 3 4 5 ');
    end;

    [Test]
    procedure NestedTableElement_New()
    begin
        RunNestedPort('New', '2 4 ');
    end;

    [ModalPageHandler]
    procedure ReadRows(var P: TestPage "G1R Page")
    var
        Log: Codeunit "G1R Reader Log";
    begin
        if P.First() then
            repeat
                Log.Add(P.Id.AsInteger());
            until not P.Next();
    end;
}
