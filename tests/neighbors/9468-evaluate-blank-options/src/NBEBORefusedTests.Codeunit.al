codeunit 77421 "NB EBO Refused Tests"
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
    procedure Refused_MixEmptyNone_OtherOrder()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixEmptyNoneRev := 2;
        Ok := Evaluate(Row.MixEmptyNoneRev, '');
        Ord := Row.MixEmptyNoneRev;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_MixNoNames()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixNoNames := 2;
        Ok := Evaluate(Row.MixNoNames, '');
        Ord := Row.MixNoNames;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_MixThreeKinds()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixThree := 2;
        Ok := Evaluate(Row.MixThree, '');
        Ord := Row.MixThree;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_MixWithANamedMember()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.MixNamed := 2;
        Ok := Evaluate(Row.MixNamed, '');
        Ord := Row.MixNamed;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Reporter_Format9()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Reporter := 2;
        Ok := Evaluate(Row.Reporter, '', 9);
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Reporter_1034()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        GlobalLanguage(1034);
        Row.Reporter := 2;
        Ok := Evaluate(Row.Reporter, '');
        Ord := Row.Reporter;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Refused_Reporter_Statement_Space()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Evaluate(Row.Reporter, ' ');
    end;

    [Test]
    procedure Refused_NamedEmptyCap_CaptionML()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedEmptyCapML := 2;
        Ok := Evaluate(Row.NamedEmptyCapML, '');
        Ord := Row.NamedEmptyCapML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_NamedSpaceCap_CaptionML()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NamedSpaceCapML := 2;
        Ok := Evaluate(Row.NamedSpaceCapML, '');
        Ord := Row.NamedSpaceCapML;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_NamedEmptyCap_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(10);
        FldRef.Value := 2;
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'refused');
        Ord := FldRef.Value;
        Check(Format(Ord), '2');
    end;

    [Test]
    procedure Refused_NamedSpaceCap_ByFieldRef()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(11);
        FldRef.Value := 2;
        Check(Format(Evaluate(FldRef, ''), 0, 9), 'refused');
        Ord := FldRef.Value;
        Check(Format(Ord), '2');
    end;

    [Test]
    procedure Refused_Reporter_ByFieldRef_Statement()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(2);
        Evaluate(FldRef, '');
    end;

    [Test]
    procedure Refused_Reporter_ByFieldRef_Nul()
    var
        Row: Record "NB EBO Row" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        Ord: Integer;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(2);
        FldRef.Value := 5;
        Check(Format(Evaluate(FldRef, NulText()), 0, 9), 'refused');
        Ord := FldRef.Value;
        Check(Format(Ord), '5');
    end;

    [Test]
    procedure Refused_Solo_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Solo := 0;
        Ok := Evaluate(Row.Solo, '99');
        Ord := Row.Solo;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Quad_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Quad := 0;
        Ok := Evaluate(Row.Quad, '99');
        Ord := Row.Quad;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Coded_NumberPastTheMembers()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Coded := 0;
        Ok := Evaluate(Row.Coded, '99');
        Ord := Row.Coded;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Pair_OtherNumber()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '7');
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_Pair_Format9()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.Pair := 0;
        Ok := Evaluate(Row.Pair, '99', 9);
        Ord := Row.Pair;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'refused');
    end;

    [Test]
    procedure Refused_EnumField_ERev()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.ERev := Row.ERev::Beta;
        Ok := Evaluate(Row.ERev, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ERev.AsInteger()), 'refused');
    end;

    [Test]
    procedure Refused_EnumField_ESpaceEmpty()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.ESpaceEmpty := Row.ESpaceEmpty::Beta;
        Ok := Evaluate(Row.ESpaceEmpty, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.ESpaceEmpty.AsInteger()), 'refused');
    end;

    [Test]
    procedure Refused_EnumField_EThree()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.EThree := Row.EThree::Beta;
        Ok := Evaluate(Row.EThree, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EThree.AsInteger()), 'refused');
    end;

    [Test]
    procedure Refused_EnumField_EExtSpace()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
    begin
        Row.EExtSpace := Row.EExtSpace::Beta;
        Ok := Evaluate(Row.EExtSpace, '');
        Check(Format(Ok, 0, 9) + '|' + Format(Row.EExtSpace.AsInteger()), 'refused');
    end;

    [Test]
    procedure Refused_Option_FirstMember_Format9_Empty()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        Row.NoneFirst := 2;
        Ok := Evaluate(Row.NoneFirst, '', 9);
        Ord := Row.NoneFirst;
        Check(Format(Ok, 0, 9) + '|' + Format(Ord), 'true|0');
    end;

    [Test]
    procedure Refused_Option_FirstMember_1034_Statement()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        GlobalLanguage(1034);
        Evaluate(Row.NoneFirst, ' ');
    end;

    [Test]
    procedure Refused_Option_NamedMid_1034()
    var
        Row: Record "NB EBO Row" temporary;
        Ok: Boolean;
        Ord: Integer;
    begin
        GlobalLanguage(1034);
        Ok := Evaluate(Row.NamedSpaceCap, ' ');
    end;

    [Test]
    procedure Refused_EnumVariable_Mid_Format9()
    var
        E: Enum "NB EBO Mid";
        Ok: Boolean;
    begin
        Ok := Evaluate(E, ' ', 9);
    end;
}
