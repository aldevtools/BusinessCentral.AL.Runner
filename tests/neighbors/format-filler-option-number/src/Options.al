table 50000 "NF Opt"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; FC; Option) { OptionMembers = Normal,FlowField,FlowFilter; }
        field(3; Cap; Option) { OptionMembers = Normal,FlowField,FlowFilter; OptionCaption = 'One,Two,Three'; }
        field(4; Act; Option) { OptionMembers = OK,Cancel,LookupOK,LookupCancel,Yes,No,RunObject,RunSystem; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50000 "NF Option Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('[%1], expected [%2]', Actual, Expected);
    end;

    local procedure Both(V: Variant): Text
    begin
        exit(Format(V, 0, 2) + '|' + Format(V, 0, 9));
    end;

    local procedure ByValue(P: FieldClass): Text
    begin
        exit(Format(P, 0, 2) + '|' + Format(P, 0, 9));
    end;

    local procedure Give(): FieldClass
    begin
        exit(FieldClass::FlowFilter);
    end;

    [Test]
    procedure UserField_IsTheNumber()
    var
        R: Record "NF Opt";
    begin
        R.FC := R.FC::FlowField;
        Check(Format(R.FC, 0, 2) + '|' + Format(R.FC, 0, 9), '1|1');
        Check(Format(R.FC), 'FlowField');
    end;

    [Test]
    procedure UserFieldCaptioned_IsTheNumber()
    var
        R: Record "NF Opt";
    begin
        R.Cap := R.Cap::FlowField;
        Check(Format(R.Cap, 0, 2) + '|' + Format(R.Cap, 0, 9), '1|1');
    end;

    [Test]
    procedure UserLocalVariantFieldRef_IsTheNumber()
    var
        R: Record "NF Opt";
        L: Option Normal,FlowField,FlowFilter;
        RR: RecordRef;
        V: Variant;
    begin
        L := L::FlowFilter;
        Check(Format(L, 0, 2), '2');
        V := L;
        Check(Both(V), '2|2');
        R.FC := R.FC::FlowField;
        V := R.FC;
        Check(Both(V), '1|1');
        RR.GetTable(R);
        Check(Format(RR.Field(2).Value, 0, 2), '1');
    end;

    [Test]
    procedure PlatformVariableAndLiteral_IsTheName()
    var
        F: FieldClass;
    begin
        F := FieldClass::FlowField;
        Check(Format(F, 0, 2) + '|' + Format(F, 0, 9), 'FlowField|FlowField');
        Check(Format(FieldClass::FlowFilter, 0, 2), 'FlowFilter');
        Check(ByValue(F), 'FlowField|FlowField');
        Check(ByValue(FieldClass::Normal), 'Normal|Normal');
        Check(Format(Give(), 0, 9), 'FlowFilter');
    end;

    [Test]
    procedure PlatformInVariant_IsTheName()
    var
        F: FieldClass;
        V: Variant;
    begin
        F := FieldClass::FlowField;
        V := F;
        Check(Both(V), 'FlowField|FlowField');
        Check(Both(FieldClass::FlowFilter), 'FlowFilter|FlowFilter');
        Check(Both(Give()), 'FlowFilter|FlowFilter');
        F := V;
        Check(Format(F, 0, 2), 'FlowField');
    end;

    [Test]
    procedure PlatformFieldRefClass_IsTheName()
    var
        R: Record "NF Opt";
        RR: RecordRef;
        V: Variant;
    begin
        RR.GetTable(R);
        Check(Format(RR.Field(2).Class, 0, 2), 'Normal');
        V := RR.Field(2).Class;
        Check(Both(V), 'Normal|Normal');
    end;

    [Test]
    procedure PlatformArrayElement_IsTheName()
    var
        A: array[2] of FieldClass;
    begin
        A[2] := FieldClass::FlowField;
        Check(Format(A[2], 0, 2), 'FlowField');
    end;

    [Test]
    procedure PlatformStandardFormatString_IsTheName()
    var
        F: FieldClass;
    begin
        F := FieldClass::FlowField;
        Check(Format(F, 0, '<Standard Format,2>'), 'FlowField');
    end;

    [Test]
    procedure PlatformColumnInVariant_Shows()
    var
        Fld: Record Field;
        V: Variant;
    begin
        Fld.Get(Database::"NF Opt", 2);
        Check(Format(Fld.Class, 0, 2), '0');
        V := Fld.Class;
        Check(Format(V, 0, 2), '0');
    end;

    [Test]
    procedure UserActionMembers_KeepsMain()
    var
        R: Record "NF Opt";
    begin
        R.Act := R.Act::Cancel;
        Check(Format(R.Act, 0, 2), '1');
    end;

    [Test]
    procedure FillerAlone_OnUserOption_IsEmpty()
    var
        R: Record "NF Opt";
    begin
        R.FC := R.FC::FlowField;
        Check(Format(R.FC, 0, '<Filler Character,*>'), '');
    end;

    [Test]
    procedure FillerAlone_OnFieldClass_IsEmpty()
    var
        V: Variant;
    begin
        Check(Format(FieldClass::FlowField, 0, '<Filler Character,*>'), '');
        V := Give();
        Check(Format(V, 0, '<Filler Character,*>'), '');
    end;

    [Test]
    procedure PlatformElementCodes_Raise()
    var
        V: Variant;
        Result: Text;
    begin
        V := Give();
        asserterror Result := Format(V, 0, '<Number>');
        asserterror Result := Format(V, 0, '<Text,3>');
        asserterror Result := Format(V, 0, '<Sign>');
    end;

    [Test]
    procedure PlatformNumberInALength_Raises()
    var
        R: Record "NF Opt";
        RR: RecordRef;
        V: Variant;
        Result: Text;
    begin
        V := Give();
        asserterror Result := Format(FieldClass::FlowField, 10, '<Number>');
        asserterror Result := Format(V, 1, '<Number>');
        RR.GetTable(R);
        asserterror Result := Format(RR.Field(2).Class, 10, '<Number>');
        asserterror Result := Format(V, -10, '<Number>');
        asserterror Result := Format(V, 10, '<Number,3>');
        asserterror Result := Format(V, -1, '<Text>');
        R.FC := R.FC::FlowField;
        Check(Format(R.FC, 10, '<Number>'), '1         ');
    end;

    [Test]
    procedure PlatformInXmlElement_IsTheName()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('n', '', FieldClass::FlowField);
        Check(E.InnerText(), 'FlowField');
        E := XmlElement.Create('n');
        E.Add(Give());
        Check(E.InnerText(), 'FlowFilter');
    end;
}
