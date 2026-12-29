// Spellings x standard formats 0, 1, 9 x no region, en-US, de-DE x Length 0, 4, 20, -20 x a value that needs zeros and a
// negative value that rounds to zero. Each test raises the texts it got, so a changed text on either build is a difference.
codeunit 59812 "DFFS Region State"
{
    SingleInstance = true;

    var
        Spec: Text;
        Region: Text;
        Value: Decimal;
        Len: Integer;
        Out: Text;

    procedure Call(NewRegion: Text; NewSpec: Text; NewValue: Decimal; NewLen: Integer): Text
    begin
        Region := NewRegion;
        Spec := NewSpec;
        Value := NewValue;
        Len := NewLen;
        if Region = '' then
            Format1()
        else
            Report.Run(Report::"DFFS Region", false);
        exit(Out);
    end;

    procedure ReportRegion(): Text
    begin
        exit(Region);
    end;

    procedure Format1()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := Value;
        Out := Format(Qty.D22, Len, Spec);
    end;
}

report 59813 "DFFS Region"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        State: Codeunit "DFFS Region State";
    begin
        CurrReport.FormatRegion := State.ReportRegion();
        State.Format1();
    end;
}

codeunit 59814 "DFFS Region Tests"
{
    Subtype = Test;

    local procedure All(Region: Text; Spec: Text; Value: Decimal)
    var
        State: Codeunit "DFFS Region State";
        Result: Text;
    begin
        Result := '[' + State.Call(Region, Spec, Value, 0) + ']';
        Result += '[' + State.Call(Region, Spec, Value, 4) + ']';
        Result += '[' + State.Call(Region, Spec, Value, 20) + ']';
        Result += '[' + State.Call(Region, Spec, Value, -20) + ']';
        Error(Result);
    end;

    [Test]
    procedure C0None() begin All('', '<Standard Format,0>', 12) end;
    [Test]
    procedure C0NoneNeg() begin All('', '<Standard Format,0>', -0.000001) end;
    [Test]
    procedure C0En() begin All('en-US', '<Standard Format,0>', 12) end;
    [Test]
    procedure C0EnNeg() begin All('en-US', '<Standard Format,0>', -0.000001) end;
    [Test]
    procedure C0De() begin All('de-DE', '<Standard Format,0>', 12) end;
    [Test]
    procedure C0DeNeg() begin All('de-DE', '<Standard Format,0>', -0.000001) end;
    [Test]
    procedure L0None() begin All('', '<standard format,0>', 12) end;
    [Test]
    procedure L0NoneNeg() begin All('', '<standard format,0>', -0.000001) end;
    [Test]
    procedure L0En() begin All('en-US', '<standard format,0>', 12) end;
    [Test]
    procedure L0EnNeg() begin All('en-US', '<standard format,0>', -0.000001) end;
    [Test]
    procedure L0De() begin All('de-DE', '<standard format,0>', 12) end;
    [Test]
    procedure L0DeNeg() begin All('de-DE', '<standard format,0>', -0.000001) end;
    [Test]
    procedure M0None() begin All('', '<Standard format,0>', 12) end;
    [Test]
    procedure M0NoneNeg() begin All('', '<Standard format,0>', -0.000001) end;
    [Test]
    procedure M0En() begin All('en-US', '<Standard format,0>', 12) end;
    [Test]
    procedure M0EnNeg() begin All('en-US', '<Standard format,0>', -0.000001) end;
    [Test]
    procedure M0De() begin All('de-DE', '<Standard format,0>', 12) end;
    [Test]
    procedure M0DeNeg() begin All('de-DE', '<Standard format,0>', -0.000001) end;

    [Test]
    procedure C1None() begin All('', '<Standard Format,1>', 12) end;
    [Test]
    procedure C1NoneNeg() begin All('', '<Standard Format,1>', -0.000001) end;
    [Test]
    procedure C1En() begin All('en-US', '<Standard Format,1>', 12) end;
    [Test]
    procedure C1EnNeg() begin All('en-US', '<Standard Format,1>', -0.000001) end;
    [Test]
    procedure C1De() begin All('de-DE', '<Standard Format,1>', 12) end;
    [Test]
    procedure C1DeNeg() begin All('de-DE', '<Standard Format,1>', -0.000001) end;
    [Test]
    procedure L1None() begin All('', '<standard format,1>', 12) end;
    [Test]
    procedure L1NoneNeg() begin All('', '<standard format,1>', -0.000001) end;
    [Test]
    procedure L1En() begin All('en-US', '<standard format,1>', 12) end;
    [Test]
    procedure L1EnNeg() begin All('en-US', '<standard format,1>', -0.000001) end;
    [Test]
    procedure L1De() begin All('de-DE', '<standard format,1>', 12) end;
    [Test]
    procedure L1DeNeg() begin All('de-DE', '<standard format,1>', -0.000001) end;
    [Test]
    procedure M1None() begin All('', '<Standard format,1>', 12) end;
    [Test]
    procedure M1NoneNeg() begin All('', '<Standard format,1>', -0.000001) end;
    [Test]
    procedure M1En() begin All('en-US', '<Standard format,1>', 12) end;
    [Test]
    procedure M1EnNeg() begin All('en-US', '<Standard format,1>', -0.000001) end;
    [Test]
    procedure M1De() begin All('de-DE', '<Standard format,1>', 12) end;
    [Test]
    procedure M1DeNeg() begin All('de-DE', '<Standard format,1>', -0.000001) end;

    [Test]
    procedure C9None() begin All('', '<Standard Format,9>', 12) end;
    [Test]
    procedure C9NoneNeg() begin All('', '<Standard Format,9>', -0.000001) end;
    [Test]
    procedure C9En() begin All('en-US', '<Standard Format,9>', 12) end;
    [Test]
    procedure C9EnNeg() begin All('en-US', '<Standard Format,9>', -0.000001) end;
    [Test]
    procedure C9De() begin All('de-DE', '<Standard Format,9>', 12) end;
    [Test]
    procedure C9DeNeg() begin All('de-DE', '<Standard Format,9>', -0.000001) end;
    [Test]
    procedure L9None() begin All('', '<standard format,9>', 12) end;
    [Test]
    procedure L9NoneNeg() begin All('', '<standard format,9>', -0.000001) end;
    [Test]
    procedure L9En() begin All('en-US', '<standard format,9>', 12) end;
    [Test]
    procedure L9EnNeg() begin All('en-US', '<standard format,9>', -0.000001) end;
    [Test]
    procedure L9De() begin All('de-DE', '<standard format,9>', 12) end;
    [Test]
    procedure L9DeNeg() begin All('de-DE', '<standard format,9>', -0.000001) end;
    [Test]
    procedure M9None() begin All('', '<Standard format,9>', 12) end;
    [Test]
    procedure M9NoneNeg() begin All('', '<Standard format,9>', -0.000001) end;
    [Test]
    procedure M9En() begin All('en-US', '<Standard format,9>', 12) end;
    [Test]
    procedure M9EnNeg() begin All('en-US', '<Standard format,9>', -0.000001) end;
    [Test]
    procedure M9De() begin All('de-DE', '<Standard format,9>', 12) end;
    [Test]
    procedure M9DeNeg() begin All('de-DE', '<Standard format,9>', -0.000001) end;

    [Test]
    procedure CompositeOtherSpellingDe() begin All('de-DE', '<Integer><standard format,0>', 12) end;

    // The Length cuts the added zeros off: main's text, no mark.
    [Test]
    procedure ExpressionOtherSpellingCutToTheFormerText()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AFX := 1234;
        if Format(Qty.AFX, 5, '<standard format,0>') <> '1,234' then
            Error('got %1', Format(Qty.AFX, 5, '<standard format,0>'));
    end;

    // The variable's text too, marked by the separator string itself.
    [Test]
    procedure UnitAmountSeparatorStringEqualToTheVariable()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 1234.56;
        if Format(Qty.AF2, 0, '<1000Character,.><Integer Thousand><Decimals>') <> '1,234.56' then
            Error('got %1', Format(Qty.AF2, 0, '<1000Character,.><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure PrecisionInAnotherCaseStaysRefused()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := 1.2345;
        Error(Format(Qty.D22, 0, '<precision,4:4><Integer><Decimals>'));
    end;
}
