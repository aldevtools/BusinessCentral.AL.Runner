// Round-1 review neighbors of the TableFilter name rules (corpus PR 1890, TableFilterNameResolveR1.al; al-runner issue 10179).
// One fact flipped per test: Unicode case (measured letters, a prefix inside ß), disabled fields, declaration and class order,
// base against extension fields (and the unmeasured mix of the two orders), CaptionClass storage, table number forms, Decimal
// values (measured and longer), and a CaptionML table on a successful Evaluate (no assumption mark).
table 50320 "NR1 Ärger A"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Ärger A F"; Integer) { }
        field(3; "ärger B F"; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50321 "NR1 ärger B"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50322 "NR1 Faß A"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50323 "NR1 Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flt; TableFilter) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50324 "NR1 Order"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; "Dc Mike"; Integer) { }
        field(4; "Dc Zulu"; Integer) { }
        field(5; "Kd Dis"; Integer) { Enabled = false; }
        field(6; "Kf Flow"; Integer) { FieldClass = FlowField; CalcFormula = count("NR1 Holder"); Editable = false; }
        field(7; "Kf Filter"; Integer) { FieldClass = FlowFilter; }
        field(8; "Pre Cls"; Integer) { CaptionClass = '3,Cls Cap'; }
        field(10; Amount; Decimal) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50325 "NR1 Ext Base"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; "Mx Flow"; Integer) { FieldClass = FlowField; CalcFormula = count("NR1 Holder"); Editable = false; }
        field(60000; "Pre Base"; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 50326 "NR1 Ext Base Ext" extends "NR1 Ext Base"
{
    fields
    {
        field(50330; "Pre Ext"; Integer) { }
        field(50331; "Mx Norm"; Integer) { }
    }
}

table 50327 "NR1 CapML"
{
    DataClassification = SystemMetadata;
    CaptionML = ENU = 'NR1 Cap Enu';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50328 "NR1 Cls Pass"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Ab Cls"; Integer) { CaptionClass = '3,Ab Class'; }
        field(3; "Cd Plain"; Integer) { Caption = 'Plain Cap'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50329 "NR1 Cls Match"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Ab Cls"; Integer) { CaptionClass = '3,Ab Class'; Caption = 'Plain Zed'; }
        field(3; "Cd Plain"; Integer) { Caption = 'Plain Cap'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50340 "NR1 Neighbors"
{
    Subtype = Test;

    local procedure Ret(Value: Text): Text
    var
        H: Record "NR1 Holder";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := Evaluate(H.Flt, Value);
        exit(Format(Ok) + '|[' + Format(H.Flt) + ']|' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure NotFound(Value: Text; Id: Text): Text
    begin
        exit('No|[]|The value "' + Value + '" can''t be evaluated into type TableFilter. \      The metadata object Table ' + Id + ' was not found.\      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table ' + Id + ' and republish it. \      Or, run a technical upgrade of the application database with the ''Force'' flag set.\    |Evaluate:MetadataNotFound');
    end;

    local procedure FieldNotFound(Value: Text; Field: Text; Table: Text): Text
    begin
        exit('No|[]|The value "' + Value + '" can''t be evaluated into type TableFilter. The supplied field number ''' + Field + ''' cannot be found in the ''' + Table + ''' table.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure Unicode_TablePrefix_LowestId()
    begin
        Check(Ret('NR1 ärger: No.=A'), 'Yes|[NR1 Ärger A: No.=A]||');
    end;

    [Test]
    procedure Unicode_TableExact_OtherCase()
    begin
        Check(Ret('NR1 ÄRGER B: No.=A'), 'Yes|[NR1 ärger B: No.=A]||');
    end;

    [Test]
    procedure Unicode_SharpS_AsSS()
    begin
        Check(Ret('NR1 FASS: No.=A'), 'Yes|[NR1 Faß A: No.=A]||');
    end;

    [Test]
    procedure Unicode_PrefixInsideSharpS_KeepsMain()
    begin
        Check(Ret('NR1 Fas: No.=A'), NotFound('NR1 Fas: No.=A', '-1'));
    end;

    [Test]
    procedure Unicode_FieldExact_OtherCase()
    begin
        Check(Ret('NR1 Ärger A: ärger b f=1'), 'Yes|[NR1 Ärger A: ärger B F=1]||');
    end;

    [Test]
    procedure Field_Disabled_ExactName_NotFound()
    begin
        Check(Ret('NR1 Order: Kd Dis=1'), FieldNotFound('NR1 Order: Kd Dis=1', 'Kd Dis', 'NR1 Order'));
    end;

    [Test]
    procedure Field_Disabled_ByNumber()
    begin
        Check(Ret('NR1 Order: 5=1'), 'Yes|[NR1 Order: Kd Dis=1]||');
    end;

    [Test]
    procedure Field_Prefix_DeclarationOrder()
    begin
        Check(Ret('NR1 Order: Dc=1'), 'Yes|[NR1 Order: Dc Mike=1]||');
    end;

    [Test]
    procedure Field_Prefix_FlowFilterBeforeFlowField()
    begin
        Check(Ret('NR1 Order: Kf=1'), 'Yes|[NR1 Order: Kf Filter=1]||');
    end;

    [Test]
    procedure Field_Prefix_BaseBeforeExtension()
    begin
        Check(Ret('NR1 Ext Base: Pre=1'), 'Yes|[NR1 Ext Base: Pre Base=1]||');
    end;

    [Test]
    procedure Field_Prefix_ExtensionAgainstBaseFlowField_KeepsMain()
    begin
        Check(Ret('NR1 Ext Base: Mx=1'), FieldNotFound('NR1 Ext Base: Mx=1', 'Mx', 'NR1 Ext Base'));
    end;

    [Test]
    procedure CaptionClass_Prefix_StoredByName()
    begin
        Check(Ret('NR1 Order: Pre=1'), 'Yes|[NR1 Order: Pre Cls=1]||');
    end;

    [Test]
    procedure CaptionClass_Text_NotFound()
    begin
        Check(Ret('NR1 Order: Cls Cap=1'), FieldNotFound('NR1 Order: Cls Cap=1', 'Cls Cap', 'NR1 Order'));
    end;

    [Test]
    procedure Number_Plus_NamesNumber()
    begin
        Check(Ret('+50349: No.=A'), NotFound('+50349: No.=A', '50349'));
    end;

    [Test]
    procedure Number_LeadingZero_NamesNumber()
    begin
        Check(Ret('050349: No.=A'), NotFound('050349: No.=A', '50349'));
    end;

    [Test]
    procedure Number_MinusOne()
    begin
        Check(Ret('-1: No.=A'), NotFound('-1: No.=A', '-1'));
    end;

    [Test]
    procedure Number_TooLarge_TableMinusOne()
    begin
        Check(Ret('99999999999: No.=A'), NotFound('99999999999: No.=A', '-1'));
    end;

    [Test]
    procedure Number_OtherNegative_KeepsMain()
    begin
        Check(Ret('-5: No.=A'), 'No|[]|The value "-5: No.=A" can''t be evaluated into type TableFilter.|Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure Decimal_TwoFractionDigits_Normalized()
    begin
        Check(Ret('NR1 Order: Amount=9.90'), 'Yes|[NR1 Order: Amount=9.9]||');
    end;

    [Test]
    procedure Decimal_LeadingZero_Normalized()
    begin
        Check(Ret('NR1 Order: Amount=09'), 'Yes|[NR1 Order: Amount=9]||');
    end;

    [Test]
    procedure Decimal_ThreeDigits_KeepsMain()
    begin
        Check(Ret('NR1 Order: Amount=100'), 'Yes|[NR1 Order: Amount=100]||');
    end;

    [Test]
    procedure Decimal_Range_AsWritten()
    begin
        Check(Ret('NR1 Order: Amount=0..9'), 'Yes|[NR1 Order: Amount=0..9]||');
    end;

    [Test]
    procedure CaptionMLTable_Success_StaysClean()
    begin
        Check(Ret('NR1 CapML: No.=A'), 'Yes|[NR1 CapML: No.=A]||');
    end;

    [Test]
    procedure CaptionPrefix_PastCaptionClassField()
    begin
        Check(Ret('NR1 Cls Pass: Plain=1'), 'Yes|[NR1 Cls Pass: Plain Cap=1]||');
    end;

    [Test]
    procedure CaptionPrefix_CaptionClassFieldCaptionStarts_KeepsMain()
    begin
        Check(Ret('NR1 Cls Match: Plain=1'), FieldNotFound('NR1 Cls Match: Plain=1', 'Plain', 'NR1 Cls Match'));
    end;
}
