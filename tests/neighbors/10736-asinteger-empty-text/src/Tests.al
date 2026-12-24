codeunit 69100 "AS TPlain_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure TPlain_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.TPlain.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69101 "AS TPlain_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TPlain_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TPlain.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69102 "AS TPad_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure TPad_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.TPad.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69103 "AS TPad_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TPad_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TPad.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69104 "AS TPad_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure TPad_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.TPad.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69105 "AS TThousand_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure TThousand_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.TThousand.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69106 "AS TThousand_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TThousand_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TThousand.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69107 "AS TWord_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure TWord_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.TWord.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69108 "AS TWord_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TWord_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TWord.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69109 "AS TWord_AsTime"
{
    Subtype = Test;

    [Test]
    procedure TWord_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.TWord.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69110 "AS TDigitsWord_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TDigitsWord_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TDigitsWord.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69111 "AS TDots_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TDots_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TDots.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69112 "AS TBool_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure TBool_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.TBool.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69113 "AS TYes_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure TYes_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.TYes.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69114 "AS TYes_AsDate"
{
    Subtype = Test;

    [Test]
    procedure TYes_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.TYes.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69115 "AS TBig_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure TBig_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.TBig.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69116 "AS TBig_AsTime"
{
    Subtype = Test;

    [Test]
    procedure TBig_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.TBig.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69117 "AS TBig_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TBig_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TBig.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69118 "AS CNum_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure CNum_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.CNum.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69119 "AS CNum_AsTime"
{
    Subtype = Test;

    [Test]
    procedure CNum_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.CNum.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69120 "AS I0_AsTime"
{
    Subtype = Test;

    [Test]
    procedure I0_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.I0.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69121 "AS I0_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure I0_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.I0.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69122 "AS I0_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure I0_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.I0.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69123 "AS I0_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure I0_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.I0.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69124 "AS I5_AsTime"
{
    Subtype = Test;

    [Test]
    procedure I5_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.I5.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69125 "AS I5_AsDate"
{
    Subtype = Test;

    [Test]
    procedure I5_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.I5.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69126 "AS INeg_AsTime"
{
    Subtype = Test;

    [Test]
    procedure INeg_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.INeg.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69127 "AS IHuge_AsTime"
{
    Subtype = Test;

    [Test]
    procedure IHuge_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.IHuge.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69128 "AS L5_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure L5_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.L5.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69129 "AS L5_AsTime"
{
    Subtype = Test;

    [Test]
    procedure L5_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.L5.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69130 "AS L5_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure L5_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.L5.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69131 "AS L5_AsDate"
{
    Subtype = Test;

    [Test]
    procedure L5_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.L5.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69132 "AS D2_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure D2_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.D2.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69133 "AS D2_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure D2_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.D2.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69134 "AS D2_AsDate"
{
    Subtype = Test;

    [Test]
    procedure D2_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.D2.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69135 "AS D25_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure D25_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.D25.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69136 "AS D25_AsTime"
{
    Subtype = Test;

    [Test]
    procedure D25_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.D25.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69137 "AS D25_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure D25_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.D25.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69138 "AS DSmallNeg_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure DSmallNeg_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.DSmallNeg.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69139 "AS DSmallNeg_AsTime"
{
    Subtype = Test;

    [Test]
    procedure DSmallNeg_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.DSmallNeg.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69140 "AS BTrue_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure BTrue_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.BTrue.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69141 "AS BTrue_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure BTrue_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.BTrue.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69142 "AS BTrue_AsTime"
{
    Subtype = Test;

    [Test]
    procedure BTrue_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.BTrue.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69143 "AS BTrue_AsDate"
{
    Subtype = Test;

    [Test]
    procedure BTrue_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.BTrue.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69144 "AS BTrue_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure BTrue_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.BTrue.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69145 "AS DateBlank_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure DateBlank_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.DateBlank.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69146 "AS DateBlank_AsTime"
{
    Subtype = Test;

    [Test]
    procedure DateBlank_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.DateBlank.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69147 "AS DateBlank_AsDate"
{
    Subtype = Test;

    [Test]
    procedure DateBlank_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.DateBlank.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69148 "AS DateBlank_AsDateTime"
{
    Subtype = Test;

    [Test]
    procedure DateBlank_AsDateTime()
    var
        V: TestPage "AS Vars";
        Result: DateTime;
    begin
        V.OpenView();
        Result := V.DateBlank.AsDateTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69149 "AS DateSet_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure DateSet_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.DateSet.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69150 "AS DateSet_AsTime"
{
    Subtype = Test;

    [Test]
    procedure DateSet_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.DateSet.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69151 "AS DateSet_AsDate"
{
    Subtype = Test;

    [Test]
    procedure DateSet_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.DateSet.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69152 "AS DateSet_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure DateSet_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.DateSet.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69153 "AS DateSet_AsDateTime"
{
    Subtype = Test;

    [Test]
    procedure DateSet_AsDateTime()
    var
        V: TestPage "AS Vars";
        Result: DateTime;
    begin
        V.OpenView();
        Result := V.DateSet.AsDateTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69154 "AS TimeSet_AsDate"
{
    Subtype = Test;

    [Test]
    procedure TimeSet_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.TimeSet.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69155 "AS TimeSet_AsTime"
{
    Subtype = Test;

    [Test]
    procedure TimeSet_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.TimeSet.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69156 "AS TimeSet_AsDateTime"
{
    Subtype = Test;

    [Test]
    procedure TimeSet_AsDateTime()
    var
        V: TestPage "AS Vars";
        Result: DateTime;
    begin
        V.OpenView();
        Result := V.TimeSet.AsDateTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69157 "AS TimeSet_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure TimeSet_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.TimeSet.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69158 "AS DtSet_AsDate"
{
    Subtype = Test;

    [Test]
    procedure DtSet_AsDate()
    var
        V: TestPage "AS Vars";
        Result: Date;
    begin
        V.OpenView();
        Result := V.DtSet.AsDate();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69159 "AS DtSet_AsTime"
{
    Subtype = Test;

    [Test]
    procedure DtSet_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.DtSet.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69160 "AS DtSet_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure DtSet_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.DtSet.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69161 "AS Dur_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure Dur_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.Dur.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69162 "AS Dur_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure Dur_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.Dur.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69163 "AS Dur_AsDateTime"
{
    Subtype = Test;

    [Test]
    procedure Dur_AsDateTime()
    var
        V: TestPage "AS Vars";
        Result: DateTime;
    begin
        V.OpenView();
        Result := V.Dur.AsDateTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69164 "AS Gu_AsDecimal"
{
    Subtype = Test;

    [Test]
    procedure Gu_AsDecimal()
    var
        V: TestPage "AS Vars";
        Result: Decimal;
    begin
        V.OpenView();
        Result := V.Gu.AsDecimal();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69165 "AS Gu_AsTime"
{
    Subtype = Test;

    [Test]
    procedure Gu_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.Gu.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69166 "AS Ch_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure Ch_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.Ch.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69167 "AS Ch_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure Ch_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.Ch.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69168 "AS Ch_AsTime"
{
    Subtype = Test;

    [Test]
    procedure Ch_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.Ch.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69169 "AS By_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure By_AsInteger()
    var
        V: TestPage "AS Vars";
        Result: Integer;
    begin
        V.OpenView();
        Result := V.By.AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69170 "AS By_AsBoolean"
{
    Subtype = Test;

    [Test]
    procedure By_AsBoolean()
    var
        V: TestPage "AS Vars";
        Result: Boolean;
    begin
        V.OpenView();
        Result := V.By.AsBoolean();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69171 "AS By_AsTime"
{
    Subtype = Test;

    [Test]
    procedure By_AsTime()
    var
        V: TestPage "AS Vars";
        Result: Time;
    begin
        V.OpenView();
        Result := V.By.AsTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69172 "AS EmptyList_AsDateTime"
{
    Subtype = Test;

    [Test]
    procedure EmptyList_AsDateTime()
    var
        L: TestPage "AS List";
        Result: DateTime;
    begin
        L.OpenView();
        Result := L."No.".AsDateTime();
        Error('value %1', Format(Result, 0, 9));
    end;
}

codeunit 69173 "AS EmptyList_AsInteger"
{
    Subtype = Test;

    [Test]
    procedure EmptyList_AsInteger()
    var
        L: TestPage "AS List";
        Result: Integer;
    begin
        L.OpenView();
        Result := L."No.".AsInteger();
        Error('value %1', Format(Result, 0, 9));
    end;
}
