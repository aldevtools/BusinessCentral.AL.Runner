table 50100 "BVC Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Amount; Integer) { }
        field(5; Doc; Code[10]) { }
        field(6; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BVC Line".Amount where("Row Id" = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(SK; Status, Name) { }
    }
}

table 50101 "BVC Line"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; "Row Id"; Integer) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; "Row Id", "Line No.") { Clustered = true; } }
}

table 50102 "BVC Shared"
{
    DataClassification = CustomerContent;
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50103 "BVC Out"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50100 "BVC Log"
{
    SingleInstance = true;
    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ' ';
    end;

    procedure Take(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50101 "BVC Tools"
{
    procedure Co(Name: Text): Text
    begin
        if Name = CompanyName() then
            exit('S');
        if Name = 'BVC OTHER' then
            exit('O');
        exit('?' + Name);
    end;

    procedure Light(var Row: Record "BVC Row"): Text
    begin
        exit('co=' + Co(Row.CurrentCompany()) + ' iso=' + Format(Row.ReadIsolation()) + ' f={' + Row.GetFilters() + '} grp=' + Format(Row.FilterGroup())
            + ' key=' + Row.CurrentKey() + ' asc=' + Format(Row.Ascending()) + ' doc loaded=' + Format(Row.AreFieldsLoaded(Row.Doc))
            + ' amount loaded=' + Format(Row.AreFieldsLoaded(Row.Amount)));
    end;

    procedure State(var Row: Record "BVC Row"): Text
    var
        Text: Text;
    begin
        Text := Light(Row);
        Text += ' id=' + Format(Row.Id);
        Row.CalcFields(Total);
        exit(Text + ' total now=' + Format(Row.Total) + ' n=' + Format(Row.Count()));
    end;

    procedure Groups(var Row: Record "BVC Row"): Text
    var
        Was: Integer;
        Text: Text;
    begin
        Was := Row.FilterGroup();
        Row.FilterGroup(0);
        Text := ' g0={' + Row.GetFilters() + '}';
        Row.FilterGroup(1);
        Text += ' g1={' + Row.GetFilters() + '}';
        Row.FilterGroup(2);
        Text += ' g2={' + Row.GetFilters() + '}';
        Row.FilterGroup(10);
        Text += ' g10={' + Row.GetFilters() + '}';
        Row.FilterGroup(Was);
        exit(Text);
    end;

    procedure SharedState(var Row: Record "BVC Shared"): Text
    var
        Text: Text;
    begin
        Text := 'co=' + Co(Row.CurrentCompany()) + ' iso=' + Format(Row.ReadIsolation()) + ' f={' + Row.GetFilters() + '} asc=' + Format(Row.Ascending())
            + ' markedOnly=' + Format(Row.MarkedOnly()) + ' amount loaded=' + Format(Row.AreFieldsLoaded(Row.Amount)) + ' id=' + Format(Row.Id);
        Text += ' n=' + Format(Row.Count()) + ' rows=';
        if Row.FindSet() then
            repeat
                Text += Row.Name + ';';
            until Row.Next() = 0;
        exit(Text);
    end;

    procedure Param(Url: Text): Text
    var
        Parts: List of [Text];
        Part: Text;
        Result: Text;
        Value: Text;
    begin
        if StrPos(Url, '?') = 0 then
            exit('no query');
        Parts := CopyStr(Url, StrPos(Url, '?') + 1).Split('&');
        foreach Part in Parts do
            case true of
                Part.StartsWith('company='):
                    begin
                        Value := CopyStr(Part, 9).Replace('%20', ' ').Replace('+', ' ');
                        Result += 'company=' + Co(Value) + ' ';
                    end;
                Part.StartsWith('filter='), Part.StartsWith('page='):
                    Result += Part + ' ';
                else
                    Result += CopyStr(Part, 1, StrPos(Part, '=')) + '.. ';
            end;
        exit(Result);
    end;
}

codeunit 50102 "BVC Callee"
{
    var
        Tools: Codeunit "BVC Tools";

    procedure Read(Row: Record "BVC Row"): Text
    begin
        exit(Tools.State(Row));
    end;

    procedure ReadGroups(Row: Record "BVC Row"): Text
    begin
        exit(Tools.State(Row) + Tools.Groups(Row));
    end;

    procedure ReadAuto(Row: Record "BVC Row"): Text
    var
        Text: Text;
    begin
        Text := Tools.Light(Row);
        if Row.Find('-') then
            Text += ' found=' + Row.Name + ' auto=' + Format(Row.Total);
        Row.CalcFields(Total);
        exit(Text + ' total now=' + Format(Row.Total) + ' n=' + Format(Row.Count()));
    end;

    procedure ReadThenGet(Row: Record "BVC Row"): Text
    var
        Text: Text;
    begin
        Text := Tools.Light(Row);
        Row.Get(2);
        Text += ' got ' + Tools.Light(Row);
        exit(Text + ' name=' + Row.Name + ' amount=' + Format(Row.Amount) + ' doc=' + Row.Doc);
    end;

    procedure Chain(Row: Record "BVC Row"): Text
    var
        Second: Codeunit "BVC Callee";
    begin
        exit('first ' + Tools.State(Row) + ' second ' + Second.Read(Row));
    end;

    procedure ChainOnly(Row: Record "BVC Row"): Text
    var
        Second: Codeunit "BVC Callee";
    begin
        exit('second ' + Second.Read(Row));
    end;

    procedure ReadShared(Row: Record "BVC Shared"): Text
    begin
        exit(Tools.SharedState(Row));
    end;

    procedure ReadTemp(Row: Record "BVC Row" temporary): Text
    var
        Text: Text;
    begin
        Text := Tools.State(Row) + ' markedOnly=' + Format(Row.MarkedOnly()) + ' rows=';
        if Row.FindSet() then
            repeat
                Text += Row.Name + ';';
            until Row.Next() = 0;
        exit(Text);
    end;

    procedure ReadStored(Row: Record "BVC Row"): Text
    var
        Text: Text;
    begin
        Text := Tools.State(Row) + ' markedOnly=' + Format(Row.MarkedOnly()) + ' rows=';
        if Row.FindSet() then
            repeat
                Text += Row.Name + ';';
            until Row.Next() = 0;
        exit(Text);
    end;

    // The hand-offs: the copy goes on without another read of it here.
    procedure RepView(Row: Record "BVC Row")
    var
        Rep: Report "BVC Rep";
    begin
        Rep.SetTableView(Row);
        Rep.Run();
    end;

    procedure RepRun(Row: Record "BVC Row")
    begin
        Report.Run(Report::"BVC Rep", false, false, Row);
    end;

    procedure RepRunModal(Row: Record "BVC Row")
    begin
        Report.RunModal(Report::"BVC Rep", false, false, Row);
    end;

    procedure XmlExport(Row: Record "BVC Row")
    var
        Out: Record "BVC Out";
        Port: XmlPort "BVC Port";
        Stream: OutStream;
    begin
        Out.Data.CreateOutStream(Stream);
        Port.SetTableView(Row);
        Port.SetDestination(Stream);
        Port.Export();
    end;

    procedure FilterPage(Row: Record "BVC Row"): Text
    var
        Builder: FilterPageBuilder;
    begin
        Builder.AddRecord('Row', Row);
        exit('view=' + Builder.GetView('Row', false));
    end;

    procedure PageRun(Row: Record "BVC Row")
    begin
        Page.RunModal(Page::"BVC List", Row);
    end;

    procedure PageView(Row: Record "BVC Row")
    var
        List: Page "BVC List";
    begin
        List.SetTableView(Row);
        List.RunModal();
    end;

    procedure UrlNoCompany(Row: Record "BVC Row"): Text
    begin
        exit(Tools.Param(GetUrl(ClientType::Web, '', ObjectType::Page, Page::"BVC List", Row, true)));
    end;

    procedure UrlCompany(Row: Record "BVC Row"): Text
    begin
        exit(Tools.Param(GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::"BVC List", Row, true)));
    end;
}

codeunit 50103 "BVC Keep"
{
    SingleInstance = true;
    var
        Kept: Record "BVC Row";
        KeptValue: Variant;
        Tools: Codeunit "BVC Tools";

    procedure Assign(Row: Record "BVC Row")
    begin
        Clear(Kept);
        Kept := Row;
    end;

    procedure CopyIt(Row: Record "BVC Row")
    begin
        Clear(Kept);
        Kept.Copy(Row);
    end;

    procedure AsValue(Row: Record "BVC Row")
    begin
        KeptValue := Row;
    end;

    procedure ReadKept(): Text
    begin
        exit(Tools.State(Kept));
    end;

    procedure ReadValue(): Text
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(KeptValue);
        exit('co=' + Tools.Co(Ref.CurrentCompany()) + ' iso=' + Format(Ref.ReadIsolation()) + ' f={' + Ref.GetFilters() + '} grp=' + Format(Ref.FilterGroup())
            + ' key=' + Ref.CurrentKey() + ' name=' + Format(Ref.Field(2).Value) + ' n=' + Format(Ref.Count()));
    end;
}

report 50100 "BVC Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(R; "BVC Row")
        {
            trigger OnPreDataItem()
            var
                Log: Codeunit "BVC Log";
                Tools: Codeunit "BVC Tools";
            begin
                Log.Add('pre co=' + Tools.Co(R.CurrentCompany()) + ' f={' + R.GetFilters() + '} rows=');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "BVC Log";
            begin
                Log.Add(R.Name);
            end;
        }
    }
}

