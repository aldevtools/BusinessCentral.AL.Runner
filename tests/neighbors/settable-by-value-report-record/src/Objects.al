table 50100 "STB Header"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Kind"; Integer) { }
        field(3; "Customer No."; Code[20]) { }
        field(4; "Entries"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("STB Line" where("Header No." = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByKind; Kind, "No.") { }
    }
}

table 50101 "STB Line"
{
    fields
    {
        field(1; "Header No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
    }
    keys
    {
        key(PK; "Header No.", "Line No.") { Clustered = true; }
    }
}

codeunit 50100 "STB Results"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Set(Value: Text)
    begin
        Text += Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;
}

codeunit 50101 "STB Mgt"
{
    // What "Data Type Management".GetRecordRef does for a Variant that holds a record, then SetTable.
    procedure Read(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
        Results: Codeunit "STB Results";
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Results.Set(StrSubstNo('no=%1 cust=%2;', Header."No.", Header."Customer No."));
    end;

    procedure ReadView(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
        Results: Codeunit "STB Results";
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Results.Set(StrSubstNo('no=%1 f={%2};', Header."No.", Header.GetFilters()));
    end;
}

report 50100 "STB Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50101 "STB Sorted View"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            DataItemTableView = sorting(Kind, "No.") where(Kind = filter(1 ..));
            RequestFilterFields = "No.";

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50102 "STB Calc Fields"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            CalcFields = Entries;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50103 "STB Columns"
{
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            column(No; "No.") { }
            column(Entries; Entries) { }

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50104 "STB Set Order"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnPreDataItem()
            begin
                SetCurrentKey(Kind);
                SetAscending(Kind, false);
            end;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50105 "STB Auto Calc"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnPreDataItem()
            begin
                SetAutoCalcFields(Entries);
            end;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50106 "STB Load Fields"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnPreDataItem()
            begin
                SetLoadFields("Customer No.");
            end;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

codeunit 50102 "STB Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Header: Record "STB Header";
    begin
        Header.DeleteAll();
        Header.Init();
        Header."No." := 'A';
        Header.Kind := 1;
        Header."Customer No." := 'C1';
        Header.Insert();
    end;

    local procedure Expect(Expected: Text)
    var
        Results: Codeunit "STB Results";
        Got: Text;
    begin
        Got := Results.Take();
        if Got <> Expected then
            Error('got %1', Got);
    end;

    local procedure Filtered(var Header: Record "STB Header")
    begin
        Seed();
        Header.SetRange("No.", 'A');
    end;

    [Test]
    procedure Plain()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Plain", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure SortedView()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Sorted View", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure CalcFieldsProperty()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Calc Fields", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure Columns()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.SaveAsXml(Report::"STB Columns", '', Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure SetOrder()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Set Order", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure AutoCalc()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Auto Calc", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure LoadFields()
    var
        Header: Record "STB Header";
    begin
        Filtered(Header);
        Report.RunModal(Report::"STB Load Fields", false, false, Header);
        Expect('no=A cust=C1;');
    end;

    [Test]
    procedure CodeunitProcedureGroup1()
    var
        Header: Record "STB Header";
        Mgt: Codeunit "STB Mgt";
    begin
        Seed();
        Header.FilterGroup(1);
        Header.SetRange("No.", 'A');
        Header.FilterGroup(0);
        Header.FindFirst();
        ByValueRead(Header);
        Expect('no=A cust=C1;');
    end;

    local procedure ByValueRead(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50107 "STB Nested"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            DataItemTableView = sorting(Kind, "No.") where(Kind = filter(1 ..));

            trigger OnAfterGetRecord()
            begin
                Outer();
            end;
        }
    }

    local procedure Outer()
    begin
        ByValue(Header);
    end;

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

report 50108 "STB Group 3"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnPreDataItem()
            begin
                FilterGroup(3);
                SetRange(Kind, 1);
                FilterGroup(0);
            end;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Mgt: Codeunit "STB Mgt";
    begin
        Mgt.Read(Rec);
    end;
}

codeunit 50103 "STB More Tests"
{
    Subtype = Test;

    local procedure Run(Id: Integer)
    var
        Header: Record "STB Header";
        Results: Codeunit "STB Results";
        Got: Text;
    begin
        Header.DeleteAll();
        Header.Init();
        Header."No." := 'A';
        Header.Kind := 1;
        Header."Customer No." := 'C1';
        Header.Insert();
        Header.SetRange("No.", 'A');
        Report.RunModal(Id, false, false, Header);
        Got := Results.Take();
        if Got <> 'no=A cust=C1;' then
            Error('got %1', Got);
    end;

    [Test]
    procedure NestedCall()
    begin
        Run(Report::"STB Nested");
    end;

    [Test]
    procedure Group3()
    begin
        Run(Report::"STB Group 3");
    end;
}
