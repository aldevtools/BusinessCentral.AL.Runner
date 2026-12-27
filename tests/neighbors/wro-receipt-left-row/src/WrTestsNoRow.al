codeunit 50132 "WR No Row Lookup Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "WR Log";
        Cell: Text;
        Steps: Text;
        Phase: Integer;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, order filter P9: no row stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdNone()
    begin
        Check(CellW(true, 'ord:P9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, date range that keeps no row: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_DateNone()
    begin
        Check(CellW(true, 'date:-9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, order filter P9: no row stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdNone()
    begin
        Check(CellX(true, 'ord:P9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, date range that keeps no row: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_DateNone()
    begin
        Check(CellX(true, 'date:-9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // Rows (Tag order line item date container): A1..A5 = P1 10000..50000, B1..B5 = P2 10000..50000, item I<n>, date 2026-01-20 except A3 (5 days before) and B4 (3 days before), container C1 on A2, B2, B3.
    local procedure Fill(var TempLine: Record "WR Line" temporary)
    var
        Doc: Integer;
        N: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 5 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine."Buy-from Vendor No." := 'V1';
                TempLine."No." := 'I' + Format(N);
                TempLine."Planned Receipt Date" := 20260120D;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                case TempLine.Tag of
                    'A3':
                        TempLine."Planned Receipt Date" := 20260115D;
                    'B4':
                        TempLine."Planned Receipt Date" := 20260117D;
                end;
                if TempLine.Tag in ['A2', 'B2', 'B3'] then
                    TempLine."WR Container No." := 'C1';
                TempLine.Insert();
            end;
    end;

    local procedure GotoDoc(RowTag: Text): Code[20]
    begin
        if CopyStr(RowTag, 1, 1) = 'A' then
            exit('P1');
        exit('P2');
    end;

    local procedure GotoLine(RowTag: Text) LineNo: Integer
    begin
        Evaluate(LineNo, CopyStr(RowTag, 2, 1));
        LineNo *= 10000;
    end;

    local procedure RunW(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines W";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    // Fails with the value the runner gave when it is not the value BC gave for the cell (corpus pull request 2571).
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('OBS %1', Got);
    end;

    local procedure CellW(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunW(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepW(var P: TestPage "WR Lines W"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkW(var P: TestPage "WR Lines W")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectW(var P: TestPage "WR Lines W")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerW(var P: TestPage "WR Lines W")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepW(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectW(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkW(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunX(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines X";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellX(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunX(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepX(var P: TestPage "WR Lines X"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
            'cont':
                P.ContainerNoFld.SetValue(Arg);
        end;
    end;

    [TryFunction]
    local procedure TryOkX(var P: TestPage "WR Lines X")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectX(var P: TestPage "WR Lines X")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerX(var P: TestPage "WR Lines X")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepX(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectX(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkX(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunC(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines C";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellC(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunC(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepC(var P: TestPage "WR Lines C"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkC(var P: TestPage "WR Lines C")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectC(var P: TestPage "WR Lines C")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerC(var P: TestPage "WR Lines C")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepC(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectC(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkC(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunL(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines L";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellL(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunL(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepL(var P: TestPage "WR Lines L"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkL(var P: TestPage "WR Lines L")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectL(var P: TestPage "WR Lines L")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerL(var P: TestPage "WR Lines L")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepL(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectL(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkL(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunLX(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines LX";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellLX(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunLX(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepLX(var P: TestPage "WR Lines LX"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
            'cont':
                P.ContainerNoFld.SetValue(Arg);
        end;
    end;

    [TryFunction]
    local procedure TryOkLX(var P: TestPage "WR Lines LX")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectLX(var P: TestPage "WR Lines LX")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerLX(var P: TestPage "WR Lines LX")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepLX(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectLX(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkLX(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

}
