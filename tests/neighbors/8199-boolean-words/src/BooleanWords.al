table 50100 "BW Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Active; Boolean) { }
        field(3; Other; Boolean) { }
        field(4; "Flag Filter"; Boolean) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50101 "BW Tool"
{
    var
        Kept: Boolean;

    procedure Seed()
    var
        Row: Record "BW Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Active := false;
        Row.Insert();
        Row.Id := 2;
        Row.Active := true;
        Row.Insert();
    end;

    procedure Same(Got: Text; Want: Text)
    begin
        GlobalLanguage(1033);
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    // The answer and the value left, for a variable that held true.
    procedure ByVar(var B: Boolean; Word: Text): Text
    var
        Ok: Boolean;
    begin
        Ok := Evaluate(B, Word);
        exit(Format(Ok, 0, 9) + '|' + Format(B, 0, 9));
    end;

    procedure Used(Language: Integer; Word: Text): Text
    var
        B: Boolean;
    begin
        B := true;
        GlobalLanguage(Language);
        exit(ByVar(B, Word));
    end;

    [TryFunction]
    procedure TryStatement(Word: Text; var B: Boolean)
    begin
        Evaluate(B, Word);
    end;

    procedure Statement(Language: Integer; Word: Text): Text
    var
        B: Boolean;
    begin
        B := true;
        GlobalLanguage(Language);
        ClearLastError();
        if TryStatement(Word, B) then
            exit('ok|' + Format(B, 0, 9));
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    procedure IntoGlobal(Language: Integer; Word: Text): Text
    begin
        GlobalLanguage(Language);
        if Evaluate(Kept, Word) then
            exit('ok|' + Format(Kept, 0, 9));
        exit('false');
    end;

    procedure StatementIntoGlobal(Language: Integer; Word: Text): Text
    begin
        GlobalLanguage(Language);
        Evaluate(Kept, Word);
        exit(Format(Kept, 0, 9));
    end;
}

