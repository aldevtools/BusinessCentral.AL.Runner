codeunit 77420 "NB EBO Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Tab(): Text
    var
        T: Text[1];
    begin
        T[1] := 9;
        exit(T);
    end;

    local procedure NulText(): Text
    var
        C: Char;
        T: Text;
    begin
        C := 0;
        T += C;
        exit(T);
    end;

    [Test]
    procedure SpaceCap_ThenEmptyMember()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.SpaceThenEmpty := 2;
        Ok := Evaluate(Row.SpaceThenEmpty, '');
        Ord := Row.SpaceThenEmpty;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
    end;

    [Test]
    procedure Kept_TwoApart_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.TwoApart := 0;
        Ok := Evaluate(Row.TwoApart, '');
        Ord := Row.TwoApart;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|0');
    end;

    [Test]
    procedure Kept_NamedEmptyCap_Middle()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedEmptyCapMid := 2;
        Ok := Evaluate(Row.NamedEmptyCapMid, '');
        Ord := Row.NamedEmptyCapMid;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure Kept_TwoNamedEmptyCaps()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.TwoNamedEmptyCaps := 2;
        Ok := Evaluate(Row.TwoNamedEmptyCaps, '');
        Ord := Row.TwoNamedEmptyCaps;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure Kept_NamedSpaceCap_Last()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedSpaceCapLast := 0;
        Ok := Evaluate(Row.NamedSpaceCapLast, '');
        Ord := Row.NamedSpaceCapLast;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|2');
    end;

    [Test]
    procedure Kept_PinnedBlankMember_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pinned := 2;
        Ok := Evaluate(Row.Pinned, '');
        Ord := Row.Pinned;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        Row.Pinned := 2;
        Ok := Evaluate(Row.Pinned, ' ');
        Ord := Row.Pinned;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        Row.Pinned := 2;
        Ok := Evaluate(Row.Pinned, '  ');
        Ord := Row.Pinned;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        Row.Pinned := 2;
        Ok := Evaluate(Row.Pinned, Tab());
        Ord := Row.Pinned;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
    end;

    [Test]
    procedure Kept_PinnedBlankMember_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(14);
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'true');
        Check(Format(Evaluate(FldRef, NulText()), 0, 9), 'true');
    end;

    [Test]
    procedure Kept_Pair_MemberOrdinalAndName()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '1');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, 'green');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
    end;

    [Test]
    procedure Kept_EnumVariable_SpaceBeforeEmpty()
    var
        E: Enum "NB EBO Space Empty";
        Ok: Boolean;
    begin
        E := E::Beta;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
    end;

    [Test]
    procedure Kept_EnumVariable_Three()
    var
        E: Enum "NB EBO Three";
        Ok: Boolean;
    begin
        E := E::Beta;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
    end;

    [Test]
    procedure Kept_EnumVariable_OrdinalsDescend()
    var
        E: Enum "NB EBO Rev";
        Ok: Boolean;
    begin
        E := E::Beta;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|7');
        E := E::Beta;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|7');
        E := E::Beta;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|7');
        E := E::Beta;
        Ok := Evaluate(E, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|7');
    end;

    [Test]
    procedure Kept_EnumVariable_ExtensionValue()
    var
        E: Enum "NB EBO Ext";
        Ok: Boolean;
    begin
        E := E::Beta;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|77410');
        E := E::Beta;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|77410');
        E := E::Beta;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|77410');
        E := E::Beta;
        Ok := Evaluate(E, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|77410');
    end;

    [Test]
    procedure Kept_EnumField_ExtensionValueEmptyCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.EExt := Row.EExt::Beta;
        Ok := Evaluate(Row.EExt, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EExt.AsInteger()), 'true|77410');
        Row.EExt := Row.EExt::Beta;
        Ok := Evaluate(Row.EExt, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EExt.AsInteger()), 'true|77410');
        Row.EExt := Row.EExt::Beta;
        Ok := Evaluate(Row.EExt, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EExt.AsInteger()), 'true|77410');
        Row.EExt := Row.EExt::Beta;
        Ok := Evaluate(Row.EExt, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EExt.AsInteger()), 'true|77410');
    end;

    [Test]
    procedure Kept_EnumVariable_FirstMember_Statement_1034()
    var
        E: Enum "NB EBO First Space";
    begin
        GlobalLanguage(1034);
        E := E::First;
        Evaluate(E, '');
        GlobalLanguage(1033);
        Check(Format(E.AsInteger()), '0');
    end;

    [Test]
    procedure Reporter_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Reporter := 5;
        Ok := Evaluate(Row.Reporter, '');
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.Reporter := 5;
        Ok := Evaluate(Row.Reporter, ' ');
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.Reporter := 5;
        Ok := Evaluate(Row.Reporter, '  ');
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.Reporter := 5;
        Ok := Evaluate(Row.Reporter, Tab());
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        asserterror Evaluate(Row.Reporter, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: First one,Second one,Third one,,,Skip it');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure NamedEmptyCap_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedEmptyCap := 2;
        Ok := Evaluate(Row.NamedEmptyCap, '');
        Ord := Row.NamedEmptyCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.NamedEmptyCap := 2;
        Ok := Evaluate(Row.NamedEmptyCap, ' ');
        Ord := Row.NamedEmptyCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.NamedEmptyCap := 2;
        Ok := Evaluate(Row.NamedEmptyCap, '  ');
        Ord := Row.NamedEmptyCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.NamedEmptyCap := 2;
        Ok := Evaluate(Row.NamedEmptyCap, Tab());
        Ord := Row.NamedEmptyCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        asserterror Evaluate(Row.NamedEmptyCap, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: None,A cap,B cap');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure NamedSpaceCap_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedSpaceCap := 2;
        Ok := Evaluate(Row.NamedSpaceCap, '');
        Ord := Row.NamedSpaceCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
        Row.NamedSpaceCap := 2;
        Ok := Evaluate(Row.NamedSpaceCap, ' ');
        Ord := Row.NamedSpaceCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
        Row.NamedSpaceCap := 2;
        Ok := Evaluate(Row.NamedSpaceCap, '  ');
        Ord := Row.NamedSpaceCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
        Row.NamedSpaceCap := 2;
        Ok := Evaluate(Row.NamedSpaceCap, Tab());
        Ord := Row.NamedSpaceCap;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
    end;

    [Test]
    procedure EnumField_Last()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.ELast := Row.ELast::Beta;
        Ok := Evaluate(Row.ELast, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ELast.AsInteger()), 'true|10');
        Row.ELast := Row.ELast::Beta;
        Ok := Evaluate(Row.ELast, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ELast.AsInteger()), 'true|10');
        Row.ELast := Row.ELast::Beta;
        Ok := Evaluate(Row.ELast, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ELast.AsInteger()), 'true|10');
        Row.ELast := Row.ELast::Beta;
        Ok := Evaluate(Row.ELast, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ELast.AsInteger()), 'true|10');
    end;

    [Test]
    procedure EnumVariable_TwoBlank()
    var
        E: Enum "NB EBO Two";
        Ok: Boolean;
    begin
        E := E::Beta;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
        E := E::Beta;
        Ok := Evaluate(E, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|1');
    end;

    [Test]
    procedure EnumVariable_FirstMember_1034()
    var
        E: Enum "NB EBO First Space";
        Ok: Boolean;
    begin
        GlobalLanguage(1034);
        E := E::First;
        Ok := Evaluate(E, '');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|0');
        E := E::First;
        Ok := Evaluate(E, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|0');
        E := E::First;
        Ok := Evaluate(E, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure MixNoneEmpty_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixNoneEmpty := 2;
        Ok := Evaluate(Row.MixNoneEmpty, '');
        Ord := Row.MixNoneEmpty;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixNoneEmpty := 2;
        Ok := Evaluate(Row.MixNoneEmpty, ' ');
        Ord := Row.MixNoneEmpty;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixNoneEmpty := 2;
        Ok := Evaluate(Row.MixNoneEmpty, '  ');
        Ord := Row.MixNoneEmpty;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixNoneEmpty := 2;
        Ok := Evaluate(Row.MixNoneEmpty, Tab());
        Ord := Row.MixNoneEmpty;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        asserterror Evaluate(Row.MixNoneEmpty, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: None,Blank1,B cap');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure MixEmptyNone_PlainCaption()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixEmptyNone := 2;
        Ok := Evaluate(Row.MixEmptyNone, '');
        Ord := Row.MixEmptyNone;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixEmptyNone := 2;
        Ok := Evaluate(Row.MixEmptyNone, ' ');
        Ord := Row.MixEmptyNone;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixEmptyNone := 2;
        Ok := Evaluate(Row.MixEmptyNone, '  ');
        Ord := Row.MixEmptyNone;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        Row.MixEmptyNone := 2;
        Ok := Evaluate(Row.MixEmptyNone, Tab());
        Ord := Row.MixEmptyNone;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
        asserterror Evaluate(Row.MixEmptyNone, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: ,None,B cap');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure Reporter_CaptionML()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.ReporterML := 5;
        Ok := Evaluate(Row.ReporterML, '');
        Ord := Row.ReporterML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.ReporterML := 5;
        Ok := Evaluate(Row.ReporterML, ' ');
        Ord := Row.ReporterML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.ReporterML := 5;
        Ok := Evaluate(Row.ReporterML, '  ');
        Ord := Row.ReporterML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        Row.ReporterML := 5;
        Ok := Evaluate(Row.ReporterML, Tab());
        Ord := Row.ReporterML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|5');
        asserterror Evaluate(Row.ReporterML, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: First one,Second one,Third one,,,Skip it');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure Reporter_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(2);
        FldRef.Value := 5;
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'false');
        Ord := FldRef.Value;
        Check(Format(Ord), '5');
        FldRef.Value := 5;
        Check(Format(Evaluate(FldRef, ' '), 0, 9), 'false');
        Ord := FldRef.Value;
        Check(Format(Ord), '5');
        FldRef.Value := 5;
        Check(Format(Evaluate(FldRef, '  '), 0, 9), 'false');
        Ord := FldRef.Value;
        Check(Format(Ord), '5');
        FldRef.Value := 5;
        Check(Format(Evaluate(FldRef, Tab()), 0, 9), 'false');
        Ord := FldRef.Value;
        Check(Format(Ord), '5');
    end;

    [Test]
    procedure Pair_NumbersPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '2');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|2');
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '+2');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|2');
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '3');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|3');
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '99');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|99');
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '2147483647');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|2147483647');
        Row.Pair := 1;
        Ok := Evaluate(Row.Pair, '-1');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|1');
        Row.Pair := 1;
        Ok := Evaluate(Row.Pair, '2147483648');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|1');
        asserterror Evaluate(Row.Pair, '-1');
        Check(GetLastErrorText(), '''-1'' is not an option. The existing options are: Red,Green');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure Trio_NumbersPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Trio := 0;
        Ok := Evaluate(Row.Trio, '3');
        Ord := Row.Trio;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|3');
        Row.Trio := 0;
        Ok := Evaluate(Row.Trio, '99');
        Ord := Row.Trio;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|99');
        Row.Trio := 1;
        Ok := Evaluate(Row.Trio, '-1');
        Ord := Row.Trio;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|1');
        asserterror Evaluate(Row.Trio, '-1');
        Check(GetLastErrorText(), '''-1'' is not an option. The existing options are: Red,Green,Blue');
        Check(GetLastErrorCode(), 'InvalidOptionString');
    end;

    [Test]
    procedure EnumField_SpaceMid()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.EMid := Row.EMid::Beta;
        Ok := Evaluate(Row.EMid, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EMid.AsInteger()), 'true|1');
        Row.EMid := Row.EMid::Beta;
        Ok := Evaluate(Row.EMid, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EMid.AsInteger()), 'true|1');
        Row.EMid := Row.EMid::Beta;
        Ok := Evaluate(Row.EMid, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EMid.AsInteger()), 'true|1');
        Row.EMid := Row.EMid::Beta;
        Ok := Evaluate(Row.EMid, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EMid.AsInteger()), 'true|1');
    end;

    [Test]
    procedure EnumField_TwoBlank()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.ETwo := Row.ETwo::Beta;
        Ok := Evaluate(Row.ETwo, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ETwo.AsInteger()), 'true|1');
        Row.ETwo := Row.ETwo::Beta;
        Ok := Evaluate(Row.ETwo, ' ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ETwo.AsInteger()), 'true|1');
        Row.ETwo := Row.ETwo::Beta;
        Ok := Evaluate(Row.ETwo, '  ');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ETwo.AsInteger()), 'true|1');
        Row.ETwo := Row.ETwo::Beta;
        Ok := Evaluate(Row.ETwo, Tab());
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ETwo.AsInteger()), 'true|1');
    end;

    [Test]
    procedure Option_FirstMember_1034()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        GlobalLanguage(1034);
        Row.NoneFirst := 2;
        Ok := Evaluate(Row.NoneFirst, '');
        Ord := Row.NoneFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        Row.NoneFirst := 2;
        Ok := Evaluate(Row.NoneFirst, ' ');
        Ord := Row.NoneFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        Row.NoneFirst := 2;
        Ok := Evaluate(Row.NoneFirst, '  ');
        Ord := Row.NoneFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_FirstMember_Format9()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NoneFirst := 2;
        Ok := Evaluate(Row.NoneFirst, ' ', 9);
        Ord := Row.NoneFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
    end;

    [Test]
    procedure EnumVariable_FirstMember_Format9()
    var
        E: Enum "NB EBO First Space";
        Ok: Boolean;
    begin
        E := E::First;
        Ok := Evaluate(E, ' ', 9);
        Check(Format(Ok, 0, 9) + '|' + Format(E.AsInteger()), 'true|0');
    end;

    [Test]
    procedure Mix_EmptyNone_OtherOrder()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixEmptyNoneRev := 2;
        Ok := Evaluate(Row.MixEmptyNoneRev, '');
        Ord := Row.MixEmptyNoneRev;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure Mix_NoNames()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixNoNames := 2;
        Ok := Evaluate(Row.MixNoNames, '');
        Ord := Row.MixNoNames;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure Mix_ThreeKinds()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixThree := 2;
        Ok := Evaluate(Row.MixThree, '');
        Ord := Row.MixThree;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure Mix_WithANamedMember()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixNamed := 2;
        Ok := Evaluate(Row.MixNamed, '');
        Ord := Row.MixNamed;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
    end;

    [Test]
    procedure NamedEmptyCap_CaptionML()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedEmptyCapML := 2;
        Ok := Evaluate(Row.NamedEmptyCapML, '');
        Ord := Row.NamedEmptyCapML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'false|2');
    end;

    [Test]
    procedure NamedSpaceCap_CaptionML()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedSpaceCapML := 2;
        Ok := Evaluate(Row.NamedSpaceCapML, '');
        Ord := Row.NamedSpaceCapML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|1');
    end;

    [Test]
    procedure NamedEmptyCap_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(10);
        FldRef.Value := 2;
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'false');
        Ord := FldRef.Value;
        Check(Format(Ord), '2');
    end;

    [Test]
    procedure NamedSpaceCap_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(11);
        FldRef.Value := 2;
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'true');
        Ord := FldRef.Value;
        Check(Format(Ord), '1');
    end;

    [Test]
    procedure Reporter_ByFieldRef_Statement()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(2);
        asserterror Evaluate(FldRef, '');
        Check(GetLastErrorText(), ''''' is not an option. The existing options are: First one,Second one,Third one,,,Skip it');
    end;

    [Test]
    procedure Solo_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Solo := 0;
        Ok := Evaluate(Row.Solo, '99');
        Ord := Row.Solo;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|99');
    end;

    [Test]
    procedure Quad_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Quad := 0;
        Ok := Evaluate(Row.Quad, '99');
        Ord := Row.Quad;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|99');
    end;

    [Test]
    procedure Coded_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Coded := 0;
        Ok := Evaluate(Row.Coded, '99');
        Ord := Row.Coded;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|99');
    end;

    [Test]
    procedure Pair_OtherNumber()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '7');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|7');
    end;

    [Test]
    procedure NumberNames_NameBeforeOrdinal()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NumberNames := 0;
        Ok := Evaluate(Row.NumberNames, '1');
        Ord := Row.NumberNames;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
    end;

    [Test]
    procedure Twelve_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Twelve := 0;
        Ok := Evaluate(Row.Twelve, '12');
        Ord := Row.Twelve;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|12');
    end;

    [Test]
    procedure BlankFirst_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.BlankFirst := 0;
        Ok := Evaluate(Row.BlankFirst, '3');
        Ord := Row.BlankFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|3');
    end;
}
