// An operation of AL in the trigger after the one that set a region: it leaves the .NET culture, or puts it in the region of AL's own
// texts (corpus pull request 2908, DotNetReportCultureConversions.al). And places of a region's run beside them.
report 77340 "Nb Rc Op None"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Rec: Record Integer;
                Dn: DotNet NbRcDt;
                D: Decimal;
                Da: Date;
                I: Integer;
                S: Text;
            begin
                Da := 20230115D;
                case L.Operation() of
                    'StrSubstNo_Text':
                        begin
                            S := StrSubstNo('%1', 'a');
                        end;
                    'StrSubstNo_Integer':
                        begin
                            S := StrSubstNo('%1', 1);
                        end;
                    'ToText_Integer':
                        begin
                            S := I.ToText();
                        end;
                    'ToText_Date':
                        begin
                            S := Da.ToText();
                        end;
                    'GetPosition_NoNames':
                        begin
                            S := Rec.GetPosition(false);
                        end;
                    'CalcDate':
                        begin
                            Da := CalcDate('<1D>', 20230115D);
                        end;
                    'GetPosition':
                        begin
                            S := Rec.GetPosition();
                        end;
                    'SetRange':
                        begin
                            Rec.SetRange(Number, 1);
                        end;
                    'SetFilter':
                        begin
                            Rec.SetFilter(Number, '%1', 1);
                        end;
                    'FindFirst':
                        begin
                            if Rec.FindFirst() then;
                        end;
                    'FindSet_Next':
                        begin
                            if Rec.FindSet() then
                            if Rec.Next() = 0 then;
                        end;
                    'Get':
                        begin
                            if Rec.Get(1) then;
                        end;
                    'Count':
                        begin
                            I := Rec.Count();
                        end;
                    'FieldCaption':
                        begin
                            S := Rec.FieldCaption(Number);
                        end;
                    'Today_WorkDate':
                        begin
                            if Today() = WorkDate() then;
                        end;
                    'Round':
                        begin
                            D := Round(1.55, 0.1);
                        end;
                    'SelectStr_IncStr':
                        begin
                            S := SelectStr(1, IncStr('A1,b'));
                        end;
                    'GlobalLanguage':
                        begin
                            I := GlobalLanguage();
                        end;
                    'RegionRead':
                        begin
                            S := CurrReport.FormatRegion();
                        end;
                end;
                Dn := Dn.DateTime(2023, 1, 15);
                L.Note(Dn.ToString('d'));
            end;
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'de-DE';
    end;

    var
        L: Codeunit "Nb Rc Op Log";
}

report 77341 "Nb Rc Op De"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Rec: Record Integer;
                Dn: DotNet NbRcDt;
                D: Decimal;
                Da: Date;
                I: Integer;
                S: Text;
            begin
                Da := 20230115D;
                case L.Operation() of
                    'StrSubstNo_Text':
                        begin
                            S := StrSubstNo('%1', 'a');
                        end;
                    'StrSubstNo_Integer':
                        begin
                            S := StrSubstNo('%1', 1);
                        end;
                    'ToText_Integer':
                        begin
                            S := I.ToText();
                        end;
                    'ToText_Date':
                        begin
                            S := Da.ToText();
                        end;
                    'GetPosition_NoNames':
                        begin
                            S := Rec.GetPosition(false);
                        end;
                    'CalcDate':
                        begin
                            Da := CalcDate('<1D>', 20230115D);
                        end;
                    'GetPosition':
                        begin
                            S := Rec.GetPosition();
                        end;
                    'SetRange':
                        begin
                            Rec.SetRange(Number, 1);
                        end;
                    'SetFilter':
                        begin
                            Rec.SetFilter(Number, '%1', 1);
                        end;
                    'FindFirst':
                        begin
                            if Rec.FindFirst() then;
                        end;
                    'FindSet_Next':
                        begin
                            if Rec.FindSet() then
                            if Rec.Next() = 0 then;
                        end;
                    'Get':
                        begin
                            if Rec.Get(1) then;
                        end;
                    'Count':
                        begin
                            I := Rec.Count();
                        end;
                    'FieldCaption':
                        begin
                            S := Rec.FieldCaption(Number);
                        end;
                    'Today_WorkDate':
                        begin
                            if Today() = WorkDate() then;
                        end;
                    'Round':
                        begin
                            D := Round(1.55, 0.1);
                        end;
                    'SelectStr_IncStr':
                        begin
                            S := SelectStr(1, IncStr('A1,b'));
                        end;
                    'GlobalLanguage':
                        begin
                            I := GlobalLanguage();
                        end;
                    'RegionRead':
                        begin
                            S := CurrReport.FormatRegion();
                        end;
                end;
                Dn := Dn.DateTime(2023, 1, 15);
                L.Note(Dn.ToString('d'));
            end;
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'en-GB';
    end;

    var
        L: Codeunit "Nb Rc Op Log";
}

report 77344 "Nb Rc Op Place"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    trigger OnPreReport()
    var
        Dn: DotNet NbRcDt;
        SessionId: Integer;
    begin
        Dn := Dn.DateTime(2023, 1, 15);
        case L.Operation() of
            'language':
                CurrReport.Language := 1031;
            'globallanguage':
                GlobalLanguage(1036);
            'session':
                begin
                    StartSession(SessionId, Codeunit::"Nb Rc Op Session");
                    exit;
                end;
            'procedure':
                begin
                    SetGb();
                    exit;
                end;
        end;
        L.Note(Dn.ToString('d'));
    end;

    local procedure SetGb()
    var
        Dn: DotNet NbRcDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15);
        CurrReport.FormatRegion := 'en-GB';
        L.Note(Dn.ToString('d'));
    end;

    var
        L: Codeunit "Nb Rc Op Log";
}

