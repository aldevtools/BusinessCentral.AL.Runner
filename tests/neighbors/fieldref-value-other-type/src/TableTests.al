// One value of each type into a field of each type, eight calls each: SetRange, SetFilter, Value and Validate, typed and in a Variant.
// The expected texts are BC's, measured by the corpus probe "REC FRef Convert Number Tests" and its three neighbors.
codeunit 78802 "FC Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "FC Cells";

    [Test]
    procedure BoolTrue_IntoDecimal()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Decimal', X), 'ok: 1');
    end;

    [Test]
    procedure BoolTrue_IntoBoolean()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure BoolTrue_IntoDate()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Date', X), 'E: The format of the Date ''Yes'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure BoolTrue_IntoTime()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Time', X), 'E: The value "Yes" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure BoolTrue_IntoDateTime()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('DateTime', X), 'E: The value "Yes" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure BoolTrue_IntoCode()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Code', X), 'ok: YES');
    end;

    [Test]
    procedure BoolTrue_IntoText()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Text', X), 'ok: Yes');
    end;

    [Test]
    procedure Int5_IntoInteger()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Integer', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoBigInteger()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('BigInteger', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoDecimal()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Decimal', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoDuration()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Duration', X), 'ok: 5 milliseconds / ok: P0DT0H0M0.005S');
    end;

    [Test]
    procedure Int5_IntoOption()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Option', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoEnum()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Enum', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoCode()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Code', X), 'ok: 5');
    end;

    [Test]
    procedure Int5_IntoText()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Text', X), 'ok: 5');
    end;

    [Test]
    procedure Big5000000000_IntoBigInteger()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('BigInteger', X), 'ok: 5000000000');
    end;

    [Test]
    procedure Big5000000000_IntoDecimal()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Decimal', X), 'ok: 5,000,000,000 / ok: 5000000000');
    end;

    [Test]
    procedure Big5000000000_IntoDuration()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Duration', X), 'ok: 57 days 20 hours 53 minutes 20 seconds / ok: P57DT20H53M20.0S');
    end;

    [Test]
    procedure Big5000000000_IntoDate()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Date', X), 'E: The format of the Date ''5000000000'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Big5000000000_IntoTime()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Time', X), 'E: The value "5000000000" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Big5000000000_IntoDateTime()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('DateTime', X), 'E: The value "5000000000" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec1000Half_IntoDecimal()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Decimal', X), 'ok: 1,000.5 / ok: 1000.5');
    end;

    [Test]
    procedure Dec1000Half_IntoCode()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Code', X), 'ok: 1,000.5');
    end;

    [Test]
    procedure Dec1000Half_IntoText()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Text', X), 'ok: 1,000.5');
    end;

    [Test]
    procedure Dec3Billion_IntoBigInteger()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('BigInteger', X), 'ok: 3000000000');
    end;

    [Test]
    procedure Dec3Billion_IntoDecimal()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Decimal', X), 'ok: 3,000,000,000 / ok: 3000000000');
    end;

    [Test]
    procedure Dec3Billion_IntoDuration()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Duration', X), 'ok: 34 days 17 hours 20 minutes / ok: P34DT17H20M0.0S');
    end;

    [Test]
    procedure OptOne_IntoInteger()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Integer', X), 'ok: 1');
    end;

    [Test]
    procedure OptOne_IntoBigInteger()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('BigInteger', X), 'ok: 1');
    end;

    [Test]
    procedure OptOne_IntoDecimal()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Decimal', X), 'ok: 1');
    end;

    [Test]
    procedure OptOne_IntoDuration()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Duration', X), 'ok: 1 millisecond / ok: P0DT0H0M0.001S');
    end;

    [Test]
    procedure OptOne_IntoDate()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Date', X), 'E: The format of the Date ''One'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure OptOne_IntoTime()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Time', X), 'E: The value "One" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure OptOne_IntoDateTime()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('DateTime', X), 'E: The value "One" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure EnumActive_IntoInteger()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Integer', X), 'ok: 2');
    end;

    [Test]
    procedure EnumActive_IntoDecimal()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Decimal', X), 'ok: 2');
    end;

    [Test]
    procedure EnumActive_IntoOption()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Option', X), 'ok: Active / ok: 2');
    end;

    [Test]
    procedure EnumActive_IntoEnum()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Enum', X), 'ok: Active / ok: 2');
    end;

    [Test]
    procedure EnumActive_IntoDate()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Date', X), 'E: The format of the Date ''Active'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure EnumActive_IntoTime()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Time', X), 'E: The value "Active" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure EnumActive_IntoDateTime()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('DateTime', X), 'E: The value "Active" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure ChrLetterA_IntoInteger()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Integer', X), 'ok: 65');
    end;

    [Test]
    procedure ChrLetterA_IntoBigInteger()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('BigInteger', X), 'ok: 65');
    end;

    [Test]
    procedure ChrLetterA_IntoDecimal()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Decimal', X), 'ok: 65');
    end;

    [Test]
    procedure ChrLetterA_IntoDuration()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Duration', X), 'ok: 65 milliseconds / ok: P0DT0H0M0.065S');
    end;

    [Test]
    procedure ChrLetterA_IntoOption()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Option', X), 'ok: 65');
    end;

    [Test]
    procedure ChrLetterA_IntoCode()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Code', X), 'ok: A');
    end;

    [Test]
    procedure ChrLetterA_IntoText()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Text', X), 'ok: A');
    end;

    [Test]
    procedure Byt65_IntoInteger()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Integer', X), 'ok: 65');
    end;

    [Test]
    procedure Byt65_IntoBigInteger()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('BigInteger', X), 'ok: 65');
    end;

    [Test]
    procedure Byt65_IntoDecimal()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Decimal', X), 'ok: 65');
    end;

    [Test]
    procedure Byt65_IntoDuration()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Duration', X), 'ok: 65 milliseconds / ok: P0DT0H0M0.065S');
    end;

    [Test]
    procedure Byt65_IntoOption()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Option', X), 'ok: 65');
    end;

    [Test]
    procedure DatDate_IntoDate()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Date', X), 'ok: 01/17/26 / ok: 2026-01-17');
    end;

    [Test]
    procedure DatDate_IntoTime()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Time', X), 'E: The time is not valid. | InvalidTime');
    end;

    [Test]
    procedure DatDate_IntoDateTime()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('DateTime', X), 'ok: 01/17/26 12:00 AM / ok: 2026-01-17T00:00:00Z');
    end;

    [Test]
    procedure DatDate_IntoCode()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Code', X), 'ok: 01/17/26');
    end;

    [Test]
    procedure DatDate_IntoText()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Text', X), 'ok: 01/17/26');
    end;

    [Test]
    procedure TimNoon_IntoDate()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Date', X), 'E: The date is not valid. | DateInvalid');
    end;

    [Test]
    procedure TimNoon_IntoTime()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Time', X), 'ok: 12:00:00 PM / ok: 12:00:00');
    end;

    [Test]
    procedure TimNoon_IntoCode()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Code', X), 'ok: 12:00:00 PM');
    end;

    [Test]
    procedure TimNoon_IntoText()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Text', X), 'ok: 12:00:00 PM');
    end;

    [Test]
    procedure DTNoon_IntoDate()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Date', X), 'E: The date is not valid. | DateInvalid');
    end;

    [Test]
    procedure DTNoon_IntoTime()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Time', X), 'E: The time is not valid. | InvalidTime');
    end;

    [Test]
    procedure DTNoon_IntoDateTime()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('DateTime', X), 'ok: 01/17/26 12:00 PM / ok: 2026-01-17T12:00:00Z');
    end;

    [Test]
    procedure DTNoon_IntoCode()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Code', X), 'ok: 01/17/26 12:00 PM');
    end;

    [Test]
    procedure DTNoon_IntoText()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Text', X), 'ok: 01/17/26 12:00 PM');
    end;

    [Test]
    procedure Dur1500_IntoInteger()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Integer', X), 'ok: 1500');
    end;

    [Test]
    procedure Dur1500_IntoBigInteger()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('BigInteger', X), 'ok: 1500');
    end;

    [Test]
    procedure Dur1500_IntoDecimal()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Decimal', X), 'ok: 1,500 / ok: 1500');
    end;

    [Test]
    procedure Dur1500_IntoDuration()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Duration', X), 'ok: 1 second 500 milliseconds / ok: P0DT0H0M1.5S');
    end;

    [Test]
    procedure Dur1500_IntoOption()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Option', X), 'ok: 1500');
    end;

    [Test]
    procedure Dur1500_IntoDate()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Date', X), 'E: The format of the Date ''1 second 500 milliseconds'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dur1500_IntoTime()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Time', X), 'E: The value "1 second 500 milliseconds" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dur1500_IntoDateTime()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('DateTime', X), 'E: The value "1 second 500 milliseconds" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoDate()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Date', X), 'E: The format of the Date ''{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoTime()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Time', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoDateTime()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('DateTime', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoGuid()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Guid', X), 'ok: {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure GuiGuid_IntoText()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Text', X), 'ok: {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure TxtXY_IntoInteger()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Integer', X), 'E: The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoBigInteger()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('BigInteger', X), 'E: The value "XY" can''t be evaluated into type BigInteger. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoDecimal()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Decimal', X), 'E: The value "XY" can''t be evaluated into type Decimal. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoBoolean()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Boolean', X), 'E: The value "XY" can''t be evaluated into type Boolean. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoDate()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Date', X), 'E: The format of the Date ''XY'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtXY_IntoTime()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Time', X), 'E: The value "XY" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtXY_IntoDateTime()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('DateTime', X), 'E: The value "XY" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtXY_IntoCode()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Code', X), 'ok: XY');
    end;

    [Test]
    procedure TxtXY_IntoText()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Text', X), 'ok: XY');
    end;

    [Test]
    procedure TxtMember_IntoInteger()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Integer', X), 'E: The value "Active" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoBigInteger()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('BigInteger', X), 'E: The value "Active" can''t be evaluated into type BigInteger. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoDecimal()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Decimal', X), 'E: The value "Active" can''t be evaluated into type Decimal. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoBoolean()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Boolean', X), 'E: The value "Active" can''t be evaluated into type Boolean. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoDate()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Date', X), 'E: The format of the Date ''Active'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtMember_IntoTime()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Time', X), 'E: The value "Active" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtMember_IntoDateTime()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('DateTime', X), 'E: The value "Active" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtMember_IntoCode()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Code', X), 'ok: ACTIVE');
    end;

    [Test]
    procedure TxtMember_IntoText()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Text', X), 'ok: Active');
    end;

    [Test]
    procedure TxtDigits123_IntoInteger()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Integer', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoBigInteger()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('BigInteger', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoDecimal()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Decimal', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoBoolean()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure TxtDigits123_IntoDate()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Date', X), 'E: The format of the Date ''123'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtDigits123_IntoTime()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Time', X), 'E: The value "123" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtDigits123_IntoDateTime()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('DateTime', X), 'E: The value "123" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtDigits123_IntoCode()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Code', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoText()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Text', X), 'ok: 123');
    end;

    [Test]
    procedure TxtOverInt_IntoDate()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Date', X), 'E: The format of the Date ''2147483648'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtOverInt_IntoTime()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Time', X), 'E: The value "2147483648" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtOverInt_IntoDateTime()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('DateTime', X), 'E: The value "2147483648" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtOverInt_IntoCode()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Code', X), 'ok: 2147483648');
    end;

    [Test]
    procedure TxtOverInt_IntoText()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Text', X), 'ok: 2147483648');
    end;

    [Test]
    procedure CodABC_IntoInteger()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Integer', X), 'E: The value "ABC" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoBigInteger()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('BigInteger', X), 'E: The value "ABC" can''t be evaluated into type BigInteger. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoDecimal()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Decimal', X), 'E: The value "ABC" can''t be evaluated into type Decimal. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoBoolean()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Boolean', X), 'E: The value "ABC" can''t be evaluated into type Boolean. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoDate()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Date', X), 'E: The format of the Date ''ABC'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodABC_IntoTime()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Time', X), 'E: The value "ABC" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodABC_IntoDateTime()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('DateTime', X), 'E: The value "ABC" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodABC_IntoCode()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Code', X), 'ok: ABC');
    end;

    [Test]
    procedure CodABC_IntoText()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Text', X), 'ok: ABC');
    end;

    [Test]
    procedure CodDigits123_IntoInteger()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Integer', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoBigInteger()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('BigInteger', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoDecimal()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Decimal', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoBoolean()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure CodDigits123_IntoDate()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Date', X), 'E: The format of the Date ''123'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodDigits123_IntoTime()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Time', X), 'E: The value "123" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodDigits123_IntoDateTime()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('DateTime', X), 'E: The value "123" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure CodDigits123_IntoCode()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Code', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoText()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Text', X), 'ok: 123');
    end;

    [Test]
    procedure BoolTrue_IntoInteger()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Integer', X), 'ok: 1');
    end;

    [Test]
    procedure BoolTrue_IntoBigInteger()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('BigInteger', X), 'ok: 1');
    end;

    [Test]
    procedure BoolTrue_IntoDuration()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Duration', X), 'ok: 1 millisecond / ok: P0DT0H0M0.001S');
    end;

    [Test]
    procedure BoolTrue_IntoOption()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Option', X), 'ok: Draft / ok: 1');
    end;

    [Test]
    procedure BoolTrue_IntoEnum()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Enum', X), 'ok: Draft / ok: 1');
    end;

    [Test]
    procedure BoolTrue_IntoGuid()
    var
        X: Boolean;
    begin
        X := true;
        Same(Cells.Bool('Guid', X), 'E: The value "Yes" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Int5_IntoBoolean()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure Int5_IntoDate()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Date', X), 'E: The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Int5_IntoTime()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Time', X), 'E: The value "5" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Int5_IntoDateTime()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('DateTime', X), 'E: The value "5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Int5_IntoGuid()
    var
        X: Integer;
    begin
        X := 5;
        Same(Cells.Int('Guid', X), 'E: The value "5" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Big5000000000_IntoInteger()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Integer', X), 'E: Arithmetic operation resulted in an overflow. | AL:Overflow');
    end;

    [Test]
    procedure Big5000000000_IntoBoolean()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Boolean', X), 'E: Arithmetic operation resulted in an overflow. | AL:Overflow');
    end;

    [Test]
    procedure Big5000000000_IntoOption()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Option', X), 'E: Arithmetic operation resulted in an overflow. | AL:Overflow');
    end;

    [Test]
    procedure Big5000000000_IntoEnum()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Enum', X), 'E: Arithmetic operation resulted in an overflow. | AL:Overflow');
    end;

    [Test]
    procedure Big5000000000_IntoGuid()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Guid', X), 'E: The value "5000000000" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Big5000000000_IntoCode()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Code', X), 'ok: 5000000000');
    end;

    [Test]
    procedure Big5000000000_IntoText()
    var
        X: BigInteger;
    begin
        X := 5000000000L;
        Same(Cells.Big('Text', X), 'ok: 5000000000');
    end;

    [Test]
    procedure Dec1000Half_IntoInteger()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Integer', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoBigInteger()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('BigInteger', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoDuration()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Duration', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoBoolean()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Boolean', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoOption()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Option', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoEnum()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Enum', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 1000.5 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec1000Half_IntoDate()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Date', X), 'E: The format of the Date ''1,000.5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec1000Half_IntoTime()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Time', X), 'E: The value "1,000.5" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec1000Half_IntoDateTime()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('DateTime', X), 'E: The value "1,000.5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec1000Half_IntoGuid()
    var
        X: Decimal;
    begin
        X := 1000.5;
        Same(Cells.Dec('Guid', X), 'E: The value "1,000.5" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Dec3Billion_IntoInteger()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Integer', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec3Billion_IntoBoolean()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Boolean', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec3Billion_IntoOption()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Option', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec3Billion_IntoEnum()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Enum', X), 'E: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Dec3Billion_IntoDate()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Date', X), 'E: The format of the Date ''3,000,000,000'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec3Billion_IntoTime()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Time', X), 'E: The value "3,000,000,000" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec3Billion_IntoDateTime()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('DateTime', X), 'E: The value "3,000,000,000" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Dec3Billion_IntoGuid()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Guid', X), 'E: The value "3,000,000,000" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Dec3Billion_IntoCode()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Code', X), 'ok: 3,000,000,000');
    end;

    [Test]
    procedure Dec3Billion_IntoText()
    var
        X: Decimal;
    begin
        X := 3000000000.0;
        Same(Cells.Dec('Text', X), 'ok: 3,000,000,000');
    end;

    [Test]
    procedure OptOne_IntoBoolean()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure OptOne_IntoGuid()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Guid', X), 'E: The value "One" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure OptOne_IntoCode()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Code', X), 'ok: ONE');
    end;

    [Test]
    procedure OptOne_IntoText()
    var
        X: Option " ",One,Two;
    begin
        X := X::One;
        Same(Cells.Opt('Text', X), 'ok: One');
    end;

    [Test]
    procedure EnumActive_IntoBigInteger()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('BigInteger', X), 'ok: 2');
    end;

    [Test]
    procedure EnumActive_IntoDuration()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Duration', X), 'ok: 2 milliseconds / ok: P0DT0H0M0.002S');
    end;

    [Test]
    procedure EnumActive_IntoBoolean()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure EnumActive_IntoGuid()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Guid', X), 'E: The value "Active" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure EnumActive_IntoCode()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Code', X), 'ok: ACTIVE');
    end;

    [Test]
    procedure EnumActive_IntoText()
    var
        X: Enum "FC Status";
    begin
        X := X::Active;
        Same(Cells.Enum('Text', X), 'ok: Active');
    end;

    [Test]
    procedure ChrLetterA_IntoBoolean()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure ChrLetterA_IntoEnum()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Enum', X), 'ok: 65');
    end;

    [Test]
    procedure ChrLetterA_IntoDate()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Date', X), 'E: The format of the Date ''A'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure ChrLetterA_IntoTime()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Time', X), 'E: The value "A" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure ChrLetterA_IntoDateTime()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('DateTime', X), 'E: The value "A" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure ChrLetterA_IntoGuid()
    var
        X: Char;
    begin
        X := 'A';
        Same(Cells.Chr('Guid', X), 'E: The value "A" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Byt65_IntoBoolean()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure Byt65_IntoEnum()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Enum', X), 'ok: 65');
    end;

    [Test]
    procedure Byt65_IntoDate()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Date', X), 'E: The format of the Date ''A'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Byt65_IntoTime()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Time', X), 'E: The value "A" can''t be evaluated into type Time. | Evaluate:Conversion');
    end;

    [Test]
    procedure Byt65_IntoDateTime()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('DateTime', X), 'E: The value "A" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Byt65_IntoGuid()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Guid', X), 'E: The value "A" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure DatDate_IntoInteger()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Integer', X), 'ok: 1479997');
    end;

    [Test]
    procedure DatDate_IntoBigInteger()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('BigInteger', X), 'ok: 1479997');
    end;

    [Test]
    procedure DatDate_IntoDecimal()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Decimal', X), 'ok: 1,479,997 / ok: 1479997');
    end;

    [Test]
    procedure DatDate_IntoDuration()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Duration', X), 'ok: 24 minutes 39 seconds 997 milliseconds / ok: P0DT0H24M39.997S');
    end;

    [Test]
    procedure DatDate_IntoBoolean()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure DatDate_IntoOption()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Option', X), 'ok: 1479997');
    end;

    [Test]
    procedure DatDate_IntoEnum()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Enum', X), 'ok: 1479997');
    end;

    [Test]
    procedure DatDate_IntoGuid()
    var
        X: Date;
    begin
        X := 20260117D;
        Same(Cells.Dat('Guid', X), 'E: The value "01/17/26" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure TimNoon_IntoInteger()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Integer', X), 'ok: 43200001');
    end;

    [Test]
    procedure TimNoon_IntoBigInteger()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('BigInteger', X), 'ok: 43200001');
    end;

    [Test]
    procedure TimNoon_IntoDecimal()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Decimal', X), 'ok: 43,200,001 / ok: 43200001');
    end;

    [Test]
    procedure TimNoon_IntoDuration()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Duration', X), 'ok: 12 hours 1 millisecond / ok: P0DT12H0M0.001S');
    end;

    [Test]
    procedure TimNoon_IntoBoolean()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure TimNoon_IntoOption()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Option', X), 'ok: 43200001');
    end;

    [Test]
    procedure TimNoon_IntoEnum()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Enum', X), 'ok: 43200001');
    end;

    [Test]
    procedure TimNoon_IntoGuid()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('Guid', X), 'E: The value "12:00:00 PM" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure DTNoon_IntoInteger()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Integer', X), 'E: The value "01/17/26 12:00 PM" can''t be evaluated into type Integer. | Evaluate:Conversion');
    end;

    [Test]
    procedure DTNoon_IntoBigInteger()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('BigInteger', X), 'ok: 63935870400001');
    end;

    [Test]
    procedure DTNoon_IntoDecimal()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Decimal', X), 'ok: 63,935,870,400,001 / ok: 63935870400001');
    end;

    [Test]
    procedure DTNoon_IntoDuration()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Duration', X), 'ok: 739998 days 12 hours 1 millisecond / ok: P739998DT12H0M0.001S');
    end;

    [Test]
    procedure DTNoon_IntoBoolean()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Boolean', X), 'E: The value "01/17/26 12:00 PM" can''t be evaluated into type Boolean. | Evaluate:Conversion');
    end;

    [Test]
    procedure DTNoon_IntoOption()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Option', X), 'E: The value "01/17/26 12:00 PM" can''t be evaluated into type Option. | Evaluate:Conversion');
    end;

    [Test]
    procedure DTNoon_IntoEnum()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Enum', X), 'E: The value "01/17/26 12:00 PM" can''t be evaluated into type Option. | Evaluate:Conversion');
    end;

    [Test]
    procedure DTNoon_IntoGuid()
    var
        X: DateTime;
    begin
        X := CreateDateTime(20260117D, 120000T);
        Same(Cells.DT('Guid', X), 'E: The value "01/17/26 12:00 PM" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Dur1500_IntoBoolean()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Boolean', X), 'ok: Yes / ok: true');
    end;

    [Test]
    procedure Dur1500_IntoEnum()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Enum', X), 'ok: 1500');
    end;

    [Test]
    procedure Dur1500_IntoGuid()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Guid', X), 'E: The value "1 second 500 milliseconds" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Dur1500_IntoCode()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Code', X), 'E: The length of the string is 25, but it must be less than or equal to 20 characters. Value: 1 second 500 milliseconds | StringLengthExceeded');
    end;

    [Test]
    procedure Dur1500_IntoText()
    var
        X: Duration;
    begin
        X := 1500;
        Same(Cells.Dur('Text', X), 'ok: 1 second 500 milliseconds');
    end;

    [Test]
    procedure GuiGuid_IntoInteger()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Integer', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Integer. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoBigInteger()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('BigInteger', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type BigInteger. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoDecimal()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Decimal', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Decimal. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoDuration()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Duration', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Duration. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoBoolean()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Boolean', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Boolean. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoOption()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Option', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Option. | Evaluate:Conversion');
    end;

    [Test]
    procedure GuiGuid_IntoEnum()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Enum', X), 'E: The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type Option. | Evaluate:Conversion');
    end;

    [Test]
    procedure TxtXY_IntoDuration()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Duration', X), 'E: The value "XY" can''t be evaluated into type Duration. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoOption()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Option', X), 'E: The value "XY" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoEnum()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Enum', X), 'E: The value "XY" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure TxtXY_IntoGuid()
    var
        X: Text;
    begin
        X := 'XY';
        Same(Cells.Txt('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "XY" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "XY" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "XY" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "XY" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure TxtMember_IntoDuration()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Duration', X), 'E: The value "Active" can''t be evaluated into type Duration. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoOption()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Option', X), 'E: The value "Active" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoEnum()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Enum', X), 'E: The value "Active" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure TxtMember_IntoGuid()
    var
        X: Text;
    begin
        X := 'Active';
        Same(Cells.Txt('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "Active" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "Active" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "Active" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "Active" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure TxtDigits123_IntoDuration()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Duration', X), 'ok: 123 milliseconds / ok: P0DT0H0M0.123S');
    end;

    [Test]
    procedure TxtDigits123_IntoOption()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Option', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoEnum()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Enum', X), 'ok: 123');
    end;

    [Test]
    procedure TxtDigits123_IntoGuid()
    var
        X: Text;
    begin
        X := '123';
        Same(Cells.Txt('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure TxtOverInt_IntoInteger()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Integer', X), 'E: Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure TxtOverInt_IntoBigInteger()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('BigInteger', X), 'ok: 2147483648');
    end;

    [Test]
    procedure TxtOverInt_IntoDecimal()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Decimal', X), 'ok: 2,147,483,648 / ok: 2147483648');
    end;

    [Test]
    procedure TxtOverInt_IntoDuration()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Duration', X), 'ok: 24 days 20 hours 31 minutes 23 seconds 648 milliseconds / ok: P24DT20H31M23.648S');
    end;

    [Test]
    procedure TxtOverInt_IntoBoolean()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Boolean', X), 'E: Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure TxtOverInt_IntoOption()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Option', X), 'E: Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure TxtOverInt_IntoEnum()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Enum', X), 'E: Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure TxtOverInt_IntoGuid()
    var
        X: Text;
    begin
        X := '2147483648';
        Same(Cells.Txt('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "2147483648" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "2147483648" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "2147483648" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "2147483648" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure CodABC_IntoDuration()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Duration', X), 'E: The value "ABC" can''t be evaluated into type Duration. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoOption()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Option', X), 'E: The value "ABC" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoEnum()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Enum', X), 'E: The value "ABC" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure CodABC_IntoGuid()
    var
        X: Code[50];
    begin
        X := 'ABC';
        Same(Cells.Cod('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "ABC" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "ABC" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "ABC" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "ABC" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure CodDigits123_IntoDuration()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Duration', X), 'ok: 123 milliseconds / ok: P0DT0H0M0.123S');
    end;

    [Test]
    procedure CodDigits123_IntoOption()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Option', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoEnum()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Enum', X), 'ok: 123');
    end;

    [Test]
    procedure CodDigits123_IntoGuid()
    var
        X: Code[50];
    begin
        X := '123';
        Same(Cells.Cod('Guid', X), 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat ~ rv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ fv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ vv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument ~ dv E: The value "123" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Byt65_IntoCode()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Code', X), 'ok: A');
    end;

    [Test]
    procedure Byt65_IntoText()
    var
        X: Byte;
    begin
        X := 65;
        Same(Cells.Byt('Text', X), 'ok: A');
    end;

    [Test]
    procedure TimNoon_IntoDateTime()
    var
        X: Time;
    begin
        X := 120000T;
        Same(Cells.Tim('DateTime', X), 'ok: 01/02/0001 12:00 PM / ok: 0001-01-02T12:00:00Z');
    end;

    [Test]
    procedure GuiGuid_IntoCode()
    var
        X: Guid;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Same(Cells.Gui('Code', X), 'E: The length of the string is 38, but it must be less than or equal to 20 characters. Value: {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} | StringLengthExceeded');
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
