// FlowFields and CountApprox of a record that names a company or none, in per-database install code.
table 50103 "LT NC Head"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(10; "Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Per Company" where(K = field(K))); }
        field(11; "Line Sum"; Integer) { FieldClass = FlowField; CalcFormula = sum("LT NC Per Company".V where(K = field(K))); }
        field(31; "Period Count"; Integer) { FieldClass = FlowField; CalcFormula = count("Accounting Period"); }
        field(30; "Has Period"; Boolean) { FieldClass = FlowField; CalcFormula = exist("Accounting Period"); }
    }
    keys { key(PK; K) { Clustered = true; } }
}
table 50104 "LT NC Global Head"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Code[10]) { }
        field(10; "Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("LT NC Per Company" where(K = field(K))); }
    }
    keys { key(PK; K) { Clustered = true; } }
}
codeunit 50195 "LT NC Head Seed"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Head: Record "LT NC Head";
    begin
        if CompanyName() <> 'CRONUS International Ltd.' then
            exit;
        Head.K := 'A';
        Head.Insert();
        Head.K := 'B';
        Head.Insert();
        Head.ChangeCompany('My Company');
        Head.K := 'C';
        Head.Insert();
    end;
}
codeunit 50196 "LT NC F50196"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'COUNTAPPROXNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        Facts := Format(R.CountApprox());
    end;
}
codeunit 50197 "LT NC F50197"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'COUNTAPPROXOTHER';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('My Company');
        Facts := Format(R.CountApprox());
    end;
}
codeunit 50198 "LT NC F50198"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'COUNTAPPROXBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        Facts := Format(R.CountApprox());
    end;
}
codeunit 50199 "LT NC F50199"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'CALCFIELDSNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        R.K := 'A';
        R.CalcFields("Line Count", "Line Sum");
        Facts := StrSubstNo('%1 %2', R."Line Count", R."Line Sum");
    end;
}
codeunit 50200 "LT NC F50200"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'CALCFIELDSOTHER';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('My Company');
        R.K := 'C';
        R.CalcFields("Line Count", "Line Sum");
        Facts := StrSubstNo('%1 %2', R."Line Count", R."Line Sum");
    end;
}
codeunit 50201 "LT NC F50201"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'CALCFIELDSBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.K := 'A';
        R.CalcFields("Line Count");
        Facts := Format(R."Line Count");
    end;
}
codeunit 50202 "LT NC F50202"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'COUNTFLOWFILTERNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        R.SetRange("Line Count", 1);
        Facts := Format(R.Count());
    end;
}
codeunit 50203 "LT NC F50203"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'COUNTFLOWFILTERBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.SetRange("Line Count", 1);
        Facts := Format(R.Count());
    end;
}
codeunit 50204 "LT NC F50204"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FINDSETAUTONAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        R.SetAutoCalcFields("Line Sum");
        if R.FindSet() then
            repeat
                Facts += Format(R."Line Sum") + ' ';
            until R.Next() = 0;
    end;
}
codeunit 50205 "LT NC F50205"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FINDSETAUTOBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.SetAutoCalcFields("Line Sum");
        Facts := Format(R.FindSet());
    end;
}
codeunit 50206 "LT NC F50206"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'PERIODCALCFIELDSNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        R.CalcFields("Has Period");
        Facts := Format(R."Has Period");
    end;
}
codeunit 50207 "LT NC F50207"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'PERIODCALCFIELDSBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.CalcFields("Has Period");
        Facts := Format(R."Has Period");
    end;
}
codeunit 50208 "LT NC F50208"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'PERIODCOUNTFILTERNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        R.SetRange("Has Period", true);
        Facts := Format(R.Count());
    end;
}
codeunit 50209 "LT NC F50209"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FIELDREFCALCNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"LT NC Head", false, 'CRONUS International Ltd.');
        F := R.Field(1);
        F.Value := 'A';
        F := R.Field(10);
        F.CalcField();
        Facts := Format(F.Value());
    end;
}
codeunit 50210 "LT NC F50210"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FIELDREFCALCBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"LT NC Head", false, '');
        F := R.Field(10);
        F.CalcField();
        Facts := Format(F.Value());
    end;
}
codeunit 50211 "LT NC F50211"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FIELDREFPERIODCOUNTNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"LT NC Head", false, 'CRONUS International Ltd.');
        F := R.Field(31);
        F.CalcField();
        Facts := Format(F.Value());
    end;
}
codeunit 50212 "LT NC F50212"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'FIELDREFPERIODNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"LT NC Head", false, 'CRONUS International Ltd.');
        F := R.Field(30);
        F.CalcField();
        Facts := Format(F.Value());
    end;
}
codeunit 50213 "LT NC F50213"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'RETENTIONISEMPTYNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
    begin
        R.Open(3901, false, 'CRONUS International Ltd.');
        Facts := Format(R.IsEmpty());
    end;
}
codeunit 50214 "LT NC F50214"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'EMAILOUTBOXFINDFIRSTNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: RecordRef;
    begin
        R.Open(8888, false, 'CRONUS International Ltd.');
        Facts := Format(R.FindFirst());
    end;
}
codeunit 50215 "LT NC F50215"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'GETBYSYSTEMIDNAMED';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        R.ChangeCompany('CRONUS International Ltd.');
        Facts := Format(R.GetBySystemId(CreateGuid()));
    end;
}
codeunit 50216 "LT NC F50216"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'GETBYSYSTEMIDBLANK';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head";
    begin
        Facts := Format(R.GetBySystemId(CreateGuid()));
    end;
}
codeunit 50217 "LT NC F50217"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'TEMPORARYHEADCALCFIELDS';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Head" temporary;
    begin
        R.K := 'A';
        R.Insert();
        R.CalcFields("Line Count");
        Facts := Format(R."Line Count");
    end;
}
codeunit 50218 "LT NC F50218"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'GLOBALHEADCOUNTAPPROX';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Global Head";
    begin
        Facts := Format(R.CountApprox());
    end;
}
codeunit 50219 "LT NC F50219"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Result: Record "LT NC Result";
        Facts: Text;
    begin
        if not Read(Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Result.Shape := 'GLOBALHEADCOUNTFLOWFILTER';
        Result.Answer := CopyStr(Facts, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    [TryFunction]
    local procedure Read(var Facts: Text)
    var
        R: Record "LT NC Global Head";
    begin
        R.SetRange("Line Count", 1);
        Facts := Format(R.Count());
    end;
}
