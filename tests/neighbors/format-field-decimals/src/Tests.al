// Each test ends in Error with the texts, so a text that differs between main and head shows in the table. A test that one of
// the binaries refuses has a codeunit of its own: a refusal flags every test that runs after it in the same codeunit.
codeunit 78920 "FFN Setup"
{
    procedure Setup(var R: Record "FFN Row")
    var
        C: Record Currency;
        G: Record "General Ledger Setup";
    begin
        if not C.Get('FFN') then begin
            C.Init();
            C.Code := 'FFN';
            C.Insert();
        end;
        C."Amount Rounding Precision" := 0.001;
        C."Unit-Amount Rounding Precision" := 0.0001;
        C."Amount Decimal Places" := '3:3';
        C."Unit-Amount Decimal Places" := '4:4';
        C.Modify();
        if not G.Get() then begin
            G.Init();
            G.Insert();
        end;
        G."Amount Decimal Places" := '2:2';
        G."Unit-Amount Decimal Places" := '2:5';
        G.Modify();
        R.DeleteAll();
        R.Init();
        R.PK := 1;
        R.MinOnly := 1234.5;
        R.Two := 1234.5;
        R.UnitBeside := 1234.5;
        R.Amount := 1.5;
        R.CodeBeside := 1.5;
        R.ZeroConst := 1.23456789;
        R.Four := 1.5;
        R.Five := 1.5;
        R.ProcPlaces := 1.5;
        R.ProcNone := 1.5;
        R.ProcZero := 1.5;
        R.ProcFour := 1.5;
        R.ProcFive := 1.5;
        R.BlankCode := 1.5;
        R.Wide := 1234.5;
        R.ProcNoCurrency := 1.5;
        R.ProcBlank := 1.5;
        R.Insert();
    end;
}

codeunit 78921 "FFN Tests"
{
    Subtype = Test;

    var
        Data: Codeunit "FFN Setup";

    [Test]
    procedure MinimumOnly_FieldForms()
    var
        R: Record "FFN Row";
    begin
        Data.Setup(R);
        Error('%1|%2|%3|%4', Format(R.MinOnly), Format(R.MinOnly, 0, 2), Format(R.MinOnly, 0, '<Standard Format,0>'), Format(R.MinOnly, 14));
    end;

    [Test]
    procedure MinimumOnly_ThroughVariable()
    var
        R: Record "FFN Row";
        D: Decimal;
    begin
        Data.Setup(R);
        D := R.MinOnly;
        Error('%1|%2', Format(D), StrSubstNo('%1', D));
    end;

    [Test]
    procedure MinimumOnly_ThroughVariant()
    var
        R: Record "FFN Row";
        V: Variant;
    begin
        Data.Setup(R);
        V := R.MinOnly;
        Error('%1|%2', Format(V), StrSubstNo('%1', V));
    end;

    [Test]
    procedure MinimumOnly_ThroughFieldRef()
    var
        R: Record "FFN Row";
        Ref: RecordRef;
        F: FieldRef;
    begin
        Data.Setup(R);
        Ref.GetTable(R);
        F := Ref.Field(R.FieldNo(MinOnly));
        Error('%1|%2|%3', Format(F), Format(F.Value), StrSubstNo('%1', F));
    end;

    [Test]
    procedure MinimumOnly_TemporaryRecord()
    var
        R: Record "FFN Row";
        T: Record "FFN Row" temporary;
    begin
        Data.Setup(R);
        T := R;
        T.Insert();
        Error('%1', Format(T.MinOnly));
    end;

    [Test]
    procedure MinimumOnly_VarParameter()
    var
        R: Record "FFN Row";
    begin
        Data.Setup(R);
        Error('%1', FormatIt(R.MinOnly));
    end;

    local procedure FormatIt(var D: Decimal): Text
    begin
        exit(Format(D));
    end;

    [Test]
    procedure MinimumOnly_TestPage()
    var
        R: Record "FFN Row";
        P: TestPage "FFN Rows";
    begin
        Data.Setup(R);
        P.OpenView();
        P.GoToRecord(R);
        Error('%1', P.MinOnly.Value);
    end;

    [Test]
    procedure TwoPlaces_Unchanged()
    var
        R: Record "FFN Row";
    begin
        Data.Setup(R);
        Error('%1|%2|%3', Format(R.Two), Format(R.Two, 0, 2), StrSubstNo('%1', R.Two));
    end;

    [Test]
    procedure UnitAmountBesidePlaces()
    var
        R: Record "FFN Row";
    begin
        Data.Setup(R);
        Error('%1|%2|%3|%4', Format(R.UnitBeside), Format(R.UnitBeside, 0, 2), Format(R.UnitBeside, 0, '<Standard Format,0>'), StrSubstNo('%1', R.UnitBeside));
    end;

    [Test]
    procedure ProcedureUnderFormatString()
    var
        R: Record "FFN Row";
    begin
        Data.Setup(R);
        Error('%1|%2', Format(R.ProcPlaces), Format(R.ProcPlaces, 0, '<Standard Format,0>'));
    end;
}

codeunit 78922 "FFN Substituted Tests"
{
    Subtype = Test;

    [Test]
    procedure MinimumOnly_Substituted()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', StrSubstNo('%1', R.MinOnly));
    end;
}

codeunit 78923 "FFN Message Tests"
{
    Subtype = Test;

    [Test]
    procedure Message_MinimumOnly()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', R.MinOnly);
    end;
}