codeunit 50110 "BW Changed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Danish_NorwegianNo()
    begin
        Tool.Same(Tool.Used(1030, 'Nei'), 'false|true');
    end;

    [Test]
    procedure Evaluate_German_NorwegianNo()
    begin
        Tool.Same(Tool.Used(1031, 'Nei'), 'true|false');
    end;

    [Test]
    procedure Evaluate_French_Empty()
    begin
        Tool.Same(Tool.Used(1036, ''), 'false|true');
    end;

    [Test]
    procedure Evaluate_Norwegian_UpperCaseYes()
    begin
        Tool.Same(Tool.Used(1044, 'JA'), 'true|true');
    end;

    [Test]
    procedure Evaluate_Swedish_Zero()
    begin
        Tool.Same(Tool.Used(1053, '0'), 'true|false');
    end;

    [Test]
    procedure Evaluate_Local_Label()
    var
        B: Boolean;
        Word: Label 'Sand', Locked = true;
    begin
        GlobalLanguage(1044);
        B := true;
        if Evaluate(B, Word) then;
        Tool.Same(Format(B, 0, 9), 'true');
    end;

    [Test]
    procedure Evaluate_Local_BoundedText()
    var
        B: Boolean;
        Ok: Boolean;
        Word: Text[50];
    begin
        Word := 'Falsk';
        GlobalLanguage(1044);
        B := true;
        Ok := Evaluate(B, Word);
        Tool.Same(Format(Ok, 0, 9) + Format(B, 0, 9), 'falsetrue');
    end;

    [Test]
    procedure Evaluate_VarParameterBoundToField()
    var
        Row: Record "BW Row";
    begin
        Row.Active := true;
        GlobalLanguage(1053);
        Tool.Same(Tool.ByVar(Row.Active, '0'), 'true|false');
    end;

    [Test]
    procedure Statement_Norwegian_Maybe()
    begin
        Tool.Same(Tool.Statement(1044, 'Maybe'), 'Verdien Maybe kan ikke evalueres til typen Boolean.|Evaluate');
    end;

    [Test]
    procedure Statement_Swedish_Maybe()
    begin
        Tool.Same(Tool.Statement(1053, 'Maybe'), 'Det går inte att utvärdera värdet Maybe till typen Boolean.|Evaluate');
    end;

    [Test]
    procedure Statement_Danish_Maybe()
    begin
        Tool.Same(Tool.Statement(1030, 'Maybe'), 'Værdien "Maybe" kan ikke evalueres til typen Boolean.|Evaluate');
    end;

    [Test]
    procedure Format_Norwegian_False()
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(false), 'Nei');
    end;

    [Test]
    procedure Format_Swedish_FalseLength()
    begin
        GlobalLanguage(1053);
        Tool.Same('[' + Format(false, 6) + '][' + Format(false, -6) + '][' + Format(false, 2) + ']', '[Nej   ][Nej][Ne]');
    end;

    [Test]
    procedure Format_Norwegian_NumberOne()
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(true, 0, 1) + Format(false, 0, 1), 'JaNei');
    end;

    [Test]
    procedure Format_Norwegian_Field()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(Row.Active), 'Nei');
    end;

    [Test]
    procedure Format_Norwegian_Variant()
    var
        V: Variant;
    begin
        V := false;
        GlobalLanguage(1044);
        Tool.Same(Format(V), 'Nei');
    end;

    [Test]
    procedure SetFilter_Danish_LowerCase()
    var
        Row: Record "BW Row";
    begin
        Tool.Seed();
        GlobalLanguage(1030);
        Row.SetFilter(Active, 'ja');
        Tool.Same(Row.GetFilter(Active) + Format(Row.Count(), 0, 9), 'Ja1');
    end;

    [Test]
    procedure SetFilter_Danish_Both()
    var
        Row: Record "BW Row";
    begin
        Tool.Seed();
        GlobalLanguage(1030);
        Row.SetFilter(Active, 'Ja|Nej');
        Tool.Same(Row.GetFilter(Active) + Format(Row.Count(), 0, 9), 'Ja|Nej2');
    end;

    [Test]
    procedure SetFilter_Norwegian_OwnNo()
    var
        Row: Record "BW Row";
    begin
        Tool.Seed();
        GlobalLanguage(1044);
        Row.SetFilter(Active, 'Nei');
        Tool.Same(Row.GetFilter(Active) + Format(Row.Count(), 0, 9), 'Nei1');
    end;

    [Test]
    procedure SetFilter_Norwegian_DanishNoInOr()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        asserterror Row.SetFilter(Active, 'Ja|Nej');
        Tool.Same(GetLastErrorText(), 'Filteret Ja|Nej er ikke gyldig for feltet Active i tabellen BW Row. Verdien Nej kan ikke evalueres til typen Boolean.');
    end;

    [Test]
    procedure SetFilter_Swedish_Both()
    var
        Row: Record "BW Row";
    begin
        Tool.Seed();
        GlobalLanguage(1053);
        Row.SetFilter(Active, 'Ja|Nej');
        Tool.Same(Row.GetFilter(Active) + Format(Row.Count(), 0, 9), 'Ja|Nej2');
    end;

    [Test]
    procedure SetFilter_Swedish_Foreign()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1053);
        asserterror Row.SetFilter(Active, 'Sand');
        Tool.Same(GetLastErrorText(), 'Filtret Sand är inte giltigt för fältet Active i tabellen BW Row. Det går inte att utvärdera värdet Sand till typen Boolean.');
    end;

    [Test]
    procedure GetFilter_Norwegian_SetRange()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilter(Active), 'Nei');
    end;

    [Test]
    procedure GetFilter_Swedish_Placeholder()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1053);
        Row.SetFilter(Active, '%1', false);
        Tool.Same(Row.GetFilter(Active), 'Nej');
    end;

    [Test]
    procedure GetFilter_Swedish_PlaceholderBoth()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1053);
        Row.SetFilter(Active, '%1|%2', true, false);
        Tool.Same(Row.GetFilter(Active), 'Ja|Nej');
    end;

    [Test]
    procedure GetFilter_Norwegian_FlowFilter()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange("Flag Filter", false);
        Tool.Same(Row.GetFilter("Flag Filter"), 'Nei');
    end;

    [Test]
    procedure GetFilter_Norwegian_CopyFilters()
    var
        Row: Record "BW Row";
        Copy: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, false);
        Copy.CopyFilters(Row);
        Tool.Same(Copy.GetFilter(Active), 'Nei');
    end;

    [Test]
    procedure GetFilter_Norwegian_OtherFieldFilteredToo()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Other, true);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilter(Active), 'Nei');
    end;
}

