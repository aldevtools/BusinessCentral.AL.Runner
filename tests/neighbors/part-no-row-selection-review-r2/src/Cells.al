table 50100 "LT R1B Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Doc; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Cust; Integer) { DataClassification = SystemMetadata; }
        field(4; Kind; Code[1]) { DataClassification = SystemMetadata; }
        field(5; Alt; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Doc, "Line No.") { Clustered = true; }
        key(Link; Cust) { }
        key(AltKey; Alt) { }
    }
}

codeunit 50100 "LT R1B Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;

    procedure Reset()
    begin
        Text.Clear();
    end;

    procedure Add(Line: Text)
    begin
        if Text.Length() > 0 then
            Text.Append(' ');
        Text.Append(Line);
    end;

    procedure Take() Result: Text
    begin
        Result := Text.ToText();
        Text.Clear();
    end;
}

// local object: the rows: N lines of customer 1 (document S1, Alt descending), one line of customer 2 and one of customer 0
codeunit 50101 "LT R1B Data"
{
    procedure Fill(Rows: Integer; HostRows: Boolean)
    var
        Row: Record "ALT Universal";
        i: Integer;
    begin
        Row.DeleteAll();
        Clean();
        if HostRows then
            for i := 1 to 2 do begin
                Row.Init();
                Row."Entry No." := i;
                Row.Insert();
            end;
        for i := 1 to Rows do
            Add(1, 'S1', i);
        Add(2, 'S9', 100);
        Add(0, 'S0', 101);
    end;

    local procedure Clean()
    var
        Line: Record "LT R1B Line";
    begin
        Line.DeleteAll();
    end;

    local procedure Add(Cust: Integer; DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "LT R1B Line";
    begin
        Line.Init();
        Line.Doc := DocNo;
        Line."Line No." := LineNo;
        Line.Cust := Cust;
        Line.Kind := 'S';
        Line.Alt := 200 - LineNo;
        Line.Insert();
    end;
}

// local object: the linked part of shape ALook; its properties and triggers are what is measured
page 50100 "LT R1B ALook P"
{
    PageType = ListPart;
    SourceTable = "LT R1B Line";
    SourceTableView = where(Kind = const('S'));
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CustNo; Rec.Cust) { ApplicationArea = All; }
                field(DocNo; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('pAct');
                end;
            }
        }
    }


    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F' + Which + ':' + Format(Found, 0, 2) + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '=' + Format(Moved) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;

    procedure Peek(): Integer
    begin
        Log.Add('pPeek');
        exit(Peeks);
    end;

    procedure Bump()
    begin
        Peeks += 1;
        Log.Add('pBump');
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R1B Line";
        Result: Text;
    begin
        CurrPage.SetSelectionFilter(Sel);
        Result := Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + '~' + Format(Sel.Count()) + '~' + Sel.GetFilters();
        exit(Result);
    end;

    var
        Log: Codeunit "LT R1B Log";
        Peeks: Integer;
}

// local object: the lookup host of shape ALook
page 50101 "LT R1B ALook H"
{
    PageType = ListPlus;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = true;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; Editable = false; }
                field(MenuCtl; Menu)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('hVal');
                    end;
                }
                field(Fld; Rec."Integer Field") { ApplicationArea = All; }
            }
            part(Lines; "LT R1B ALook P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('hAct');
                end;
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    procedure GetText(): Text
    var
        Line: Record "LT R1B Line";
    begin
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;

    var
        Log: Codeunit "LT R1B Log";
        Sub: Page "LT R1B ALook P";
        Menu: Integer;
        Got: Integer;
        Shown: Boolean;
        Refused: Boolean;
}