codeunit 78924 "FFN Amount Tests"
{
    Subtype = Test;

    [Test]
    procedure AmountFewDecimals()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1|%2|%3|%4|%5', Format(R.Amount), Format(R.Amount, 0, 1), Format(R.Amount, 0, 2), Format(R.Amount, 0, 9), StrSubstNo('%1', R.Amount));
    end;
}

codeunit 78925 "FFN Code Tests"
{
    Subtype = Test;

    [Test]
    procedure ConstantCodeBesidePlaces()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1|%2|%3', Format(R.CodeBeside), Format(R.CodeBeside, 0, '<Standard Format,0>'), StrSubstNo('%1', R.CodeBeside));
    end;
}

codeunit 78926 "FFN Length Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoPlaces_Lengths()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1|%2|%3', Format(R.Two, 14), Format(R.Two, 3), Format(R.Two, -14));
    end;
}

codeunit 78927 "FFN Unmeasured Length Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoPlaces_UnmeasuredLength()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.Two, 20, 1));
    end;
}

codeunit 78928 "FFN Type Tests"
{
    Subtype = Test;

    [Test]
    procedure TypeZeroConstant()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1|%2', Format(R.ZeroConst), StrSubstNo('%1', R.ZeroConst));
    end;
}

codeunit 78929 "FFN Currency Tests"
{
    Subtype = Test;

    [Test]
    procedure TypeFourExistingCurrency()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1|%2', Format(R.Four), StrSubstNo('%1', R.Four));
    end;
}

codeunit 78931 "FFN Proc None Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_NoType()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.ProcNone, 0, '<Standard Format,0>'));
    end;
}

codeunit 78932 "FFN Proc Zero Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_TypeZero()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.ProcZero, 0, '<Standard Format,0>'));
    end;
}

codeunit 78933 "FFN Proc Four Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_TypeFour()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.ProcFour, 0, '<Standard Format,0>'));
    end;
}

codeunit 78934 "FFN Proc Five Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_TypeFive()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.ProcFive, 0, '<Standard Format,0>'));
    end;
}

codeunit 78935 "FFN Blank Code Tests"
{
    Subtype = Test;

    [Test]
    procedure BlankCode_OtherSetupPlaces()
    var
        R: Record "FFN Row";
        G: Record "General Ledger Setup";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        G.Get();
        G."Amount Decimal Places" := '3:4';
        G.Modify();
        Error('%1|%2|%3', Format(R.BlankCode), Format(R.BlankCode, 0, '<Standard Format,0>'), Format(R.Amount));
    end;
}

codeunit 78936 "FFN Region Tests"
{
    Subtype = Test;

    [Test]
    procedure Region_MinimumOnly()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
        Rep: Report "FFN Region Report";
    begin
        Data.Setup(R);
        Rep.SetCase(1);
        Rep.RunModal();
    end;
}

codeunit 78937 "FFN Region Zero Tests"
{
    Subtype = Test;

    [Test]
    procedure Region_TypeZeroConstant()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
        Rep: Report "FFN Region Report";
    begin
        Data.Setup(R);
        Rep.SetCase(2);
        Rep.RunModal();
    end;
}

codeunit 78938 "FFN Region Code Tests"
{
    Subtype = Test;

    [Test]
    procedure Region_ConstantCodeBesidePlaces()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
        Rep: Report "FFN Region Report";
    begin
        Data.Setup(R);
        Rep.SetCase(3);
        Rep.RunModal();
    end;
}

codeunit 78939 "FFN Region Length Tests"
{
    Subtype = Test;

    [Test]
    procedure Region_Length()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
        Rep: Report "FFN Region Report";
    begin
        Data.Setup(R);
        Rep.SetCase(4);
        Rep.RunModal();
    end;
}

codeunit 78930 "FFN Currency Five Tests"
{
    Subtype = Test;

    [Test]
    procedure TypeFiveExistingCurrency()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.Five));
    end;
}

codeunit 78940 "FFN Code Number Two Tests"
{
    Subtype = Test;

    [Test]
    procedure ConstantCodeBesidePlaces_NumberTwoInLength()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.CodeBeside, 10, '<Standard Format,2>'));
    end;
}

codeunit 78941 "FFN Code Number Three Tests"
{
    Subtype = Test;

    [Test]
    procedure ConstantCodeBesidePlaces_NumberThreeInLength()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.CodeBeside, 10, '<Standard Format,3>'));
    end;
}

codeunit 78942 "FFN Proc Refusing Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_Refusing()
    var
        R: Record "FFN Row";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        Error('%1', Format(R.ProcRefusing, 0, '<Standard Format,0>'));
    end;
}

codeunit 78943 "FFN Proc No Currency Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_NoCurrencyNoSetup()
    var
        R: Record "FFN Row";
        G: Record "General Ledger Setup";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        G.DeleteAll();
        Error('%1', Format(R.ProcNoCurrency, 0, '<Standard Format,0>'));
    end;
}

codeunit 78944 "FFN Proc Blank Tests"
{
    Subtype = Test;

    [Test]
    procedure ProcedureFormatString_BlankCodeOtherSetupPlaces()
    var
        R: Record "FFN Row";
        G: Record "General Ledger Setup";
        Data: Codeunit "FFN Setup";
    begin
        Data.Setup(R);
        G.Get();
        G."Amount Decimal Places" := '3:4';
        G.Modify();
        Error('%1', Format(R.ProcBlank, 0, '<Standard Format,0>'));
    end;
}