xmlport 50100 "BVC Port"
{
    Direction = Export;
    schema
    {
        textelement(root)
        {
            tableelement(R; "BVC Row")
            {
                fieldelement(Id; R.Id) { }

                trigger OnPreXmlItem()
                var
                    Log: Codeunit "BVC Log";
                    Tools: Codeunit "BVC Tools";
                begin
                    Log.Add('pre co=' + Tools.Co(R.CurrentCompany()) + ' f={' + R.GetFilters() + '} rows=');
                end;

                trigger OnAfterGetRecord()
                var
                    Log: Codeunit "BVC Log";
                begin
                    Log.Add(R.Name);
                end;
            }
        }
    }
}

page 50100 "BVC List"
{
    PageType = List;
    SourceTable = "BVC Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

// What a copy with no filter holds. The rows are read after the loaded fields.
codeunit 50104 "BVC NF Probe"
{
    procedure Show(var Row: Record "BVC Row"): Text
    var
        Tools: Codeunit "BVC Tools";
        Text: Text;
        Order: Text;
        i: Integer;
    begin
        Text := 'co=' + Tools.Co(Row.CurrentCompany()) + ' iso=' + Format(Row.ReadIsolation()) + ' grp=' + Format(Row.FilterGroup())
            + ' f={' + Row.GetFilters() + '} key=' + Row.CurrentKey() + ' asc=' + Format(Row.Ascending())
            + ' doc loaded=' + Format(Row.AreFieldsLoaded(Row.Doc)) + ' amount loaded=' + Format(Row.AreFieldsLoaded(Row.Amount));
        if not TryOrder(Row, Order) then
            Order := ' getasc=error';
        Text += Order + ' rows=';
        if Row.FindSet() then
            repeat
                i += 1;
                Text += Row.Name + '(' + Format(Row.Total) + ');';
            until (i = 3) or (Row.Next() = 0);
        exit(Text + ' n=' + Format(Row.Count()));
    end;

    [TryFunction]
    local procedure TryOrder(var Row: Record "BVC Row"; var Order: Text)
    begin
        if StrPos(Row.CurrentKey(), 'Status') > 0 then
            Order := ' getasc Status=' + Format(Row.GetAscending(Status)) + ' Name=' + Format(Row.GetAscending(Name))
        else
            Order := ' getasc Id=' + Format(Row.GetAscending(Id));
    end;
}

codeunit 50105 "BVC NF Callee"
{
    procedure Read(Row: Record "BVC Row"): Text
    var
        Probe: Codeunit "BVC NF Probe";
    begin
        exit(Probe.Show(Row));
    end;
}

page 50101 "BVC NF List"
{
    PageType = List;
    SourceTable = "BVC Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    procedure Read(Row: Record "BVC Row"): Text
    var
        Probe: Codeunit "BVC NF Probe";
    begin
        exit(Probe.Show(Row));
    end;
}

report 50101 "BVC NF Rep"
{
    ProcessingOnly = true;
    dataset
    {
    }

    procedure Read(Row: Record "BVC Row"): Text
    var
        Probe: Codeunit "BVC NF Probe";
    begin
        exit(Probe.Show(Row));
    end;
}