codeunit 50111 "BW Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Format_Norwegian_True()
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(true) + Format(true, 0, 2) + Format(false, 0, 9), 'Ja1false');
    end;

    [Test]
    procedure StrSubstNo_Norwegian_True()
    begin
        GlobalLanguage(1044);
        Tool.Same(StrSubstNo('%1', true), 'Ja');
    end;

    [Test]
    procedure Evaluate_Danish_Global_OwnNo()
    begin
        Tool.Same(Tool.IntoGlobal(1030, 'Nej'), 'ok|false');
    end;

    [Test]
    procedure Evaluate_Norwegian_Global_OwnNo()
    begin
        Tool.Same(Tool.IntoGlobal(1044, 'Nei'), 'ok|false');
    end;

    [Test]
    procedure Evaluate_Danish_FormatNine()
    var
        B: Boolean;
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Ok := Evaluate(B, 'Ja', 9);
        Tool.Same(Format(Ok, 0, 9), 'false');
    end;

    [Test]
    procedure Evaluate_Dutch_Local()
    begin
        Tool.Same(Tool.Used(1043, 'Nee'), 'true|false');
    end;

    [Test]
    procedure Evaluate_English_Local()
    begin
        Tool.Same(Tool.Used(1033, 'Nei') + Tool.Used(1033, 'No'), 'false|truetrue|false');
    end;

    [Test]
    procedure SetFilter_German_Both()
    var
        Row: Record "BW Row";
    begin
        Tool.Seed();
        GlobalLanguage(1031);
        Row.SetFilter(Active, 'Ja|Nein');
        Tool.Same(Row.GetFilter(Active), 'Ja|Nein');
    end;

    [Test]
    procedure GetFilter_Danish_SetRange()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1030);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilter(Active), 'Nej');
    end;

    [Test]
    procedure GetFilter_Norwegian_True()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, true);
        Tool.Same(Row.GetFilter(Active), 'Ja');
    end;

    [Test]
    procedure GetView_Norwegian_False()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, false);
        Tool.Same(CopyStr(Row.GetView(), StrPos(Row.GetView(), 'WHERE')), 'WHERE(Active=FILTER(false))');
    end;
}

codeunit 50120 "BW R Evaluate_Danish_LowerCas"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Danish_LowerCaseForeign()
    begin
        Tool.Used(1030, 'nei');
    end;
}

codeunit 50121 "BW R Evaluate_German_Prefix"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_German_Prefix()
    begin
        Tool.Used(1031, 'Ne');
    end;
}

codeunit 50122 "BW R Evaluate_Danish_UsedMayb"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Danish_UsedMaybe()
    begin
        Tool.Used(1030, 'Maybe');
    end;
}

codeunit 50123 "BW R Evaluate_Norwegian_Blank"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Norwegian_Blanks()
    begin
        Tool.Used(1044, ' Ja ');
    end;
}

codeunit 50124 "BW R Evaluate_Dutch_Norwegian"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Dutch_NorwegianNo()
    begin
        Tool.Used(1043, 'Nei');
    end;
}

codeunit 50125 "BW R Evaluate_Danish_Global"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Danish_Global()
    begin
        Tool.IntoGlobal(1030, 'Nei');
    end;
}