codeunit 50102 "LT R1B ALook Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R1B Log";
        Steps: List of [Text];
        Obs: Text;
        RowCount: Integer;

    local procedure StepDone(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Obs += Step + '[' + Log.Take() + '] '
        else
            Obs += Step + '![' + GetLastErrorText() + ' @ ' + Log.Take() + '] ';
        ClearLastError();
    end;

    local procedure Play(var Host: TestPage "LT R1B ALook H")
    var
        Step: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do
            case true of
                StrPos(Step, 'F:') = 1:
                    StepDone(Step, TryFilter(Host, CopyStr(Step, 3)));
                StrPos(Step, 'L:') = 1:
                    StepDone(Step, TryLine(Host, CopyStr(Step, 3)));
                Step = 'V':
                    ReadPart(Host);
                Step = 'H':
                    StepDone('H=' + Host.RowNo.Value(), true);
                Step = 'DEL':
                    DeleteFirst();
                (Step = 'FIRST') or (Step = 'NEXT') or (Step = 'PREV') or (Step = 'LAST') or (Step = 'GTK') or
                (Step = 'PE') or (Step = 'PV') or (Step = 'PEN') or (Step = 'PC') or (Step = 'NEW'):
                    DoCall(Host, Step);
                (Step = 'HACT') or (Step = 'PACT') or (Step = 'SFLD'):
                    HostCall(Host, Step);
                Step = 'M':
                    StepDone('M', TryMenu(Host));
                Step = 'ERR':
                    Error('boom');
                else
                    StepDone(Step, TryClose(Host, Step));
            end;
    end;

    local procedure DeleteFirst()
    var
        Line: Record "LT R1B Line";
    begin
        Line.Get('S1', 1);
        Line.Delete();
        StepDone('DEL', true);
    end;

    local procedure DoCall(var Host: TestPage "LT R1B ALook H"; Step: Text)
    var
        Res: Text;
        Ok: Boolean;
    begin
        Ok := TryCall(Host, Step, Res);
        StepDone(Step + '=' + Res, Ok);
    end;

    [TryFunction]
    local procedure TryCall(var Host: TestPage "LT R1B ALook H"; Step: Text; var Res: Text)
    begin
        case Step of
            'FIRST':
                Res := Format(Host.Lines.First(), 0, 2);
            'NEXT':
                Res := Format(Host.Lines.Next(), 0, 2);
            'PREV':
                Res := Format(Host.Lines.Previous(), 0, 2);
            'LAST':
                Res := Format(Host.Lines.Last(), 0, 2);
            'GTK':
                Res := Format(Host.Lines.GoToKey('S1', RowCount), 0, 2);
            'PE':
                Res := Format(Host.Lines.LineNo.Editable(), 0, 2);
            'PV':
                Res := Format(Host.Lines.LineNo.Visible(), 0, 2);
            'PEN':
                Res := Format(Host.Lines.LineNo.Enabled(), 0, 2);
            'PC':
                Res := Host.Lines.LineNo.Caption();
            'NEW':
                Host.Lines.New();
        end;
    end;

    local procedure HostCall(var Host: TestPage "LT R1B ALook H"; Step: Text)
    begin
        case Step of
            'HACT':
                Host.HostAct.Invoke();
            'PACT':
                Host.Lines.PartAct.Invoke();
            'SFLD':
                Host.Fld.SetValue(5);
        end;
        StepDone(Step, true);
    end;

    local procedure ReadPart(var Host: TestPage "LT R1B ALook H")
    var
        Value: Text;
        Ok: Boolean;
    begin
        Ok := TryRead(Host, Value);
        StepDone('V=' + Value, Ok);
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R1B ALook H")
    begin
        Play(Host);
    end;

    [PageHandler]
    procedure RunHandler(var Host: TestPage "LT R1B ALook H")
    begin
        Play(Host);
    end;

    [TryFunction]
    local procedure TryFilter(var Host: TestPage "LT R1B ALook H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter(Doc, Value);
    end;

    [TryFunction]
    local procedure TryLine(var Host: TestPage "LT R1B ALook H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter("Line No.", Value);
    end;

    [TryFunction]
    local procedure TryRead(var Host: TestPage "LT R1B ALook H"; var Value: Text)
    begin
        Value := Host.Lines.LineNo.Value();
    end;

    [TryFunction]
    local procedure TryMenu(var Host: TestPage "LT R1B ALook H")
    begin
        Host.MenuCtl.SetValue(1);
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "LT R1B ALook H"; Step: Text)
    begin
        if Step = 'OK' then
            Host.OK().Invoke()
        else
            Host.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryRunModal(var Host: Page "LT R1B ALook H"; var Result: Action)
    begin
        Result := Host.RunModal();
    end;

    [TryFunction]
    local procedure TryRun(var Host: Page "LT R1B ALook H")
    begin
        Host.Run();
    end;

    [TryFunction]
    local procedure TrySel(var Host: Page "LT R1B ALook H"; var Value: Text)
    begin
        Value := Host.SelText();
    end;

    [TryFunction]
    local procedure TryGet(var Host: Page "LT R1B ALook H"; var Value: Text)
    begin
        Value := Host.GetText();
    end;

    local procedure Run(Rows: Integer; Modal: Boolean; Script: Text): Text
    var
        Data: Codeunit "LT R1B Data";
        Row: Record "ALT Universal";
        Host: Page "LT R1B ALook H";
        Result: Action;
        Value: Text;
        Step: Text;
        Ok: Boolean;
    begin
        RowCount := Rows;
        Data.Fill(Rows, true);
        Log.Reset();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        if Row.Get(1) then
            Host.SetRecord(Row);
        Host.LookupMode(true);
        if Modal then begin
            Ok := TryRunModal(Host, Result);
            if Ok then
                Obs += 'result=' + Format(Result, 0, 9) + ' '
            else
                Obs += 'run![' + GetLastErrorText() + '] ';
        end else
            if not TryRun(Host) then
                Obs += 'run![' + GetLastErrorText() + '] ';
        ClearLastError();
        Obs += 'after[' + Log.Take() + '] ';
        Clear(Value);
        if TrySel(Host, Value) then
            Obs += 'sel{' + Value + '} '
        else
            Obs += 'sel!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Clear(Value);
        if TryGet(Host, Value) then
            Obs += 'get{' + Value + '} '
        else
            Obs += 'get!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Obs += 'sellog[' + Log.Take() + ']';
        exit(Obs);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_FIRSTok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,FIRST,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_NEXTok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,NEXT,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_PREVok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,PREV,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_HACTok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,HACT,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_PACTok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,PACT,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_Mok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,M,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_NEXTok_3()
    begin
        Error('O: %1', Run(3, true, 'F:S1,NEXT,OK'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_ALook_FIRSTca_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,FIRST,CA'));
    end;
}

// local object: the linked part of shape AEdit; its properties and triggers are what is measured
page 50102 "LT R1B AEdit P"
{
    PageType = ListPart;
    SourceTable = "LT R1B Line";
    SourceTableView = where(Kind = const('S'));
    Editable = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CustNo; Rec.Cust) { ApplicationArea = All; }
                field(DocNo; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('pAct');
                end;
            }
        }
    }


    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F' + Which + ':' + Format(Found, 0, 2) + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '=' + Format(Moved) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;

    procedure Peek(): Integer
    begin
        Log.Add('pPeek');
        exit(Peeks);
    end;

    procedure Bump()
    begin
        Peeks += 1;
        Log.Add('pBump');
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R1B Line";
        Result: Text;
    begin
        CurrPage.SetSelectionFilter(Sel);
        Result := Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + '~' + Format(Sel.Count()) + '~' + Sel.GetFilters();
        exit(Result);
    end;

    var
        Log: Codeunit "LT R1B Log";
        Peeks: Integer;
}

