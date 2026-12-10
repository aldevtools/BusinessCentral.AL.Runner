// Same-app enum extensions (probe 10263). Apart from NB EX Tests so that its passes keep their own flags.
codeunit 50672 "NB EX SameApp Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Want: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Want then
            Error('got %1, want %2', Actual, Want);
    end;

    [Test]
    procedure SA_Dutch_Base_EnumUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::Draft), 'Concept SA NL');
    end;

    [Test]
    procedure SA_Dutch_Base_NoUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::Plain), 'Plain SA EN');
    end;

    [Test]
    procedure SA_Dutch_Ext_ExtUnitOnly()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::Extra), 'Extra SA EN');
    end;

    [Test]
    procedure SA_Belgian_Ext_ExtUnitOnly()
    begin
        GlobalLanguage(2067);
        Check(Format(Enum::"NB EX SA"::Extra), 'Extra SA EN');
    end;

    [Test]
    procedure SA_Dutch_Ext_MergedUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::Merged), 'Merged SA EnumNL');
    end;

    [Test]
    procedure SA_Belgian_Ext_MergedUnit()
    begin
        GlobalLanguage(2067);
        Check(Format(Enum::"NB EX SA"::Merged), 'Merged SA EnumNL');
    end;

    [Test]
    procedure SA_Dutch_Ext_NoUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::ExtPlain), 'ExtPlain SA EN');
    end;

    [Test]
    procedure SA_Dutch_Ext_BothUnits()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SA"::Both), 'Both SA EnumNL');
    end;

    [Test]
    procedure SA_English_Ext_MergedUnit()
    begin
        GlobalLanguage(1033);
        Check(Format(Enum::"NB EX SA"::Merged), 'Merged SA EN');
    end;

    [Test]
    procedure SB_Dutch_Ext_ExtUnit_NoEnumUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SB"::Extra), 'Extra SB EN');
    end;

    [Test]
    procedure SC_Dutch_Ext_MergedUnit_BaseNoCaption()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SC"::Merged), 'Merged SC EnumNL');
    end;

    [Test]
    procedure SC_Dutch_Ext_ExtUnit_BaseNoCaption()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SC"::Extra), 'Extra SC EN');
    end;

    [Test]
    procedure SD_Dutch_Base_CaptionNoUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SD"::Draft), 'Draft SD EN');
    end;

    [Test]
    procedure SD_Dutch_Ext_ExtUnit()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SD"::Extra), 'Extra SD EN');
    end;

    [Test]
    procedure SD_Belgian_Ext_ExtUnit()
    begin
        GlobalLanguage(2067);
        Check(Format(Enum::"NB EX SD"::Extra), 'Extra SD EN');
    end;

    [Test]
    procedure SE_Dutch_Base_TwoSameAppExts()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SE"::Draft), 'Draft SE NL');
    end;

    [Test]
    procedure SE_Dutch_FirstExt_TwoSameAppExts()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SE"::One), 'One SE EnumNL');
    end;

    [Test]
    procedure SE_Dutch_SecondExt_TwoSameAppExts()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX SE"::Two), 'Two SE EnumNL');
    end;

    [Test]
    procedure M_Dutch_Base_SameAndSecondApp()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX M"::Draft), 'Draft M NL');
    end;

    [Test]
    procedure M_Dutch_SameAppExt_SameAndSecondApp()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX M"::Own), 'Own M EnumNL');
    end;

    [Test]
    procedure M_Dutch_SecondAppExt_SameAndSecondApp()
    begin
        GlobalLanguage(1043);
        Check(Format(Enum::"NB EX M"::MMain), 'MMain NL');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_BaseTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Concept SA NL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 0');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_BaseSource()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Draft SA EN');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_IgnoredExtTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Extra SA ExtNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SA_Belgian_Evaluate_IgnoredExtTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(2067);
        Ok := Evaluate(V, 'Extra SA ExtNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_ExtSource_UnitIgnored()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Extra SA EN');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 10');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_ExtName()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Extra');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 10');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_MergedTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Merged SA EnumNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 11');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_MergedSource()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Merged SA EN');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_BothExtTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Both SA ExtNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_BothEnumTarget()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Both SA EnumNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 13');
    end;

    [Test]
    procedure SA_Dutch_Evaluate_ExtOrdinal()
    var
        V: Enum "NB EX SA";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, '11');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 11');
    end;

    [Test]
    procedure SD_Dutch_Evaluate_ExtTarget()
    var
        V: Enum "NB EX SD";
        Ok: Boolean;
    begin
        V := V::Ready;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Extra SD ExtNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'false 1');
    end;

    [Test]
    procedure SD_Dutch_Evaluate_ExtSource()
    var
        V: Enum "NB EX SD";
        Ok: Boolean;
    begin
        V := V::Ready;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Extra SD EN');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 10');
    end;

    [Test]
    procedure SE_Dutch_Evaluate_SecondExtTarget()
    var
        V: Enum "NB EX SE";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Two SE EnumNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 20');
    end;

    [Test]
    procedure M_Dutch_Evaluate_SameAppExtTarget()
    var
        V: Enum "NB EX M";
        Ok: Boolean;
    begin
        V := V::Plain;
        GlobalLanguage(1043);
        Ok := Evaluate(V, 'Own M EnumNL');
        Check(Format(Ok, 0, 9) + ' ' + Format(V.AsInteger()), 'true 10');
    end;
}
