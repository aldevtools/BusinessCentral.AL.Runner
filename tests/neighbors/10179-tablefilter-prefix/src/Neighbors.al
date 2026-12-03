// Neighbors of the TableFilter name rules of corpus PR 1890 (al-runner issue 10179). One fact flipped per test: the table part
// (exact, prefix, empty, number, sign), the field part (name or caption prefix, empty, a number no field has, a system field, a
// CaptionClass below), the Decimal filter length, the table's CaptionML and the session language. Tests whose head answer differs
// from main's expect BC's answer from the probe; the others expect main's answer.
table 50300 "NTP Trip Mock Document Long"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50301 "NTP Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flt; TableFilter) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50302 "NTP Ord B"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Rate Two"; Integer) { }
        field(3; Rate; Integer) { }
        field(4; "Cap Holder"; Integer) { Caption = 'Zeta Cap'; }
        field(5; Amount; Decimal) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50303 "NTP Ord A"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50304 "NTP Ex Long"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50305 "NTP Ex"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50306 "NTP ML XYZ"
{
    CaptionML = ENU = 'NTP ML', DEU = 'NTP Beleg';
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Amount XYZ"; Decimal) { CaptionML = ENU = 'Amount', DEU = 'Betrag'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50307 "NTP Class"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Cls Field"; Integer) { CaptionClass = '3,Zed Cls'; }
        field(3; "Cap Field"; Integer) { Caption = 'Zed Cap'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50310 "NTP Neighbors"
{
    Subtype = Test;

    local procedure Ret(Value: Text): Text
    var
        H: Record "NTP Holder";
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

    [Test]
    procedure Table_ReporterShape_NamePrefix()
    begin
        Check(Ret('NTP Trip Mock Document: No.=A'), 'Yes|[NTP Trip Mock Document Long: No.=A]||');
    end;

    [Test]
    procedure Table_Prefix_LowestId()
    begin
        Check(Ret('NTP Ord: No.=A'), 'Yes|[NTP Ord B: No.=A]||');
    end;

    [Test]
    procedure Table_Exact_BeforeLowerIdPrefix()
    begin
        Check(Ret('NTP Ex: No.=A'), 'Yes|[NTP Ex: No.=A]||');
    end;

    [Test]
    procedure Table_Empty_KeepsMain()
    begin
        Check(Ret(': No.=A'), NotFound(': No.=A', '-1'));
    end;

    [Test]
    procedure Table_UnknownNumber_NamesNumber()
    begin
        Check(Ret('50399: No.=A'), NotFound('50399: No.=A', '50399'));
    end;

    [Test]
    procedure Table_SignedNumber_KeepsMain()
    begin
        Check(Ret('-5: No.=A'), 'No|[]|The value "-5: No.=A" can''t be evaluated into type TableFilter.|Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure Table_CaptionOnly_NotFound()
    begin
        Check(Ret('NTP Beleg: No.=A'), NotFound('NTP Beleg: No.=A', '-1'));
    end;

    [Test]
    procedure Field_NamePrefix_LowestNumber()
    begin
        Check(Ret('NTP Ord B: Ra=1'), 'Yes|[NTP Ord B: Rate Two=1]||');
    end;

    [Test]
    procedure Field_CaptionPrefix()
    begin
        Check(Ret('NTP Ord B: Zeta C=1'), 'Yes|[NTP Ord B: Zeta Cap=1]||');
    end;

    [Test]
    procedure Field_Empty_KeepsMain()
    begin
        Check(Ret('NTP Ord B: =1'), 'No|[]|The value "NTP Ord B: =1" can''t be evaluated into type TableFilter. The supplied field number '''' cannot be found in the ''NTP Ord B'' table.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure Field_NumberNoField_KeepsMainRefusal()
    begin
        Check(Ret('NTP Ord B: 77=1'), 'refused on main and head');
    end;

    [Test]
    procedure Field_PrefixOfSystemField_KeepsMain()
    begin
        Check(Ret('NTP Ord B: SystemI=1'), 'No|[]|The value "NTP Ord B: SystemI=1" can''t be evaluated into type TableFilter. The supplied field number ''SystemI'' cannot be found in the ''NTP Ord B'' table.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure Field_CaptionPrefixAboveCaptionClass_KeepsMain()
    begin
        Check(Ret('NTP Class: Zed=1'), 'No|[]|The value "NTP Class: Zed=1" can''t be evaluated into type TableFilter. The supplied field number ''Zed'' cannot be found in the ''NTP Class'' table.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure Decimal_OneDigit_Kept()
    begin
        Check(Ret('NTP Ord B: Amount=5'), 'Yes|[NTP Ord B: Amount=5]||');
    end;

    [Test]
    procedure Decimal_TwoDigits_KeepsMainRefusal()
    begin
        Check(Ret('NTP Ord B: Amount=55'), 'refused on main and head');
    end;

    [Test]
    procedure CaptionMLTable_FieldNotFound_NamesEnuCaption()
    begin
        Check(Ret('NTP ML XYZ: Nope=1'), 'No|[]|The value "NTP ML XYZ: Nope=1" can''t be evaluated into type TableFilter. The supplied field number ''Nope'' cannot be found in the ''NTP ML'' table.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure German_UnknownName()
    var
        Old: Integer;
        Got: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Ret('NTP Nope: No.=A');
        GlobalLanguage(Old);
        Check(Got, 'Nein|[]|Der Wert "NTP Nope: No.=A" kann nicht ausgewertet werden in den Typ TableFilter. \      Das Metadatenobjekt Table -1 wurde nicht gefunden.\      Die Anwendung ist möglicherweise nicht mit dem aktuellen Compiler kompatibel. Bitte heben Sie die Veröffentlichung der Anwendung, die das Anwendungsobjekt Table -1 enthält, auf, und veröffentlichen Sie sie erneut. \      Oder führen Sie ein technisches Upgrade der Anwendungsdatenbank mit gesetztem „Force“-Flag aus.\    |Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure German_UnknownNumber_KeepsMain()
    var
        Old: Integer;
        Got: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Ret('50399: No.=A');
        GlobalLanguage(Old);
        Check(Got, 'Nein|[]|The value "50399: No.=A" can''t be evaluated into type TableFilter.|Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure German_FieldNotFound_DeuCaption()
    var
        Old: Integer;
        Got: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Ret('NTP ML XYZ: Nope=1');
        GlobalLanguage(Old);
        Check(Got, 'Nein|[]|Der Wert "NTP ML XYZ: Nope=1" kann nicht ausgewertet werden in den Typ TableFilter. Die angegebene Feldnummer ''Nope'' kann in der Tabelle ''NTP Beleg'' nicht gefunden werden.|Evaluate:FieldNotFound');
    end;

    [Test]
    procedure German_FieldCaptionML_Stored()
    var
        Old: Integer;
        Got: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Ret('NTP ML XYZ: Betrag=5');
        GlobalLanguage(Old);
        Check(Got, 'Ja|[NTP ML XYZ: Betrag=5]||');
    end;
}