codeunit 50126 "BW R Evaluate_Norwegian_Field"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Norwegian_Field()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        if Evaluate(Row.Active, 'JA') then;
    end;
}

codeunit 50127 "BW R Evaluate_Norwegian_Array"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Norwegian_ArrayElement()
    var
        B: array[2] of Boolean;
    begin
        GlobalLanguage(1044);
        if Evaluate(B[1], 'JA') then;
    end;
}

codeunit 50128 "BW R Evaluate_Norwegian_Expli"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Norwegian_ExplicitZero()
    var
        B: Boolean;
    begin
        GlobalLanguage(1044);
        if Evaluate(B, 'JA', 0) then;
    end;
}

codeunit 50129 "BW R Evaluate_Norwegian_CodeS"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Evaluate_Norwegian_CodeSource()
    var
        B: Boolean;
        C: Code[10];
    begin
        C := 'JA';
        GlobalLanguage(1044);
        if Evaluate(B, C) then;
    end;
}

codeunit 50130 "BW R Statement_Danish_Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Danish_Empty()
    begin
        Tool.Statement(1030, '');
    end;
}

codeunit 50131 "BW R Statement_Norwegian_Empt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Norwegian_Empty()
    begin
        Tool.Statement(1044, '');
    end;
}

codeunit 50132 "BW R Format_Norwegian_NumberO"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Format_Norwegian_NumberOneLength()
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(false, 6, 1), '');
    end;
}

codeunit 50133 "BW R Format_Norwegian_String"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Format_Norwegian_String()
    begin
        GlobalLanguage(1044);
        Tool.Same(Format(false, 0, '<Text>'), '');
    end;
}

codeunit 50134 "BW R StrSubstNo_Norwegian_Fal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure StrSubstNo_Norwegian_False()
    begin
        GlobalLanguage(1044);
        Tool.Same(StrSubstNo('%1', false), '');
    end;
}

codeunit 50135 "BW R SetFilter_Danish_UpperCa"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Danish_UpperCase()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1030);
        Row.SetFilter(Active, 'JA');
    end;
}

codeunit 50136 "BW R SetFilter_Danish_OtherOr"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Danish_OtherOrder()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1030);
        Row.SetFilter(Active, 'Nej|Ja');
    end;
}

codeunit 50137 "BW R SetFilter_Norwegian_NotE"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Norwegian_NotEqual()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetFilter(Active, '<>Nei');
    end;
}

codeunit 50138 "BW R SetFilter_Norwegian_Fiel"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Norwegian_FieldRef()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        GlobalLanguage(1044);
        RecRef.Open(Database::"BW Row");
        FldRef := RecRef.Field(2);
        FldRef.SetFilter('Nei');
    end;
}

codeunit 50139 "BW R SetFilter_Norwegian_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Norwegian_Temporary()
    var
        Row: Record "BW Row" temporary;
    begin
        GlobalLanguage(1044);
        Row.SetFilter(Active, 'Nei');
    end;
}

codeunit 50140 "BW R SetFilter_Norwegian_Grou"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure SetFilter_Norwegian_Group2()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.FilterGroup(2);
        Row.SetFilter(Active, 'Nei');
    end;
}

codeunit 50141 "BW R GetFilter_Norwegian_SetU"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_SetUnderEnglish()
    var
        Row: Record "BW Row";
    begin
        Row.SetRange(Active, false);
        GlobalLanguage(1044);
        Tool.Same(Row.GetFilter(Active), '');
    end;
}

codeunit 50142 "BW R GetFilter_Norwegian_NotE"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_NotEqual()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetFilter(Active, '<>%1', false);
        Tool.Same(Row.GetFilter(Active), '');
    end;
}

codeunit 50143 "BW R GetFilter_Norwegian_Both"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_Both()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetFilter(Active, '%1|%2', true, false);
        Tool.Same(Row.GetFilter(Active), '');
    end;
}

codeunit 50144 "BW R GetFilter_Norwegian_Grou"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_Group2()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.FilterGroup(2);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilter(Active), '');
    end;
}