// local object: the lookup host of shape AEdit
page 50103 "LT R1B AEdit H"
{
    PageType = ListPlus;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = true;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; Editable = false; }
                field(MenuCtl; Menu)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('hVal');
                    end;
                }
                field(Fld; Rec."Integer Field") { ApplicationArea = All; }
            }
            part(Lines; "LT R1B AEdit P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('hAct');
                end;
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    procedure GetText(): Text
    var
        Line: Record "LT R1B Line";
    begin
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;

    var
        Log: Codeunit "LT R1B Log";
        Sub: Page "LT R1B AEdit P";
        Menu: Integer;
        Got: Integer;
        Shown: Boolean;
        Refused: Boolean;
}

codeunit 50103 "LT R1B AEdit Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R1B Log";
        Steps: List of [Text];
        Obs: Text;
        RowCount: Integer;

    local procedure StepDone(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Obs += Step + '[' + Log.Take() + '] '
        else
            Obs += Step + '![' + GetLastErrorText() + ' @ ' + Log.Take() + '] ';
        ClearLastError();
    end;

    local procedure Play(var Host: TestPage "LT R1B AEdit H")
    var
        Step: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do
            case true of
                StrPos(Step, 'F:') = 1:
                    StepDone(Step, TryFilter(Host, CopyStr(Step, 3)));
                StrPos(Step, 'L:') = 1:
                    StepDone(Step, TryLine(Host, CopyStr(Step, 3)));
                Step = 'V':
                    ReadPart(Host);
                Step = 'H':
                    StepDone('H=' + Host.RowNo.Value(), true);
                Step = 'DEL':
                    DeleteFirst();
                (Step = 'FIRST') or (Step = 'NEXT') or (Step = 'PREV') or (Step = 'LAST') or (Step = 'GTK') or
                (Step = 'PE') or (Step = 'PV') or (Step = 'PEN') or (Step = 'PC') or (Step = 'NEW'):
                    DoCall(Host, Step);
                (Step = 'HACT') or (Step = 'PACT') or (Step = 'SFLD'):
                    HostCall(Host, Step);
                Step = 'M':
                    StepDone('M', TryMenu(Host));
                Step = 'ERR':
                    Error('boom');
                else
                    StepDone(Step, TryClose(Host, Step));
            end;
    end;

    local procedure DeleteFirst()
    var
        Line: Record "LT R1B Line";
    begin
        Line.Get('S1', 1);
        Line.Delete();
        StepDone('DEL', true);
    end;

    local procedure DoCall(var Host: TestPage "LT R1B AEdit H"; Step: Text)
    var
        Res: Text;
        Ok: Boolean;
    begin
        Ok := TryCall(Host, Step, Res);
        StepDone(Step + '=' + Res, Ok);
    end;

    [TryFunction]
    local procedure TryCall(var Host: TestPage "LT R1B AEdit H"; Step: Text; var Res: Text)
    begin
        case Step of
            'FIRST':
                Res := Format(Host.Lines.First(), 0, 2);
            'NEXT':
                Res := Format(Host.Lines.Next(), 0, 2);
            'PREV':
                Res := Format(Host.Lines.Previous(), 0, 2);
            'LAST':
                Res := Format(Host.Lines.Last(), 0, 2);
            'GTK':
                Res := Format(Host.Lines.GoToKey('S1', RowCount), 0, 2);
            'PE':
                Res := Format(Host.Lines.LineNo.Editable(), 0, 2);
            'PV':
                Res := Format(Host.Lines.LineNo.Visible(), 0, 2);
            'PEN':
                Res := Format(Host.Lines.LineNo.Enabled(), 0, 2);
            'PC':
                Res := Host.Lines.LineNo.Caption();
            'NEW':
                Host.Lines.New();
        end;
    end;

    local procedure HostCall(var Host: TestPage "LT R1B AEdit H"; Step: Text)
    begin
        case Step of
            'HACT':
                Host.HostAct.Invoke();
            'PACT':
                Host.Lines.PartAct.Invoke();
            'SFLD':
                Host.Fld.SetValue(5);
        end;
        StepDone(Step, true);
    end;

    local procedure ReadPart(var Host: TestPage "LT R1B AEdit H")
    var
        Value: Text;
        Ok: Boolean;
    begin
        Ok := TryRead(Host, Value);
        StepDone('V=' + Value, Ok);
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R1B AEdit H")
    begin
        Play(Host);
    end;

    [PageHandler]
    procedure RunHandler(var Host: TestPage "LT R1B AEdit H")
    begin
        Play(Host);
    end;

    [TryFunction]
    local procedure TryFilter(var Host: TestPage "LT R1B AEdit H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter(Doc, Value);
    end;

    [TryFunction]
    local procedure TryLine(var Host: TestPage "LT R1B AEdit H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter("Line No.", Value);
    end;

    [TryFunction]
    local procedure TryRead(var Host: TestPage "LT R1B AEdit H"; var Value: Text)
    begin
        Value := Host.Lines.LineNo.Value();
    end;

    [TryFunction]
    local procedure TryMenu(var Host: TestPage "LT R1B AEdit H")
    begin
        Host.MenuCtl.SetValue(1);
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "LT R1B AEdit H"; Step: Text)
    begin
        if Step = 'OK' then
            Host.OK().Invoke()
        else
            Host.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryRunModal(var Host: Page "LT R1B AEdit H"; var Result: Action)
    begin
        Result := Host.RunModal();
    end;

    [TryFunction]
    local procedure TryRun(var Host: Page "LT R1B AEdit H")
    begin
        Host.Run();
    end;

    [TryFunction]
    local procedure TrySel(var Host: Page "LT R1B AEdit H"; var Value: Text)
    begin
        Value := Host.SelText();
    end;

    [TryFunction]
    local procedure TryGet(var Host: Page "LT R1B AEdit H"; var Value: Text)
    begin
        Value := Host.GetText();
    end;

    local procedure Run(Rows: Integer; Modal: Boolean; Script: Text): Text
    var
        Data: Codeunit "LT R1B Data";
        Row: Record "ALT Universal";
        Host: Page "LT R1B AEdit H";
        Result: Action;
        Value: Text;
        Step: Text;
        Ok: Boolean;
    begin
        RowCount := Rows;
        Data.Fill(Rows, true);
        Log.Reset();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        if Row.Get(1) then
            Host.SetRecord(Row);
        Host.LookupMode(true);
        if Modal then begin
            Ok := TryRunModal(Host, Result);
            if Ok then
                Obs += 'result=' + Format(Result, 0, 9) + ' '
            else
                Obs += 'run![' + GetLastErrorText() + '] ';
        end else
            if not TryRun(Host) then
                Obs += 'run![' + GetLastErrorText() + '] ';
        ClearLastError();
        Obs += 'after[' + Log.Take() + '] ';
        Clear(Value);
        if TrySel(Host, Value) then
            Obs += 'sel{' + Value + '} '
        else
            Obs += 'sel!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Clear(Value);
        if TryGet(Host, Value) then
            Obs += 'get{' + Value + '} '
        else
            Obs += 'get!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Obs += 'sellog[' + Log.Take() + ']';
        exit(Obs);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_AEdit_Zok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,OK'));
    end;
}

// local object: the linked part of shape BAgr; its properties and triggers are what is measured
page 50104 "LT R1B BAgr P"
{
    PageType = ListPart;
    SourceTable = "LT R1B Line";
    SourceTableView = where(Kind = const('S'));
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CustNo; Rec.Cust) { ApplicationArea = All; }
                field(DocNo; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Peek(): Integer
    begin
        Log.Add('pPeek');
        exit(Peeks);
    end;

    procedure Bump()
    begin
        Peeks += 1;
        Log.Add('pBump');
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R1B Line";
        Result: Text;
    begin
        CurrPage.SetSelectionFilter(Sel);
        Result := Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + '~' + Format(Sel.Count()) + '~' + Sel.GetFilters();
        exit(Result);
    end;

    var
        Log: Codeunit "LT R1B Log";
        Peeks: Integer;
}

// local object: the lookup host of shape BAgr
page 50105 "LT R1B BAgr H"
{
    PageType = ListPlus;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; Editable = false; }
            }
            part(Lines; "LT R1B BAgr P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Entry No.");
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    procedure GetText(): Text
    var
        Line: Record "LT R1B Line";
    begin
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;

    var
        Log: Codeunit "LT R1B Log";
        Sub: Page "LT R1B BAgr P";
        Menu: Integer;
        Got: Integer;
        Shown: Boolean;
        Refused: Boolean;
}

