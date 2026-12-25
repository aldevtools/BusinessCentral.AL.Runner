// Reads of a named company sorted by a FlowField, and FlowFields of a record that names no company whose formula reaches a
// second FlowField, in per-database install code. Rows: line and shared line A 2, B 0, C 1; one install codeunit per shape,
// because a refusal stops the codeunit.
table 50105 "LT NC Line"
{
    Caption = 'LT NC Line Words';
    fields { field(1; K; Code[10]) { } field(2; No; Integer) { } }
    keys { key(PK; K, No) { Clustered = true; } }
}
table 50106 "LT NC Shared"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; No; Integer) { }
        field(3; "Has Line"; Boolean) { FieldClass = FlowField; CalcFormula = exist("LT NC Line" where(K = field(K))); }
    }
    keys { key(PK; K, No) { Clustered = true; } }
}
table 50107 "LT NC Leaf"
{
    Caption = 'LT NC Leaf Words';
    fields { field(1; K; Code[10]) { } }
    keys { key(PK; K) { Clustered = true; } }
}
table 50108 "LT NC Mid"
{
    Caption = 'LT NC Mid Words';
    fields
    {
        field(1; K; Code[10]) { }
        field(2; No; Integer) { }
        field(3; "Has Leaf"; Boolean) { FieldClass = FlowField; CalcFormula = exist("LT NC Leaf" where(K = field(K))); }
    }
    keys { key(PK; K) { Clustered = true; } }
}
table 50109 "LT NC Sort Head"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; "To Date"; Date) { }
        field(10; "Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Line" where(K = field(K))); }
        field(11; "Global Count"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Shared" where(K = field(K))); }
        field(12; "Period Count"; Integer) { FieldClass = FlowField; CalcFormula = count("Accounting Period" where("Starting Date" = field(upperlimit("To Date")))); }
        field(20; "Shared With Line"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Shared" where("Has Line" = const(true))); }
        field(22; "Leaf Count"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Leaf" where(K = field(K))); }
        field(23; "Shared By Own"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Shared" where(No = field("Line Count"))); }
        field(25; "Mid With Leaf"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Mid" where("Has Leaf" = const(true))); }
        field(26; "Mid By Own"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Mid" where(No = field("Leaf Count"))); }
        field(27; "Two Own"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Shared" where(No = field("Leaf Count"), K = field("Line Key"))); }
        field(28; "Shared All"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Shared"); }
        field(29; "Line Key"; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("LT NC Line".K where(K = field(K))); }
    }
    keys { key(PK; K) { Clustered = true; } }
}
codeunit 50220 "LT NC Sort Seed"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        if CompanyName() <> 'CRONUS International Ltd.' then
            exit;
        Head('A', 20991231D);
        Head('B', 19000101D);
        Head('C', 19000101D);
        Row('A', 1);
        Row('A', 2);
        Row('C', 1);
    end;

    local procedure Head(K: Code[10]; ToDate: Date)
    var
        H: Record "LT NC Sort Head";
    begin
        H.K := K;
        H."To Date" := ToDate;
        H.Insert();
    end;

    local procedure Row(K: Code[10]; No: Integer)
    var
        L: Record "LT NC Line";
        S: Record "LT NC Shared";
    begin
        L.K := K;
        L.No := No;
        L.Insert();
        S.K := K;
        S.No := No;
        S.Insert();
    end;
}
codeunit 50221 "LT NC Sorted Reads"
{
    procedure Sorted(Shape: Code[50]; SortField: Text; Op: Text)
    var
        Facts: Text;
    begin
        if not TrySorted(SortField, Op, Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Save(Shape, Facts);
    end;

    procedure NoCompany(Shape: Code[50]; FieldNo: Integer; Route: Text)
    var
        Facts: Text;
    begin
        if not TryCalc(FieldNo, Route, Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Save(Shape, Facts);
    end;

    local procedure Save(Shape: Code[50]; Facts: Text)
    var
        Result: Record "LT NC Result";
    begin
        Result.Shape := Shape;
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure TrySorted(SortField: Text; Op: Text; var Facts: Text)
    var
        H: Record "LT NC Sort Head";
        Ref: RecordRef;
    begin
        H.ChangeCompany('CRONUS International Ltd.');
        case SortField of
            'Line':
                H.SetCurrentKey("Line Count");
            'Global':
                H.SetCurrentKey("Global Count");
            'Period':
                H.SetCurrentKey("Period Count");
            'View':
                H.SetView('sorting("Line Count")');
        end;
        case Op of
            'FindFirst':
                H.FindFirst();
            'FindLast':
                H.FindLast();
            'Find-':
                H.Find('-');
            'Find+':
                H.Find('+');
            'RecordRef':
                begin
                    Ref.GetTable(H);
                    Ref.FindLast();
                    Ref.SetTable(H);
                end;
            else begin
                if Op = 'Down' then
                    H.Ascending(false);
                if H.FindSet() then
                    repeat
                        Facts += H.K;
                    until H.Next() = 0;
                exit;
            end;
        end;
        Facts := StrSubstNo('%1 %2/%3/%4', H.K, H."Line Count", H."Global Count", H."Period Count" > 0);
    end;

    [TryFunction]
    local procedure TryCalc(FieldNo: Integer; Route: Text; var Facts: Text)
    var
        H: Record "LT NC Sort Head";
        Ref: RecordRef;
        FRef: FieldRef;
    begin
        H.K := 'A';
        if Route = 'FieldRef' then begin
            Ref.GetTable(H);
            FRef := Ref.Field(FieldNo);
            FRef.CalcField();
            Facts := Format(FRef.Value());
            exit;
        end;
        case FieldNo of
            20:
                H.CalcFields("Shared With Line");
            23:
                H.CalcFields("Shared By Own");
            25:
                H.CalcFields("Mid With Leaf");
            26:
                H.CalcFields("Mid By Own");
            27:
                H.CalcFields("Two Own");
            28:
                H.CalcFields("Shared All");
        end;
        Facts := Format(H."Shared With Line" + H."Shared By Own" + H."Mid With Leaf" + H."Mid By Own" + H."Two Own" + H."Shared All");
    end;
}
codeunit 50222 "LT NC S50222"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEFINDFIRST', 'Line', 'FindFirst');
    end;
}
codeunit 50223 "LT NC S50223"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEFINDLAST', 'Line', 'FindLast');
    end;
}
codeunit 50224 "LT NC S50224"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEFINDMINUS', 'Line', 'Find-');
    end;
}
codeunit 50225 "LT NC S50225"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEFINDPLUS', 'Line', 'Find+');
    end;
}
codeunit 50226 "LT NC S50226"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEWALK', 'Line', 'Walk');
    end;
}
codeunit 50227 "LT NC S50227"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINEWALKDOWN', 'Line', 'Down');
    end;
}
codeunit 50228 "LT NC S50228"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTLINERECORDREF', 'Line', 'RecordRef');
    end;
}
codeunit 50229 "LT NC S50229"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTVIEWFINDLAST', 'View', 'FindLast');
    end;
}
codeunit 50230 "LT NC S50230"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTGLOBALFINDLAST', 'Global', 'FindLast');
    end;
}
codeunit 50231 "LT NC S50231"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTGLOBALWALK', 'Global', 'Walk');
    end;
}
codeunit 50232 "LT NC S50232"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTNONEFINDPLUS', '', 'Find+');
    end;
}
codeunit 50233 "LT NC S50233"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTPERIODFINDFIRST', 'Period', 'FindFirst');
    end;
}
codeunit 50234 "LT NC S50234"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.Sorted('SORTPERIODWALK', 'Period', 'Walk');
    end;
}
codeunit 50235 "LT NC S50235"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDBYOWNCALCFIELDS', 23, 'CalcFields');
    end;
}
codeunit 50236 "LT NC S50236"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDBYOWNFIELDREF', 23, 'FieldRef');
    end;
}
codeunit 50237 "LT NC S50237"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('MIDBYOWNCALCFIELDS', 26, 'CalcFields');
    end;
}
codeunit 50238 "LT NC S50238"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('MIDBYOWNFIELDREF', 26, 'FieldRef');
    end;
}
codeunit 50239 "LT NC S50239"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('MIDWITHLEAFCALCFIELDS', 25, 'CalcFields');
    end;
}
codeunit 50240 "LT NC S50240"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('MIDWITHLEAFFIELDREF', 25, 'FieldRef');
    end;
}
codeunit 50241 "LT NC S50241"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDALLCALCFIELDS', 28, 'CalcFields');
    end;
}
codeunit 50242 "LT NC S50242"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDALLFIELDREF', 28, 'FieldRef');
    end;
}
codeunit 50243 "LT NC S50243"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDWITHLINECALCFIELDS', 20, 'CalcFields');
    end;
}
codeunit 50244 "LT NC S50244"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('SHAREDWITHLINEFIELDREF', 20, 'FieldRef');
    end;
}
codeunit 50245 "LT NC S50245"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('TWOOWNCALCFIELDS', 27, 'CalcFields');
    end;
}
codeunit 50246 "LT NC S50246"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Sorted Reads";
    begin
        Reads.NoCompany('TWOOWNFIELDREF', 27, 'FieldRef');
    end;
}
