// The cases next to the date formula letters of corpus:"LT GL Date Formula" (codeunit 75403): Evaluate and Format under
// GlobalLanguage 1030, 1031, 1036, 1044 and 1053, and CalcDate. "DL Changed" answers as the corpus measures it, "DL Kept" gives main's answer,
// and every test of its own codeunit "DL Refused ..." stays refused.
table 78700 "DL Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Formula; DateFormula) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 78701 "DL Result"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Put(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 78702 "DL Helper"
{
    var
        Formula: DateFormula;

    procedure IntoVar(var DF: DateFormula; Source: Text): Boolean
    begin
        exit(Evaluate(DF, Source));
    end;

    procedure IntoGlobal(Source: Text): Boolean
    begin
        exit(Evaluate(Formula, Source));
    end;

    procedure SetLanguage(Language: Integer)
    begin
        GlobalLanguage(Language);
    end;

    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('got [%1], want [%2]', Actual, Expected);
    end;
}

report 78700 "DL Report"
{
    ProcessingOnly = true;

    var
        Operation: Integer;
        NewLanguage: Integer;
        Region: Text;

    trigger OnPreReport()
    var
        Result: Codeunit "DL Result";
        DF: DateFormula;
        Ok: Boolean;
    begin
        Result.Put('');
        if NewLanguage <> 0 then
            CurrReport.Language := NewLanguage;
        if Region <> '' then
            CurrReport.FormatRegion := Region;
        if Operation = 1 then begin
            Evaluate(DF, '<1W>');
            Result.Put(Format(DF));
        end else begin
            Evaluate(DF, '<3D>');
            Ok := Evaluate(DF, '1K');
            Result.Put(Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
        end;
    end;

    procedure Set(NewOperation: Integer; Language: Integer; NewRegion: Text)
    begin
        Operation := NewOperation;
        NewLanguage := Language;
        Region := NewRegion;
    end;
}

codeunit 78703 "DL Changed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_German_OwnCurrentMonth()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1031);
        Ok := Evaluate(DF, 'LM');
        GlobalLanguage(1033);
        Helper.AreEqual('true|CM', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_German_OwnWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1031);
        Ok := Evaluate(DF, 'WT1');
        GlobalLanguage(1033);
        Helper.AreEqual('true|WD1', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_German_EnglishCurrentMonth()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1031);
        Ok := Evaluate(DF, 'CM');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_French_OwnWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '1S');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_French_QuarterIsT()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '1T');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1Q', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_French_TwoLettersNoNumber()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, 'AM');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_French_EnglishDay()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '1D');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_OwnQuarter()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '1K');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1Q', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_OwnWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, 'UD1');
        GlobalLanguage(1033);
        Helper.AreEqual('true|WD1', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_DanishCurrentMonth()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, 'LM');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Swedish_OwnWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        Ok := Evaluate(DF, '1V');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Swedish_DanishWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        Ok := Evaluate(DF, '1U');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Danish_SwedishWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, '1V');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Danish_EnglishWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, 'WD1');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_English_LetterAUmlaut()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1033);
        Ok := Evaluate(DF, '1Ä');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_VarParameter()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Helper.IntoVar(DF, '1U');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_BoundedText()
    var
        DF: DateFormula;
        Ok: Boolean;
        Source: Text[10];
        Helper: Codeunit "DL Helper";
    begin
        Source := '1Å';
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, Source);
        GlobalLanguage(1033);
        Helper.AreEqual('true|1Y', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Swedish_InCondition()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        if not Evaluate(DF, '1W') then Ok := true;
        GlobalLanguage(1033);
        Helper.AreEqual('true|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_German_EnglishYear()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1031);
        Ok := Evaluate(DF, 'CY', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('true|CY', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_French_EnglishWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '1W', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_French_OwnDay()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, '1J', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_Norwegian_TwoTerms()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, 'CQ+1Q', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('true|CQ+1Q', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_Swedish_EnglishWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        Ok := Evaluate(DF, 'WD1', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('true|WD1', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_Danish_GermanDay()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, '1T', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Format_Danish_CurrentQuarter()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CQ+1Q>');
        GlobalLanguage(1030);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('LK+1K', Shown);
    end;

    [Test]
    procedure Format_German_CurrentDay()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CD>');
        GlobalLanguage(1031);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('LT', Shown);
    end;

    [Test]
    procedure Format_German_CurrentMonth()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CM>');
        GlobalLanguage(1031);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('LM', Shown);
    end;

    [Test]
    procedure Format_French_Weekday()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<WD1>');
        GlobalLanguage(1036);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('JS1', Shown);
    end;

    [Test]
    procedure Format_French_ThreeTerms()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1Y+1M+1D>');
        GlobalLanguage(1036);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('1A+1M+1J', Shown);
    end;

    [Test]
    procedure Format_Norwegian_CurrentWeek()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<-CW>');
        GlobalLanguage(1044);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('-NU', Shown);
    end;

    [Test]
    procedure Format_Norwegian_Quarter()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1Q>');
        GlobalLanguage(1044);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('1K', Shown);
    end;

    [Test]
    procedure Format_Swedish_Weekday()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<WD1>');
        GlobalLanguage(1053);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('VD1', Shown);
    end;

    [Test]
    procedure Format_Swedish_Week()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1W>');
        GlobalLanguage(1053);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('1V', Shown);
    end;

    [Test]
    procedure Format_French_Field()
    var
        Row: Record "DL Row";
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(Row.Formula, '<CY>');
        GlobalLanguage(1036);
        Shown := Format(Row.Formula);
        GlobalLanguage(1033);
        Helper.AreEqual('FA', Shown);
    end;

    [Test]
    procedure Format_French_Variant()
    var
        DF: DateFormula;
        Shown: Text;
        Value: Variant;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CY>');
        Value := DF;
        GlobalLanguage(1036);
        Shown := Format(Value);
        GlobalLanguage(1033);
        Helper.AreEqual('FA', Shown);
    end;

    [Test]
    procedure Evaluate_French_LanguageSetInProcedure()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        Helper.SetLanguage(1036);
        Ok := Evaluate(DF, '1T');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1Q', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Format_French_LanguageSetInProcedure()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CY>');
        Helper.SetLanguage(1036);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('FA', Shown);
    end;

    [Test]
    procedure Evaluate_French_VarParameterOfField()
    var
        Row: Record "DL Row";
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1036);
        Ok := Helper.IntoVar(Row.Formula, '1S');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(Row.Formula, 0, 9));
    end;

    [Test]
    procedure Report_Norwegian_Format()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(1, 0, '');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('1U', Result.Get());
    end;

    [Test]
    procedure Report_Norwegian_Evaluate()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(2, 0, '');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('true|1Q', Result.Get());
    end;
}

codeunit 78704 "DL Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_English_Week()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1033);
        Ok := Evaluate(DF, '1W');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_English_DanishWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1033);
        Ok := Evaluate(DF, '1U');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Swedish_Bracketed()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        Ok := Evaluate(DF, '<1W>');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure EvaluateNine_Norwegian_Bracketed()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '<CD>', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('true|CD', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Norwegian_Number()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '5');
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Danish_OtherCount()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, '12U');
        GlobalLanguage(1033);
        Helper.AreEqual('true|12W', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_Danish_LowerCase()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, 'lm+1d');
        GlobalLanguage(1033);
        Helper.AreEqual('true|CM+1D', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;

    [Test]
    procedure Statement_Danish_OwnWeek()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1030);
        Evaluate(DF, '1U');
        GlobalLanguage(1033);
        Helper.AreEqual('1W', Format(DF, 0, 9));
    end;

    [Test]
    procedure StatementNine_German_Year()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1031);
        Evaluate(DF, '1Y+1M+1D', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('1Y+1M+1D', Format(DF, 0, 9));
    end;

    [Test]
    procedure Evaluate_German_Field()
    var
        Row: Record "DL Row";
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(Row.Formula, '1T');
        GlobalLanguage(1033);
        Helper.AreEqual('true|1D', Format(Ok, 0, 9) + '|' + Format(Row.Formula, 0, 9));
    end;

    [Test]
    procedure Format_Danish_OtherCount()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<12W>');
        GlobalLanguage(1030);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('12U', Shown);
    end;

    [Test]
    procedure Format_English_Weekday()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<WD1>');
        GlobalLanguage(1033);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('WD1', Shown);
    end;

    [Test]
    procedure FormatOne_German()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CM+1D>');
        GlobalLanguage(1031);
        Shown := Format(DF, 0, 1);
        GlobalLanguage(1033);
        Helper.AreEqual('LM+1T', Shown);
    end;

    [Test]
    procedure FormatNine_French()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CM+1D>');
        GlobalLanguage(1036);
        Shown := Format(DF, 0, 9);
        GlobalLanguage(1033);
        Helper.AreEqual('CM+1D', Shown);
    end;

    [Test]
    procedure StrSubstNo_German_Year()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1Y>');
        GlobalLanguage(1031);
        Shown := StrSubstNo('%1', DF);
        GlobalLanguage(1033);
        Helper.AreEqual('1J', Shown);
    end;

    [Test]
    procedure CalcDate_Swedish_Variable()
    var
        DF: DateFormula;
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1W>');
        GlobalLanguage(1053);
        Day := CalcDate(DF, DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('2024-03-22', Format(Day, 0, 9));
    end;

    [Test]
    procedure CalcDate_Norwegian_Bracketed()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Day := CalcDate('<1W>', DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('2024-03-22', Format(Day, 0, 9));
    end;

    [Test]
    procedure Report_Norwegian_LanguageEnglish_Format()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(1, 1033, '');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('1W', Result.Get());
    end;

    [Test]
    procedure Report_Norwegian_LanguageEnglish_Evaluate()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(2, 1033, '');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('false|3D', Result.Get());
    end;
}

codeunit 78705 "DL Refused 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_German_TwoTerms()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1031);
        Ok := Evaluate(DF, 'LM+1T');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78706 "DL Refused 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_CurrentMonth()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, 'NM');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78707 "DL Refused 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Swedish_OwnWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1053);
        Ok := Evaluate(DF, 'VD1');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78708 "DL Refused 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_French_OwnWeekday()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1036);
        Ok := Evaluate(DF, 'JS1');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78709 "DL Refused 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Danish_TwelveQuarters()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1030);
        Ok := Evaluate(DF, '12K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78710 "DL Refused 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_LowerCase()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '1k');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78711 "DL Refused 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_LeadingBlank()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, ' 1K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78712 "DL Refused 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_BelgianDutch_Week()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(2067);
        Ok := Evaluate(DF, '1W');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78713 "DL Refused 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_Umlaut()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '1Ö');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78714 "DL Refused 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_ZeroNumber()
    var
        DF: DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, '1K', 0);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78715 "DL Refused 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_Global()
    var
        Helper: Codeunit "DL Helper";
        Ok: Boolean;
    begin
        GlobalLanguage(1044);
        Ok := Helper.IntoGlobal('1K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9));
    end;
}

codeunit 78716 "DL Refused 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_Field()
    var
        Row: Record "DL Row";
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Ok := Evaluate(Row.Formula, '1K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9));
    end;
}

codeunit 78717 "DL Refused 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_ArrayElement()
    var
        DF: array[2] of DateFormula;
        Ok: Boolean;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Ok := Evaluate(DF[2], '1K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9));
    end;
}

codeunit 78718 "DL Refused 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_Norwegian_Code()
    var
        DF: DateFormula;
        Ok: Boolean;
        Source: Code[10];
        Helper: Codeunit "DL Helper";
    begin
        Source := '1K';
        Evaluate(DF, '<3D>');
        GlobalLanguage(1044);
        Ok := Evaluate(DF, Source);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Ok, 0, 9) + '|' + Format(DF, 0, 9));
    end;
}