codeunit 50104 "LT R1B BAgr Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R1B Log";
        Steps: List of [Text];
        Obs: Text;
        RowCount: Integer;

    local procedure StepDone(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Obs += Step + '[' + Log.Take() + '] '
        else
            Obs += Step + '![' + GetLastErrorText() + ' @ ' + Log.Take() + '] ';
        ClearLastError();
    end;

    local procedure Play(var Host: TestPage "LT R1B BAgr H")
    var
        Step: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do
            case true of
                StrPos(Step, 'F:') = 1:
                    StepDone(Step, TryFilter(Host, CopyStr(Step, 3)));
                StrPos(Step, 'L:') = 1:
                    StepDone(Step, TryLine(Host, CopyStr(Step, 3)));
                Step = 'V':
                    ReadPart(Host);
                Step = 'H':
                    StepDone('H=' + Host.RowNo.Value(), true);
                Step = 'DEL':
                    DeleteFirst();
                (Step = 'FIRST') or (Step = 'NEXT') or (Step = 'PREV') or (Step = 'LAST') or (Step = 'GTK') or
                (Step = 'PE') or (Step = 'PV') or (Step = 'PEN') or (Step = 'PC') or (Step = 'NEW'):
                    DoCall(Host, Step);
                Step = 'M':
                    StepDone('M', TryMenu(Host));
                Step = 'ERR':
                    Error('boom');
                else
                    StepDone(Step, TryClose(Host, Step));
            end;
    end;

    local procedure DeleteFirst()
    var
        Line: Record "LT R1B Line";
    begin
        Line.Get('S1', 1);
        Line.Delete();
        StepDone('DEL', true);
    end;

    local procedure DoCall(var Host: TestPage "LT R1B BAgr H"; Step: Text)
    var
        Res: Text;
        Ok: Boolean;
    begin
        Ok := TryCall(Host, Step, Res);
        StepDone(Step + '=' + Res, Ok);
    end;

    [TryFunction]
    local procedure TryCall(var Host: TestPage "LT R1B BAgr H"; Step: Text; var Res: Text)
    begin
        case Step of
            'FIRST':
                Res := Format(Host.Lines.First(), 0, 2);
            'NEXT':
                Res := Format(Host.Lines.Next(), 0, 2);
            'PREV':
                Res := Format(Host.Lines.Previous(), 0, 2);
            'LAST':
                Res := Format(Host.Lines.Last(), 0, 2);
            'GTK':
                Res := Format(Host.Lines.GoToKey('S1', RowCount), 0, 2);
            'PE':
                Res := Format(Host.Lines.LineNo.Editable(), 0, 2);
            'PV':
                Res := Format(Host.Lines.LineNo.Visible(), 0, 2);
            'PEN':
                Res := Format(Host.Lines.LineNo.Enabled(), 0, 2);
            'PC':
                Res := Host.Lines.LineNo.Caption();
            'NEW':
                Host.Lines.New();
        end;
    end;

    local procedure ReadPart(var Host: TestPage "LT R1B BAgr H")
    var
        Value: Text;
        Ok: Boolean;
    begin
        Ok := TryRead(Host, Value);
        StepDone('V=' + Value, Ok);
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R1B BAgr H")
    begin
        Play(Host);
    end;

    [PageHandler]
    procedure RunHandler(var Host: TestPage "LT R1B BAgr H")
    begin
        Play(Host);
    end;

    [TryFunction]
    local procedure TryFilter(var Host: TestPage "LT R1B BAgr H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter(Doc, Value);
    end;

    [TryFunction]
    local procedure TryLine(var Host: TestPage "LT R1B BAgr H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter("Line No.", Value);
    end;

    [TryFunction]
    local procedure TryRead(var Host: TestPage "LT R1B BAgr H"; var Value: Text)
    begin
        Value := Host.Lines.LineNo.Value();
    end;

    [TryFunction]
    local procedure TryMenu(var Host: TestPage "LT R1B BAgr H")
    begin
        Error('no menu');
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "LT R1B BAgr H"; Step: Text)
    begin
        if Step = 'OK' then
            Host.OK().Invoke()
        else
            Host.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryRunModal(var Host: Page "LT R1B BAgr H"; var Result: Action)
    begin
        Result := Host.RunModal();
    end;

    [TryFunction]
    local procedure TryRun(var Host: Page "LT R1B BAgr H")
    begin
        Host.Run();
    end;

    [TryFunction]
    local procedure TrySel(var Host: Page "LT R1B BAgr H"; var Value: Text)
    begin
        Value := Host.SelText();
    end;

    [TryFunction]
    local procedure TryGet(var Host: Page "LT R1B BAgr H"; var Value: Text)
    begin
        Value := Host.GetText();
    end;

    local procedure Run(Rows: Integer; Modal: Boolean; Script: Text): Text
    var
        Data: Codeunit "LT R1B Data";
        Row: Record "ALT Universal";
        Host: Page "LT R1B BAgr H";
        Result: Action;
        Value: Text;
        Step: Text;
        Ok: Boolean;
    begin
        RowCount := Rows;
        Data.Fill(Rows, true);
        Log.Reset();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        if Row.Get(1) then
            Host.SetRecord(Row);
        Host.LookupMode(true);
        if Modal then begin
            Ok := TryRunModal(Host, Result);
            if Ok then
                Obs += 'result=' + Format(Result, 0, 9) + ' '
            else
                Obs += 'run![' + GetLastErrorText() + '] ';
        end else
            if not TryRun(Host) then
                Obs += 'run![' + GetLastErrorText() + '] ';
        ClearLastError();
        Obs += 'after[' + Log.Take() + '] ';
        Clear(Value);
        if TrySel(Host, Value) then
            Obs += 'sel{' + Value + '} '
        else
            Obs += 'sel!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Clear(Value);
        if TryGet(Host, Value) then
            Obs += 'get{' + Value + '} '
        else
            Obs += 'get!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Obs += 'sellog[' + Log.Take() + ']';
        exit(Obs);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_BAgr_Ca_1()
    begin
        Error('O: %1', Run(1, true, 'F:S1,CA'));
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_BAgr_Ca_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,CA'));
    end;
}

// local object: the linked part of shape APNew; its properties and triggers are what is measured
page 50106 "LT R1B APNew P"
{
    PageType = ListPart;
    SourceTable = "LT R1B Line";
    SourceTableView = where(Kind = const('S'));
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CustNo; Rec.Cust) { ApplicationArea = All; }
                field(DocNo; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('pnew');
    end;

    procedure Peek(): Integer
    begin
        Log.Add('pPeek');
        exit(Peeks);
    end;

    procedure Bump()
    begin
        Peeks += 1;
        Log.Add('pBump');
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R1B Line";
        Result: Text;
    begin
        CurrPage.SetSelectionFilter(Sel);
        Result := Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + '~' + Format(Sel.Count()) + '~' + Sel.GetFilters();
        exit(Result);
    end;

    var
        Log: Codeunit "LT R1B Log";
        Peeks: Integer;
}

// local object: the lookup host of shape APNew
page 50107 "LT R1B APNew H"
{
    PageType = ListPlus;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; Editable = false; }
            }
            part(Lines; "LT R1B APNew P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Entry No.");
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    procedure GetText(): Text
    var
        Line: Record "LT R1B Line";
    begin
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;

    var
        Log: Codeunit "LT R1B Log";
        Sub: Page "LT R1B APNew P";
        Menu: Integer;
        Got: Integer;
        Shown: Boolean;
        Refused: Boolean;
}