codeunit 50145 "BW R GetFilter_Norwegian_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_Temporary()
    var
        Row: Record "BW Row" temporary;
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilter(Active), '');
    end;
}

codeunit 50146 "BW R GetFilter_Norwegian_Fiel"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilter_Norwegian_FieldRef()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        GlobalLanguage(1044);
        RecRef.Open(Database::"BW Row");
        FldRef := RecRef.Field(2);
        FldRef.SetRange(false);
        Tool.Same(FldRef.GetFilter(), '');
    end;
}

codeunit 50147 "BW R GetFilters_Norwegian"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure GetFilters_Norwegian()
    var
        Row: Record "BW Row";
    begin
        GlobalLanguage(1044);
        Row.SetRange(Active, false);
        Tool.Same(Row.GetFilters(), '');
    end;
}

codeunit 50160 "BW W rwegian_Global_EnglishNo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Norwegian_Global_EnglishNo()
    begin
        Tool.StatementIntoGlobal(1044, 'No');
    end;
}

codeunit 50161 "BW W wedish_Global_EnglishYes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Swedish_Global_EnglishYes()
    begin
        Tool.StatementIntoGlobal(1053, 'yes');
    end;
}

codeunit 50162 "BW W rwegian_UpperCaseEnglish"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Norwegian_UpperCaseEnglish()
    begin
        Tool.Statement(1044, 'NO');
    end;
}

report 50103 "BW Region Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'de-DE';
        Tool.Same(Format(false), '');
    end;

    var
        Tool: Codeunit "BW Tool";
}

codeunit 50148 "BW R Format_Norwegian_Region"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format_Norwegian_ReportRegion()
    begin
        GlobalLanguage(1044);
        Report.Run(50103, false);
    end;
}

codeunit 50163 "BW St_Norwegian_EnglishNo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Norwegian_EnglishNo()
    begin
        Tool.Same(Tool.Statement(1044, 'No'), 'Verdien No kan ikke evalueres til typen Boolean.|Evaluate');
    end;
}

codeunit 50164 "BW St_Swedish_EnglishYes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Swedish_EnglishYes()
    begin
        Tool.Same(Tool.Statement(1053, 'yes'), 'Det går inte att utvärdera värdet yes till typen Boolean.|Evaluate');
    end;
}

codeunit 50149 "BW R St_Norwegian_OwnNo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tool: Codeunit "BW Tool";

    [Test]
    procedure Statement_Norwegian_OwnNo()
    begin
        Tool.Same(Tool.Statement(1044, 'Nei'), 'ok|false');
    end;
}

report 50104 "BW Language Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
        }
    }

    trigger OnPreReport()
    var
        Row: Record "BW Row";
        B: Boolean;
    begin
        CurrReport.Language := 1033;
        Row.SetRange(Active, false);
        Got := Row.GetFilter(Active);
        B := true;
        Evaluate(B, 'No');
        Got += '|' + Format(B, 0, 9);
        Error('got [%1]', Got);
    end;

    var
        Got: Text;
}

report 50105 "BW Region Filter Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
        }
    }

    trigger OnPreReport()
    var
        Row: Record "BW Row";
    begin
        CurrReport.FormatRegion := 'sv-SE';
        Row.SetRange(Active, false);
        Error('got [%1]', Row.GetFilter(Active));
    end;
}

codeunit 50165 "BW Kept Report Language"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetFilter_Norwegian_ReportLanguageEnglish()
    begin
        GlobalLanguage(1044);
        asserterror Report.Run(50104, false);
        if GetLastErrorText() <> 'got [No|false]' then
            Error('%1', GetLastErrorText());
    end;
}

codeunit 50166 "BW R GetFilter_ReportRegion"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetFilter_Norwegian_ReportRegion()
    begin
        GlobalLanguage(1044);
        asserterror Report.Run(50105, false);
        Error('%1', GetLastErrorText());
    end;
}
