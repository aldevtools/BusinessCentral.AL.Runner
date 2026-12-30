// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfield/testfield-setvalue-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Probe Observer (codeunit 69160); the objects of TestPageClockRouteObjects.al
// Area: the routes a clock or date text can take into a Time, DateTime or Date field (al-runner 12364, 12608). Session language 1033.
// Facts:
//   - SetValue and Value := read the same texts the same way on a card field, a list repeater, a ListPart repeater, a page variable and a
//     report request page control. Only the refusal of a card field ends with "(Select Refresh to discard errors)".
//   - A Time control accepts 12/19/21 as 12:19:21 and 2021-12-19 as 20:21:12.19. It refuses 12.34. and 25:00.
//   - A DateTime control accepts one, two or three blanks between the date and the clock text, and every clock form a Time control accepts.
//   - 1/1/0001 0 is a blank DateTime. 1/1/0002 0 is accepted by the control and validated; a table field cannot store it: closing the page raises.
//   - Lookup() on a request page control whose OnLookup returns a text is refused for every text, without a reason; from 20 characters on the
//     message shows the first and last 8 characters.
//   - Record.Validate with a Variant, FieldRef.Validate and FieldRef.Value := never read a Text or Code into a Date, Time or DateTime field:
//     they raise the conversion error of the BC version, the field keeps its value and OnValidate does not run.
//   - Record.Validate with a Text or Code argument for such a field does not compile (AL0193).
// Each TestPage observation is one cell: the refusal (empty when accepted), S = the stored value of the table field (table places only),
// V = what the validate trigger saw and C = the text of the control.
// Not measured: Lookup() on a Time or DateTime control of a card, list, part or page variable with an OnLookup trigger: BC raises a .NET
//   InvalidCastException (String to DateTime) that AL cannot trap, asserterror included, so no test can assert it. Other session languages.
// Probe: measured on BC 27.5 and 28.5; the values were observed on BC, never guessed.
// BC versions: 27.5+

