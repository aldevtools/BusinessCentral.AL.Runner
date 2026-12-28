// The data source of a data-driven test sets the group 1 filter of a table; its cases then read the table. A case is a reader that
// does not ask the set. 'served' writes the set through a variable that does not hold it: main refuses that call and runs no case.
table 97960 "G1D Row"
{
    fields { field(1; Id; Code[10]) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1D Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Code[10]) { TableRelation = "G1D Row"; }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1D Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 97960 "G1D Query"
{
    elements { dataitem(Rows; "G1D Row") { column(Id; Id) { } } }
}

codeunit 97960 "G1D Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var R: Record "G1D Row"; H: Record "G1D Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := 'R' + Format(I); R.Flag := I mod 2 = 0; R.Insert();
        end;
        H.Id := 1; H.Insert();
    end;
}

interface "G1D Reader"
{
    procedure Read();
}

codeunit 97961 "G1D Case" implements ITestContext, "G1D Reader"
{
    var What: Text;

    procedure SetWhat(NewWhat: Text) begin What := NewWhat; end;

    procedure Read()
    var H: Record "G1D Host"; Q: Query "G1D Query"; Seen: Integer;
    begin
        H.Get(1);
        case What of
            'flowfield': begin H.CalcFields(Cnt); Seen := H.Cnt; end;
            'query': begin Q.Open(); while Q.Read() do Seen += 1; Q.Close(); end;
            'relation': begin H.Validate(RowId, 'R1'); Seen := 5; end;
        end;
        if Seen <> 5 then Error('%1 read %2', What, Seen);
    end;
}

codeunit 97962 "G1D Source" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var Holder, Other : Record "G1D Row"; Cases: List of [Text];
    begin
        Holder.FilterGroup(1); Other.FilterGroup(1);
        case DataSetIdentifier of
            'served': begin Holder.SetRange(Flag, false); Other.SetRange(Flag, true); end;
            'taken back': begin Holder.SetRange(Flag, false); Other.SetRange(Flag, true); Other.SetRange(Flag); end;
            'main': Holder.SetRange(Flag, true);
            'main taken back': begin Holder.SetRange(Flag, true); Holder.SetRange(Flag); end;
        end;
        Cases.Add('flowfield'); Cases.Add('query'); Cases.Add('relation');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var TestCase: Codeunit "G1D Case";
    begin
        TestCase.SetWhat(TestCaseIdentifier);
        exit(TestCase);
    end;
}

// 'After' is the next method, whose own source makes no such call: main runs it.
codeunit 97970 "G1D Served"
{
    Subtype = Test;

    [TestDataSource(97962, 'served')] procedure A(Context: Interface ITestContext) var R: Interface "G1D Reader"; begin R := Context as "G1D Reader"; R.Read(); end;
    [TestDataSource(97962, 'nothing')] procedure After(Context: Interface ITestContext) var R: Interface "G1D Reader"; begin R := Context as "G1D Reader"; R.Read(); end;
}

// The set has no filter left when the cases read: the rows are Business Central's.
codeunit 97971 "G1D Taken Back"
{
    Subtype = Test;

    [TestDataSource(97962, 'taken back')] procedure A(Context: Interface ITestContext) var R: Interface "G1D Reader"; begin R := Context as "G1D Reader"; R.Read(); end;
}

codeunit 97972 "G1D Main"
{
    Subtype = Test;

    [TestDataSource(97962, 'main')] procedure A(Context: Interface ITestContext) var R: Interface "G1D Reader"; begin R := Context as "G1D Reader"; R.Read(); end;
}

codeunit 97973 "G1D Main Taken Back"
{
    Subtype = Test;

    [TestDataSource(97962, 'main taken back')] procedure A(Context: Interface ITestContext) var R: Interface "G1D Reader"; begin R := Context as "G1D Reader"; R.Read(); end;
}