codeunit 50105 "LT R1B APNew Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R1B Log";
        Steps: List of [Text];
        Obs: Text;
        RowCount: Integer;

    local procedure StepDone(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Obs += Step + '[' + Log.Take() + '] '
        else
            Obs += Step + '![' + GetLastErrorText() + ' @ ' + Log.Take() + '] ';
        ClearLastError();
    end;

    local procedure Play(var Host: TestPage "LT R1B APNew H")
    var
        Step: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do
            case true of
                StrPos(Step, 'F:') = 1:
                    StepDone(Step, TryFilter(Host, CopyStr(Step, 3)));
                StrPos(Step, 'L:') = 1:
                    StepDone(Step, TryLine(Host, CopyStr(Step, 3)));
                Step = 'V':
                    ReadPart(Host);
                Step = 'H':
                    StepDone('H=' + Host.RowNo.Value(), true);
                Step = 'DEL':
                    DeleteFirst();
                (Step = 'FIRST') or (Step = 'NEXT') or (Step = 'PREV') or (Step = 'LAST') or (Step = 'GTK') or
                (Step = 'PE') or (Step = 'PV') or (Step = 'PEN') or (Step = 'PC') or (Step = 'NEW'):
                    DoCall(Host, Step);
                Step = 'M':
                    StepDone('M', TryMenu(Host));
                Step = 'ERR':
                    Error('boom');
                else
                    StepDone(Step, TryClose(Host, Step));
            end;
    end;

    local procedure DeleteFirst()
    var
        Line: Record "LT R1B Line";
    begin
        Line.Get('S1', 1);
        Line.Delete();
        StepDone('DEL', true);
    end;

    local procedure DoCall(var Host: TestPage "LT R1B APNew H"; Step: Text)
    var
        Res: Text;
        Ok: Boolean;
    begin
        Ok := TryCall(Host, Step, Res);
        StepDone(Step + '=' + Res, Ok);
    end;

    [TryFunction]
    local procedure TryCall(var Host: TestPage "LT R1B APNew H"; Step: Text; var Res: Text)
    begin
        case Step of
            'FIRST':
                Res := Format(Host.Lines.First(), 0, 2);
            'NEXT':
                Res := Format(Host.Lines.Next(), 0, 2);
            'PREV':
                Res := Format(Host.Lines.Previous(), 0, 2);
            'LAST':
                Res := Format(Host.Lines.Last(), 0, 2);
            'GTK':
                Res := Format(Host.Lines.GoToKey('S1', RowCount), 0, 2);
            'PE':
                Res := Format(Host.Lines.LineNo.Editable(), 0, 2);
            'PV':
                Res := Format(Host.Lines.LineNo.Visible(), 0, 2);
            'PEN':
                Res := Format(Host.Lines.LineNo.Enabled(), 0, 2);
            'PC':
                Res := Host.Lines.LineNo.Caption();
            'NEW':
                Host.Lines.New();
        end;
    end;

    local procedure ReadPart(var Host: TestPage "LT R1B APNew H")
    var
        Value: Text;
        Ok: Boolean;
    begin
        Ok := TryRead(Host, Value);
        StepDone('V=' + Value, Ok);
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R1B APNew H")
    begin
        Play(Host);
    end;

    [PageHandler]
    procedure RunHandler(var Host: TestPage "LT R1B APNew H")
    begin
        Play(Host);
    end;

    [TryFunction]
    local procedure TryFilter(var Host: TestPage "LT R1B APNew H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter(Doc, Value);
    end;

    [TryFunction]
    local procedure TryLine(var Host: TestPage "LT R1B APNew H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter("Line No.", Value);
    end;

    [TryFunction]
    local procedure TryRead(var Host: TestPage "LT R1B APNew H"; var Value: Text)
    begin
        Value := Host.Lines.LineNo.Value();
    end;

    [TryFunction]
    local procedure TryMenu(var Host: TestPage "LT R1B APNew H")
    begin
        Error('no menu');
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "LT R1B APNew H"; Step: Text)
    begin
        if Step = 'OK' then
            Host.OK().Invoke()
        else
            Host.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryRunModal(var Host: Page "LT R1B APNew H"; var Result: Action)
    begin
        Result := Host.RunModal();
    end;

    [TryFunction]
    local procedure TryRun(var Host: Page "LT R1B APNew H")
    begin
        Host.Run();
    end;

    [TryFunction]
    local procedure TrySel(var Host: Page "LT R1B APNew H"; var Value: Text)
    begin
        Value := Host.SelText();
    end;

    [TryFunction]
    local procedure TryGet(var Host: Page "LT R1B APNew H"; var Value: Text)
    begin
        Value := Host.GetText();
    end;

    local procedure Run(Rows: Integer; Modal: Boolean; Script: Text): Text
    var
        Data: Codeunit "LT R1B Data";
        Row: Record "ALT Universal";
        Host: Page "LT R1B APNew H";
        Result: Action;
        Value: Text;
        Step: Text;
        Ok: Boolean;
    begin
        RowCount := Rows;
        Data.Fill(Rows, true);
        Log.Reset();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        if Row.Get(1) then
            Host.SetRecord(Row);
        Host.LookupMode(true);
        if Modal then begin
            Ok := TryRunModal(Host, Result);
            if Ok then
                Obs += 'result=' + Format(Result, 0, 9) + ' '
            else
                Obs += 'run![' + GetLastErrorText() + '] ';
        end else
            if not TryRun(Host) then
                Obs += 'run![' + GetLastErrorText() + '] ';
        ClearLastError();
        Obs += 'after[' + Log.Take() + '] ';
        Clear(Value);
        if TrySel(Host, Value) then
            Obs += 'sel{' + Value + '} '
        else
            Obs += 'sel!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Clear(Value);
        if TryGet(Host, Value) then
            Obs += 'get{' + Value + '} '
        else
            Obs += 'get!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Obs += 'sellog[' + Log.Take() + ']';
        exit(Obs);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_APNew_Filter_2()
    begin
        Error('O: %1', Run(2, true, 'F:S9,OK'));
    end;
}

// local object: the linked part of shape Upd; its properties and triggers are what is measured
page 50108 "LT R1B Upd P"
{
    PageType = ListPart;
    SourceTable = "LT R1B Line";
    SourceTableView = where(Kind = const('S'));
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CustNo; Rec.Cust) { ApplicationArea = All; }
                field(DocNo; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Peek(): Integer
    begin
        Log.Add('pPeek');
        exit(Peeks);
    end;

    procedure Bump()
    begin
        Peeks += 1;
        Log.Add('pBump');
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R1B Line";
        Result: Text;
    begin
        CurrPage.SetSelectionFilter(Sel);
        Result := Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + '~' + Format(Sel.Count()) + '~' + Sel.GetFilters();
        exit(Result);
    end;

    var
        Log: Codeunit "LT R1B Log";
        Peeks: Integer;
}

// local object: the lookup host of shape Upd
page 50109 "LT R1B Upd H"
{
    PageType = ListPlus;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; Editable = false; }
                field(MenuCtl; Menu)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                        Log.Add('hVal');
                    end;
                }
            }
            part(Lines; "LT R1B Upd P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Entry No.");
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    procedure GetText(): Text
    var
        Line: Record "LT R1B Line";
    begin
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;

    var
        Log: Codeunit "LT R1B Log";
        Sub: Page "LT R1B Upd P";
        Menu: Integer;
        Got: Integer;
        Shown: Boolean;
        Refused: Boolean;
}