codeunit 78719 "DL Refused 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Statement_Norwegian_OwnQuarter()
    var
        DF: DateFormula;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Evaluate(DF, '1K');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(DF, 0, 9));
    end;
}

codeunit 78720 "DL Refused 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Statement_Norwegian_Rejected()
    var
        DF: DateFormula;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Evaluate(DF, '1W');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(DF, 0, 9));
    end;
}

codeunit 78721 "DL Refused 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure StatementNine_Norwegian_Quarter()
    var
        DF: DateFormula;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Evaluate(DF, '1Q', 9);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(DF, 0, 9));
    end;
}

codeunit 78722 "DL Refused 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format_Norwegian_CurrentMonth()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<CM>');
        GlobalLanguage(1044);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78723 "DL Refused 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format_Swedish_OtherCount()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<12W>');
        GlobalLanguage(1053);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78724 "DL Refused 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format_BelgianDutch()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1D>');
        GlobalLanguage(2067);
        Shown := Format(DF);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78725 "DL Refused 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FormatOne_Norwegian()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1W>');
        GlobalLanguage(1044);
        Shown := Format(DF, 0, 1);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78726 "DL Refused 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure StrSubstNo_Norwegian()
    var
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1W>');
        GlobalLanguage(1044);
        Shown := StrSubstNo('%1', DF);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78727 "DL Refused 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FormatFieldRef_Norwegian()
    var
        Row: Record "DL Row";
        Ref: RecordRef;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(Row.Formula, '<1W>');
        Ref.GetTable(Row);
        GlobalLanguage(1044);
        Shown := Format(Ref.Field(2));
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78728 "DL Refused 24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetFilter_Norwegian()
    var
        Row: Record "DL Row";
        DF: DateFormula;
        Shown: Text;
        Helper: Codeunit "DL Helper";
    begin
        Evaluate(DF, '<1W>');
        Row.SetRange(Formula, DF);
        GlobalLanguage(1044);
        Shown := Row.GetFilter(Formula);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Shown);
    end;
}