codeunit 77342 "Nb Rc Op Log"
{
    SingleInstance = true;

    var
        Op: Text;
        Seen: Text;

    procedure Ask(Id: Integer; NewOp: Text): Text
    begin
        Op := NewOp;
        Seen := '';
        Report.Run(Id, false);
        exit(Seen);
    end;

    procedure Operation(): Text
    begin
        exit(Op);
    end;

    procedure Note(S: Text)
    begin
        Seen += S;
    end;
}

codeunit 77343 "Nb Rc Op Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Op Log";

    [Test]
    procedure Op_StrSubstNo_Text()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'StrSubstNo_Text'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'StrSubstNo_Text'), '15.01.2023');
    end;

    [Test]
    procedure Op_StrSubstNo_Integer()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'StrSubstNo_Integer'), '15.01.2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'StrSubstNo_Integer'), '15/01/2023');
    end;

    [Test]
    procedure Op_ToText_Integer()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'ToText_Integer'), '15.01.2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'ToText_Integer'), '15/01/2023');
    end;

    [Test]
    procedure Op_ToText_Date()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'ToText_Date'), '15.01.2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'ToText_Date'), '15/01/2023');
    end;

    [Test]
    procedure Op_CalcDate()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'CalcDate'), '15.01.2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'CalcDate'), '15/01/2023');
    end;

    [Test]
    procedure Op_GetPosition()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'GetPosition'), '15.01.2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'GetPosition'), '15/01/2023');
    end;

    [Test]
    procedure Op_SetRange()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'SetRange'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'SetRange'), '15.01.2023');
    end;

    [Test]
    procedure Op_SetFilter()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'SetFilter'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'SetFilter'), '15.01.2023');
    end;

    [Test]
    procedure Op_FindFirst()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'FindFirst'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'FindFirst'), '15.01.2023');
    end;

    [Test]
    procedure Op_FindSet_Next()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'FindSet_Next'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'FindSet_Next'), '15.01.2023');
    end;

    [Test]
    procedure Op_Get()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'Get'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'Get'), '15.01.2023');
    end;

    [Test]
    procedure Op_Count()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'Count'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'Count'), '15.01.2023');
    end;

    [Test]
    procedure Op_FieldCaption()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'FieldCaption'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'FieldCaption'), '15.01.2023');
    end;

    [Test]
    procedure Op_Today_WorkDate()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'Today_WorkDate'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'Today_WorkDate'), '15.01.2023');
    end;

    [Test]
    procedure Op_Round()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'Round'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'Round'), '15.01.2023');
    end;

    [Test]
    procedure Op_SelectStr_IncStr()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'SelectStr_IncStr'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'SelectStr_IncStr'), '15.01.2023');
    end;

    [Test]
    procedure Op_GlobalLanguage()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'GlobalLanguage'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'GlobalLanguage'), '15.01.2023');
    end;

    [Test]
    procedure Op_RegionRead()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'RegionRead'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'RegionRead'), '15.01.2023');
    end;

    [Test]
    procedure Place_Language1031()
    var
        S: Text;
    begin
        S := L.Ask(Report::"Nb Rc Op Place", 'language');
        F.Want(S, '15.01.2023');
    end;

    [Test]
    procedure Place_SetterInProcedure()
    var
        S: Text;
    begin
        S := L.Ask(Report::"Nb Rc Op Place", 'procedure');
        F.Want(S, '15/01/2023');
    end;

    [Test]
    procedure Place_GlobalLanguage1036()
    var
        S: Text;
    begin
        GlobalLanguage(1036);
        S := L.Ask(Report::"Nb Rc Op Place", 'none');
        GlobalLanguage(1033);
        F.Want(S, '15.01.2023');
    end;
}

table 77345 "Nb Rc Op Seen"
{
    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Seen; Text[50]) { }
    }
}

codeunit 77346 "Nb Rc Op Session"
{
    trigger OnRun()
    var
        Row: Record "Nb Rc Op Seen";
        Dn: DotNet NbRcDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        Row.Seen := CopyStr(Dn.ToString('d') + ' ' + Dn.ToString('t'), 1, 50);
        Row.Insert();
    end;
}

// Nobody measured these on BC. Each test expects main's text, .NET's own en-US one, which the runner keeps without a mark.
codeunit 77347 "Nb Rc Op Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled; // it starts a session

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Op Log";

    [Test]
    procedure Kept_GetPosition_NoNames()
    begin
        F.Want(L.Ask(Report::"Nb Rc Op None", 'GetPosition_NoNames'), '1/15/2023');
        F.Want(L.Ask(Report::"Nb Rc Op De", 'GetPosition_NoNames'), '1/15/2023');
    end;

    [Test]
    procedure Kept_GlobalLanguageInATrigger()
    var
        S: Text;
    begin
        S := L.Ask(Report::"Nb Rc Op Place", 'globallanguage');
        GlobalLanguage(1033);
        F.Want(S, '1/15/2023');
    end;

    [Test]
    procedure Kept_SessionFromATrigger()
    var
        Row: Record "Nb Rc Op Seen";
        Nnbsp: Text[1];
    begin
        if L.Ask(Report::"Nb Rc Op Place", 'session') = '' then;
        Row.Get(0);
        Nnbsp[1] := 8239;
        F.Want(Row.Seen, '1/15/2023 3:04' + Nnbsp + 'PM');
    end;
}