codeunit 94278 "CTX Clock Route Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Place: Text;
        Route: Text;
        IsDT: Boolean;
        CurTxt: Text;
        Res: Text;
        Ctl: Text;

    local procedure Err(): Text
    var
        S: Text;
    begin
        S := 'E ' + GetLastErrorCode() + ': ' + GetLastErrorText();
        ClearLastError();
        exit(S);
    end;

    [TryFunction]
    local procedure TryCard(var P: TestPage "CTX Clock Route Card")
    begin
        if Route = 'set' then begin
            if IsDT then P.DT.SetValue(CurTxt) else P.T.SetValue(CurTxt);
        end else
            if IsDT then P.DT.Value := CurTxt else P.T.Value := CurTxt;
    end;

    [TryFunction]
    local procedure TryList(var P: TestPage "CTX Clock Route List")
    begin
        if Route = 'set' then begin
            if IsDT then P.DT.SetValue(CurTxt) else P.T.SetValue(CurTxt);
        end else
            if IsDT then P.DT.Value := CurTxt else P.T.Value := CurTxt;
    end;

    [TryFunction]
    local procedure TryPart(var P: TestPage "CTX Clock Route Host")
    begin
        if Route = 'set' then begin
            if IsDT then P.Sub.DT.SetValue(CurTxt) else P.Sub.T.SetValue(CurTxt);
        end else
            if IsDT then P.Sub.DT.Value := CurTxt else P.Sub.T.Value := CurTxt;
    end;

    [TryFunction]
    local procedure TryVars(var P: TestPage "CTX Clock Route Vars")
    begin
        if Route = 'set' then begin
            if IsDT then P.GDT.SetValue(CurTxt) else P.GT.SetValue(CurTxt);
        end else
            if IsDT then P.GDT.Value := CurTxt else P.GT.Value := CurTxt;
    end;

    [TryFunction]
    local procedure TryRequest(var P: TestRequestPage "CTX Clock Route Request")
    begin
        case Route of
            'set':
                if IsDT then P.GDT.SetValue(CurTxt) else P.GT.SetValue(CurTxt);
            'assign':
                if IsDT then P.GDT.Value := CurTxt else P.GT.Value := CurTxt;
            'lookup':
                if IsDT then P.GDT.Lookup() else P.GT.Lookup();
        end;
    end;

    [RequestPageHandler]
    procedure RequestHandler(var P: TestRequestPage "CTX Clock Route Request")
    begin
        if not TryRequest(P) then
            Res := Err()
        else
            if IsDT then
                Ctl := P.GDT.Value()
            else
                Ctl := P.GT.Value();
        P.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryCloseCard(var P: TestPage "CTX Clock Route Card")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryCloseList(var P: TestPage "CTX Clock Route List")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryCloseHost(var P: TestPage "CTX Clock Route Host")
    begin
        P.Close();
    end;

    local procedure TablePlace(): Boolean
    begin
        exit(Place in ['card', 'list', 'part']);
    end;

    local procedure Cell(Txt: Text): Text
    var
        Rec: Record "CTX Clock Route";
        Log: Codeunit "CTX Clock Route Log";
        Card: TestPage "CTX Clock Route Card";
        List: TestPage "CTX Clock Route List";
        Host: TestPage "CTX Clock Route Host";
        Vars: TestPage "CTX Clock Route Vars";
        Params: Text;
    begin
        if TablePlace() then begin
            Rec.DeleteAll();
            Rec."Code" := 'X';
            Rec.T := 010101T;
            Rec.DT := CreateDateTime(DMY2Date(1, 1, 2024), 010101T);
            Rec.Insert();
        end;
        Log.Reset(Txt);
        CurTxt := Txt;
        Res := '';
        Ctl := '';
        case Place of
            'card':
                begin
                    Card.OpenEdit();
                    Card.GoToRecord(Rec);
                    if not TryCard(Card) then
                        Res := Err()
                    else
                        if IsDT then Ctl := Card.DT.Value() else Ctl := Card.T.Value();
                    if not TryCloseCard(Card) then
                        Res += ' CLOSE:' + Err();
                end;
            'list':
                begin
                    List.OpenEdit();
                    List.GoToRecord(Rec);
                    if not TryList(List) then
                        Res := Err()
                    else
                        if IsDT then Ctl := List.DT.Value() else Ctl := List.T.Value();
                    if not TryCloseList(List) then
                        Res += ' CLOSE:' + Err();
                end;
            'part':
                begin
                    Host.OpenEdit();
                    Host.Sub.GoToRecord(Rec);
                    if not TryPart(Host) then
                        Res := Err()
                    else
                        if IsDT then Ctl := Host.Sub.DT.Value() else Ctl := Host.Sub.T.Value();
                    if not TryCloseHost(Host) then
                        Res += ' CLOSE:' + Err();
                end;
            'variable':
                begin
                    Vars.OpenEdit();
                    if not TryVars(Vars) then
                        Res := Err()
                    else
                        if IsDT then Ctl := Vars.GDT.Value() else Ctl := Vars.GT.Value();
                    Vars.Close();
                end;
            'request':
                Params := Report.RunRequestPage(Report::"CTX Clock Route Request");
        end;
        if TablePlace() then begin
            Rec.Get('X');
            if IsDT then
                Res += ' S=' + Log.ShowDT(Rec.DT)
            else
                Res += ' S=' + Log.Show(Rec.T);
        end;
        exit(Res + ' V=' + Log.Get() + ' C=' + Ctl);
    end;

    local procedure FieldName(): Text
    begin
        case true of
            (Place in ['variable', 'request']) and IsDT:
                exit('GDT');
            Place in ['variable', 'request']:
                exit('GT');
            IsDT:
                exit('DT');
        end;
        exit('T');
    end;

    local procedure Unchanged(): Text
    begin
        if not TablePlace() then
            exit('');
        if IsDT then
            exit(' S=2024-01-01  1:01:01');
        exit(' S= 1:01:01');
    end;

    // The same expectation for SetValue and for Value :=.
    local procedure Both(Txt: Text; Expected: Text)
    var
        Name: Text;
    begin
        Route := 'set';
        Name := Place + ' set ' + Txt;
        Observer.Observe(Name, Cell(Txt));
        Observer.Expect(Name, Expected);
        Route := 'assign';
        Name := Place + ' assign ' + Txt;
        Observer.Observe(Name, Cell(Txt));
        Observer.Expect(Name, Expected);
    end;

    // An accepted text: Seen is what the validate trigger saw, Stored what a table field holds afterwards, CtlText the text of the control.
    local procedure Accepted(Txt: Text; Seen: Text; Stored: Text; CtlText: Text)
    var
        S: Text;
    begin
        if TablePlace() then
            S := ' S=' + Stored;
        Both(Txt, S + ' V=[' + Seen + '] C=' + CtlText);
    end;

    local procedure Refused(Txt: Text; Reason: Text)
    var
        Suffix: Text;
    begin
        if Place = 'card' then
            Suffix := ' (Select Refresh to discard errors)';
        Both(Txt, StrSubstNo(
            'E TestValidation: Validation error for Field: %1,  Message = ''Your entry of ''%2'' is not an acceptable value for ''%1''. %3%4''',
            FieldName(), Txt, Reason, Suffix) + Unchanged() + ' V= C=');
    end;

    local procedure NotA(Txt: Text; TypeName: Text)
    begin
        Refused(Txt, StrSubstNo('The value "%1" can''t be evaluated into type %2.', Txt, TypeName));
    end;

    local procedure TimeCells(NewPlace: Text)
    var
        Lang: Integer;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Place := NewPlace;
        IsDT := false;
        Accepted('12:34', '12:34:00', '12:34:00', '12:34:00 PM');
        Accepted('12.34', '12:34:00', '12:34:00', '12:34:00 PM');
        NotA('12.34.', 'Time');
        Accepted('9', ' 9:00:00', ' 9:00:00', '9:00:00 AM');
        Accepted('1234', '12:34:00', '12:34:00', '12:34:00 PM');
        Accepted('12:34:56.789', '12:34:56.789', '12:34:56.79', '12:34:56 PM');
        Accepted('5:06 P', '17:06:00', '17:06:00', '5:06:00 PM');
        Accepted('12/19/21', '12:19:21', '12:19:21', '12:19:21 PM');
        Accepted('2021-12-19', '20:21:12.19', '20:21:12.19', '8:21:12 PM');
        NotA('25:00', 'Time');
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    // A DateTime control given a clock or date text with no date before it.
    local procedure BareCells(NewPlace: Text)
    var
        Lang: Integer;
        Nine: Date;
        NineISO: Text;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Place := NewPlace;
        IsDT := true;
        Refused('12:34', 'The date is not valid.');
        NotA('12.34', 'DateTime');
        NotA('12.34.', 'DateTime');
        // 9 is a day of the work date's month.
        Nine := DMY2Date(9, Date2DMY(WorkDate(), 2), Date2DMY(WorkDate(), 3));
        NineISO := Format(Nine, 0, '<Year4>-<Month,2>-<Day,2>') + '  0:00:00';
        Accepted('9', NineISO, NineISO,
            StrSubstNo('%1/%2/%3 12:00 AM', Date2DMY(Nine, 2), Date2DMY(Nine, 1), Format(Date2DMY(Nine, 3), 0, 9)));
        NotA('1234', 'DateTime');
        Refused('12:34:56.789', 'The date is not valid.');
        NotA('5:06 P', 'DateTime');
        Accepted('12/19/21', '2021-12-19  0:00:00', '2021-12-19  0:00:00', '12/19/2021 12:00 AM');
        Accepted('2021-12-19', '2021-12-19  0:00:00', '2021-12-19  0:00:00', '12/19/2021 12:00 AM');
        NotA('25:00', 'DateTime');
        Accepted('1/1/0001 0', '0DT', '0DT', '');
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    local procedure AfterDate(Clock: Text; SeenTime: Text; StoredTime: Text; CtlTime: Text)
    var
        Blanks: Text;
    begin
        foreach Blanks in Separators() do
            Accepted('03/05/25' + Blanks + Clock, '2025-03-05 ' + SeenTime,'2025-03-05 ' + StoredTime, '3/5/2025 ' + CtlTime);
    end;

    local procedure AfterDateRefused(Clock: Text)
    var
        Blanks: Text;
    begin
        foreach Blanks in Separators() do
            NotA('03/05/25' + Blanks + Clock, 'DateTime');
    end;

    local procedure Separators() L: List of [Text]
    begin
        L.Add(' ');
        L.Add('  ');
        L.Add('   ');
    end;

    local procedure DateAndClockCells(NewPlace: Text)
    var
        Lang: Integer;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Place := NewPlace;
        IsDT := true;
        AfterDate('12:34', '12:34:00', '12:34:00', '12:34 PM');
        AfterDate('12.34', '12:34:00', '12:34:00', '12:34 PM');
        AfterDateRefused('12.34.');
        AfterDate('9', ' 9:00:00', ' 9:00:00', '9:00 AM');
        AfterDate('1234', '12:34:00', '12:34:00', '12:34 PM');
        AfterDate('12:34:56.789', '12:34:56.789', '12:34:56.79', '12:34 PM');
        AfterDate('5:06 P', '17:06:00', '17:06:00', '5:06 PM');
        AfterDate('12/19/21', '12:19:21', '12:19:21', '12:19 PM');
        AfterDate('2021-12-19', '20:21:12.19', '20:21:12.19', '8:21 PM');
        AfterDateRefused('25:00');
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    // The second year: a table field cannot store it, a variable holds it.
    local procedure YearTwo(NewPlace: Text)
    var
        Lang: Integer;
        Expected: Text;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Place := NewPlace;
        IsDT := true;
        if TablePlace() then
            Expected := ' CLOSE:E TestWrapped: Cannot write the value 01/01/0002 12:00 AM to the field DT in the table CTX Clock Route' +
                ' because the value is either too long or the content is invalid. S=2024-01-01  1:01:01';
        Both('1/1/0002 0', Expected + ' V=[0002-01-01  0:00:00] C=1/1/0002 12:00 AM');
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    local procedure LookupCell(Txt: Text)
    var
        Shown: Text;
        Name: Text;
    begin
        Route := 'lookup';
        Shown := Txt;
        if StrLen(Txt) >= 20 then
            Shown := CopyStr(Txt, 1, 8) + '...' + CopyStr(Txt, StrLen(Txt) - 7);
        Name := 'request lookup ' + FieldName() + ' ' + Txt;
        Observer.Observe(Name, Cell(Txt));
        Observer.Expect(Name, StrSubstNo(
            'E TestValidation: Validation error for Field: %1,  Message = ''Your entry of ''%2'' is not an acceptable value for ''%1''.'' V= C=',
            FieldName(), Shown));
    end;

    local procedure ClockTexts() L: List of [Text]
    begin
        L.Add('12:34');
        L.Add('12.34');
        L.Add('12.34.');
        L.Add('9');
        L.Add('1234');
        L.Add('12:34:56.789');
        L.Add('5:06 P');
        L.Add('12/19/21');
        L.Add('2021-12-19');
        L.Add('25:00');
    end;

    [Test]
    procedure CardField_TimeTexts()
    begin
        TimeCells('card');
    end;

    [Test]
    procedure ListRepeater_TimeTexts()
    begin
        TimeCells('list');
    end;

    [Test]
    procedure ListPartRepeater_TimeTexts()
    begin
        TimeCells('part');
    end;

    [Test]
    procedure PageVariable_TimeTexts()
    begin
        TimeCells('variable');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage_TimeTexts()
    begin
        TimeCells('request');
    end;

    [Test]
    procedure CardField_DateTimeTextsWithoutDate()
    begin
        BareCells('card');
    end;

    [Test]
    procedure ListRepeater_DateTimeTextsWithoutDate()
    begin
        BareCells('list');
    end;

    [Test]
    procedure ListPartRepeater_DateTimeTextsWithoutDate()
    begin
        BareCells('part');
    end;

    [Test]
    procedure PageVariable_DateTimeTextsWithoutDate()
    begin
        BareCells('variable');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage_DateTimeTextsWithoutDate()
    begin
        BareCells('request');
    end;

    [Test]
    procedure CardField_DateAndClockTexts()
    begin
        DateAndClockCells('card');
    end;

    [Test]
    procedure ListRepeater_DateAndClockTexts()
    begin
        DateAndClockCells('list');
    end;

    [Test]
    procedure ListPartRepeater_DateAndClockTexts()
    begin
        DateAndClockCells('part');
    end;

    [Test]
    procedure PageVariable_DateAndClockTexts()
    begin
        DateAndClockCells('variable');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage_DateAndClockTexts()
    begin
        DateAndClockCells('request');
    end;

    [Test]
    procedure CardField_YearTwo()
    begin
        YearTwo('card');
    end;

    [Test]
    procedure ListRepeater_YearTwo()
    begin
        YearTwo('list');
    end;

    [Test]
    procedure ListPartRepeater_YearTwo()
    begin
        YearTwo('part');
    end;

    [Test]
    procedure PageVariable_YearTwo()
    begin
        YearTwo('variable');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage_YearTwo()
    begin
        YearTwo('request');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage_LookupTextRefused()
    var
        Lang: Integer;
        Txt: Text;
        Blanks: Text;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Place := 'request';
        IsDT := false;
        foreach Txt in ClockTexts() do
            LookupCell(Txt);
        IsDT := true;
        foreach Txt in ClockTexts() do
            LookupCell(Txt);
        foreach Blanks in Separators() do
            foreach Txt in ClockTexts() do
                LookupCell('03/05/25' + Blanks + Txt);
        LookupCell('1/1/0001 0');
        LookupCell('1/1/0002 0');
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    // Record.Validate (only with a Variant), FieldRef.Validate and FieldRef.Value :=.
    [TryFunction]
    local procedure TryRecord(var Rec: Record "CTX Clock Route"; Target: Text; V: Variant)
    begin
        case Target of
            'Date':
                Rec.Validate(D, V);
            'Time':
                Rec.Validate(T, V);
            'DateTime':
                Rec.Validate(DT, V);
        end;
    end;

    [TryFunction]
    local procedure TryFieldRef(var FRef: FieldRef; Method: Text; Kind: Text; Txt: Text)
    var
        C: Code[50];
        V: Variant;
    begin
        C := CopyStr(Txt, 1, 50);
        if Kind = 'variant text' then
            V := Txt;
        if Kind = 'variant code' then
            V := C;
        if Method = 'FieldRef.Validate' then
            case Kind of
                'text':
                    FRef.Validate(Txt);
                'code':
                    FRef.Validate(C);
                else
                    FRef.Validate(V);
            end
        else
            case Kind of
                'text':
                    FRef.Value := Txt;
                'code':
                    FRef.Value := C;
                else
                    FRef.Value := V;
            end;
    end;

    local procedure RecordCell(Method: Text; Kind: Text; Target: Text; Txt: Text)
    var
        Rec: Record "CTX Clock Route";
        Log: Codeunit "CTX Clock Route Log";
        RecRef: RecordRef;
        FRef: FieldRef;
        V: Variant;
        C: Code[50];
        Outcome: Text;
        Name: Text;
        Expected: Text;
        CodeKind: Boolean;
        Same: Boolean;
    begin
        Rec.D := DMY2Date(1, 1, 2024);
        Rec.T := 010101T;
        Rec.DT := CreateDateTime(DMY2Date(1, 1, 2024), 010101T);
        Log.Reset('');
        C := CopyStr(Txt, 1, 50);
        CodeKind := Kind in ['code', 'variant code'];
        if Method = 'Record.Validate' then begin
            if CodeKind then
                V := C
            else
                V := Txt;
            if not TryRecord(Rec, Target, V) then
                Outcome := Err();
        end else begin
            RecRef.GetTable(Rec);
            case Target of
                'Date':
                    FRef := RecRef.Field(4);
                'Time':
                    FRef := RecRef.Field(2);
                'DateTime':
                    FRef := RecRef.Field(3);
            end;
            if not TryFieldRef(FRef, Method, Kind, Txt) then
                Outcome := Err();
            RecRef.SetTable(Rec);
        end;
        Same := (Rec.D = DMY2Date(1, 1, 2024)) and (Rec.T = 010101T) and (Rec.DT = CreateDateTime(DMY2Date(1, 1, 2024), 010101T));