codeunit 50106 "LT R1B Upd Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R1B Log";
        Steps: List of [Text];
        Obs: Text;
        RowCount: Integer;

    local procedure StepDone(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Obs += Step + '[' + Log.Take() + '] '
        else
            Obs += Step + '![' + GetLastErrorText() + ' @ ' + Log.Take() + '] ';
        ClearLastError();
    end;

    local procedure Play(var Host: TestPage "LT R1B Upd H")
    var
        Step: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do
            case true of
                StrPos(Step, 'F:') = 1:
                    begin
                    StepDone(Step, TryFilter(Host, CopyStr(Step, 3)));
                    Obs := '';
                end;
                StrPos(Step, 'L:') = 1:
                    StepDone(Step, TryLine(Host, CopyStr(Step, 3)));
                Step = 'V':
                    ReadPart(Host);
                Step = 'H':
                    StepDone('H=' + Host.RowNo.Value(), true);
                Step = 'DEL':
                    DeleteFirst();
                (Step = 'FIRST') or (Step = 'NEXT') or (Step = 'PREV') or (Step = 'LAST') or (Step = 'GTK') or
                (Step = 'PE') or (Step = 'PV') or (Step = 'PEN') or (Step = 'PC') or (Step = 'NEW'):
                    DoCall(Host, Step);
                Step = 'M':
                    StepDone('M', TryMenu(Host));
                Step = 'ERR':
                    Error('boom');
                else
                    StepDone(Step, TryClose(Host, Step));
            end;
    end;

    local procedure DeleteFirst()
    var
        Line: Record "LT R1B Line";
    begin
        Line.Get('S1', 1);
        Line.Delete();
        StepDone('DEL', true);
    end;

    local procedure DoCall(var Host: TestPage "LT R1B Upd H"; Step: Text)
    var
        Res: Text;
        Ok: Boolean;
    begin
        Ok := TryCall(Host, Step, Res);
        StepDone(Step + '=' + Res, Ok);
    end;

    [TryFunction]
    local procedure TryCall(var Host: TestPage "LT R1B Upd H"; Step: Text; var Res: Text)
    begin
        case Step of
            'FIRST':
                Res := Format(Host.Lines.First(), 0, 2);
            'NEXT':
                Res := Format(Host.Lines.Next(), 0, 2);
            'PREV':
                Res := Format(Host.Lines.Previous(), 0, 2);
            'LAST':
                Res := Format(Host.Lines.Last(), 0, 2);
            'GTK':
                Res := Format(Host.Lines.GoToKey('S1', RowCount), 0, 2);
            'PE':
                Res := Format(Host.Lines.LineNo.Editable(), 0, 2);
            'PV':
                Res := Format(Host.Lines.LineNo.Visible(), 0, 2);
            'PEN':
                Res := Format(Host.Lines.LineNo.Enabled(), 0, 2);
            'PC':
                Res := Host.Lines.LineNo.Caption();
            'NEW':
                Host.Lines.New();
        end;
    end;

    local procedure ReadPart(var Host: TestPage "LT R1B Upd H")
    var
        Value: Text;
        Ok: Boolean;
    begin
        Ok := TryRead(Host, Value);
        StepDone('V=' + Value, Ok);
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R1B Upd H")
    begin
        Play(Host);
    end;

    [PageHandler]
    procedure RunHandler(var Host: TestPage "LT R1B Upd H")
    begin
        Play(Host);
    end;

    [TryFunction]
    local procedure TryFilter(var Host: TestPage "LT R1B Upd H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter(Doc, Value);
    end;

    [TryFunction]
    local procedure TryLine(var Host: TestPage "LT R1B Upd H"; Value: Text)
    begin
        Host.Lines.Filter.SetFilter("Line No.", Value);
    end;

    [TryFunction]
    local procedure TryRead(var Host: TestPage "LT R1B Upd H"; var Value: Text)
    begin
        Value := Host.Lines.LineNo.Value();
    end;

    [TryFunction]
    local procedure TryMenu(var Host: TestPage "LT R1B Upd H")
    begin
        Host.MenuCtl.SetValue(1);
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "LT R1B Upd H"; Step: Text)
    begin
        if Step = 'OK' then
            Host.OK().Invoke()
        else
            Host.Cancel().Invoke();
    end;

    [TryFunction]
    local procedure TryRunModal(var Host: Page "LT R1B Upd H"; var Result: Action)
    begin
        Result := Host.RunModal();
    end;

    [TryFunction]
    local procedure TryRun(var Host: Page "LT R1B Upd H")
    begin
        Host.Run();
    end;

    [TryFunction]
    local procedure TrySel(var Host: Page "LT R1B Upd H"; var Value: Text)
    begin
        Value := Host.SelText();
    end;

    [TryFunction]
    local procedure TryGet(var Host: Page "LT R1B Upd H"; var Value: Text)
    begin
        Value := Host.GetText();
    end;

    local procedure Run(Rows: Integer; Modal: Boolean; Script: Text): Text
    var
        Data: Codeunit "LT R1B Data";
        Row: Record "ALT Universal";
        Host: Page "LT R1B Upd H";
        Result: Action;
        Value: Text;
        Step: Text;
        Ok: Boolean;
    begin
        RowCount := Rows;
        Data.Fill(Rows, true);
        Log.Reset();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        if Row.Get(1) then
            Host.SetRecord(Row);
        Host.LookupMode(true);
        if Modal then begin
            Ok := TryRunModal(Host, Result);
            if Ok then
                Obs += 'result=' + Format(Result, 0, 9) + ' '
            else
                Obs += 'run![' + GetLastErrorText() + '] ';
        end else
            if not TryRun(Host) then
                Obs += 'run![' + GetLastErrorText() + '] ';
        ClearLastError();
        Obs += 'after[' + Log.Take() + '] ';
        Clear(Value);
        if TrySel(Host, Value) then
            Obs += 'sel{' + Value + '} '
        else
            Obs += 'sel!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Clear(Value);
        if TryGet(Host, Value) then
            Obs += 'get{' + Value + '} '
        else
            Obs += 'get!{' + GetLastErrorText() + '} ';
        ClearLastError();
        Obs += 'sellog[' + Log.Take() + ']';
        exit(Obs);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Page_NoRowR1_Upd_Mok_2()
    begin
        Error('O: %1', Run(2, true, 'F:S1,M,OK'));
    end;
}