codeunit 78729 "DL Refused 25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_English_RingLetter()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        Day := CalcDate('<1Å>', DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78730 "DL Refused 26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_Norwegian_RingLetter()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Day := CalcDate('<1Å>', DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78731 "DL Refused 27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_Norwegian_CodeFormula()
    var
        Day: Date;
        Source: Code[10];
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Source := '<1Å>';
        Day := CalcDate(Source, DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78732 "DL Refused 28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_Norwegian_NoBase()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Day := CalcDate('<1Å>');
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78733 "DL Refused 29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_Norwegian_UndefinedBase()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Day := CalcDate('<1Å>', 0D);
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78734 "DL Refused 30"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcDate_Norwegian_OtherLetter()
    var
        Day: Date;
        Helper: Codeunit "DL Helper";
    begin
        GlobalLanguage(1044);
        Day := CalcDate('<1Ä>', DMY2Date(15, 3, 2024));
        GlobalLanguage(1033);
        Helper.AreEqual('?', Format(Day, 0, 9));
    end;
}

codeunit 78735 "DL Refused 31"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Report_English_LanguageNorwegian_Format()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(1, 1044, '');
        GlobalLanguage(1033);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('?', Result.Get());
    end;
}

codeunit 78736 "DL Refused 32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Report_English_LanguageNorwegian_Evaluate()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(2, 1044, '');
        GlobalLanguage(1033);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('?', Result.Get());
    end;
}

codeunit 78737 "DL Refused 33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Report_Norwegian_SwedishRegion_Format()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(1, 0, 'sv-SE');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('?', Result.Get());
    end;
}

codeunit 78738 "DL Refused 34"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Report_Norwegian_SwedishRegion_Evaluate()
    var
        Report: Report "DL Report";
        Result: Codeunit "DL Result";
        Helper: Codeunit "DL Helper";
    begin
        Report.Set(2, 0, 'sv-SE');
        GlobalLanguage(1044);
        Report.UseRequestPage(false);
        Report.Run();
        GlobalLanguage(1033);
        Helper.AreEqual('?', Result.Get());
    end;
}