#if BC28PLUS
        if CodeKind then
            Txt := C;
        if Target = 'Date' then
            Expected := 'E Evaluate:Conversion: The format of the Date ''' + Txt + ''' does not match your device''s date settings.\\' +
                'Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). ' +
                'Alternatively, you can always use the format ''yyyy-mm-dd''.'
        else
            Expected := StrSubstNo('E Evaluate:Conversion: The value "%1" can''t be evaluated into type %2.', Txt, Target);
#else
        if CodeKind then
            Expected := 'E Conversion: Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavCode to System.DateTime.'
        else
            Expected := 'E Conversion: Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavText to System.DateTime.';
#endif
        Name := StrSubstNo('%1 %2 into %3: %4', Method, Kind, Target, Txt);
        Observer.Observe(Name, StrSubstNo('%1 unchanged=%2 V=%3', Outcome, Same, Log.Get()));
        Observer.Expect(Name, StrSubstNo('%1 unchanged=%2 V=', Expected, true));
    end;

    local procedure RecordCells(Method: Text; Target: Text)
    var
        Texts: List of [Text];
        Kinds: List of [Text];
        Kind: Text;
        Txt: Text;
        Lang: Integer;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1033);
        Texts.Add('12.34');
        Texts.Add('12:34');
        Texts.Add('2025-03-05');
        Texts.Add('2025-03-05T12:34:56Z');
        Texts.Add('03/05/25');
        Texts.Add('abc');
        if Method <> 'Record.Validate' then begin
            Kinds.Add('text');
            Kinds.Add('code');
        end;
        Kinds.Add('variant text');
        Kinds.Add('variant code');
        foreach Kind in Kinds do
            foreach Txt in Texts do
                RecordCell(Method, Kind, Target, Txt);
        Observer.Verify();
        GlobalLanguage(Lang);
    end;

    [Test]
    procedure RecordValidate_VariantText_IntoDate_Refused()
    begin
        RecordCells('Record.Validate', 'Date');
    end;

    [Test]
    procedure RecordValidate_VariantText_IntoTime_Refused()
    begin
        RecordCells('Record.Validate', 'Time');
    end;

    [Test]
    procedure RecordValidate_VariantText_IntoDateTime_Refused()
    begin
        RecordCells('Record.Validate', 'DateTime');
    end;

    [Test]
    procedure FieldRefValidate_Text_IntoDate_Refused()
    begin
        RecordCells('FieldRef.Validate', 'Date');
    end;

    [Test]
    procedure FieldRefValidate_Text_IntoTime_Refused()
    begin
        RecordCells('FieldRef.Validate', 'Time');
    end;

    [Test]
    procedure FieldRefValidate_Text_IntoDateTime_Refused()
    begin
        RecordCells('FieldRef.Validate', 'DateTime');
    end;

    [Test]
    procedure FieldRefValue_Text_IntoDate_Refused()
    begin
        RecordCells('FieldRef.Value', 'Date');
    end;

    [Test]
    procedure FieldRefValue_Text_IntoTime_Refused()
    begin
        RecordCells('FieldRef.Value', 'Time');
    end;

    [Test]
    procedure FieldRefValue_Text_IntoDateTime_Refused()
    begin
        RecordCells('FieldRef.Value', 'DateTime');
    end;
}
