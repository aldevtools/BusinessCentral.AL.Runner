// One lookup or run of a page over a view without a row. Mode 0: the key filter in filter group 0. Mode 1: in filter group 1.
// The codeunit "FGP Group 1 After" first lets another record variable read through a group 1 set of another table.
codeunit 50101 "FGP Cells"
{
    procedure Go(Cell: Text; Mode: Integer)
    var
        Hdr: Record "FGP Hdr";
        Row: Record "FGP Hdr";
        Shown: Record "FGP Hdr";
        Log: Codeunit "FGP Log";
        List: Page "FGP List";
        EdTP: TestPage "FGP List Ed";
        Result: Action;
        After: Text;
        Got: Text;
    begin
        Row.DeleteAll();
        if Cell.EndsWith('Hidden') then begin
            Row."Doc Type" := Row."Doc Type"::Order;
            Row."No." := 'ORD-A';
            Row.Insert();
        end;
        Log.Start();
        if Mode > 0 then
            Hdr.FilterGroup(1);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        Result := Action::None;
        case Cell of
            // A handler that calls Close of the TestPage: RunModal raises an error.
            'ZeroClose':
                begin
                    asserterror Result := Page.RunModal(0, Hdr);
                    After := GetLastErrorText();
                end;
            'IdClose':
                begin
                    asserterror Result := Page.RunModal(Page::"FGP List", Hdr);
                    After := GetLastErrorText();
                end;
            'VarClose':
                begin
                    List.SetTableView(Hdr);
                    List.LookupMode(true);
                    asserterror Result := List.RunModal();
                    After := GetLastErrorText();
                end;
            'Zero', 'ZeroHidden':
                begin
                    Result := Page.RunModal(0, Hdr);
                    After := Log.Rec(Hdr);
                end;
            'Id', 'IdHidden':
                begin
                    Result := Page.RunModal(Page::"FGP List", Hdr);
                    After := Log.Rec(Hdr);
                end;
            'Var', 'VarHidden':
                begin
                    List.SetTableView(Hdr);
                    List.LookupMode(true);
                    Result := List.RunModal();
                    List.GetRecord(Shown);
                    After := Log.Rec(Shown);
                end;
            'IdEd', 'IdEdHidden':
                Result := Page.RunModal(Page::"FGP List Ed", Hdr);
            'IdNoIns':
                Result := Page.RunModal(Page::"FGP List NoIns", Hdr);
            'IdCard', 'IdCardHidden':
                Result := Page.RunModal(Page::"FGP Card", Hdr);
            'IdWsOK', 'IdWsCancel':
                Result := Page.RunModal(Page::"FGP Worksheet", Hdr);
            'IdTemp':
                Result := Page.RunModal(Page::"FGP List Temp", Hdr);
            'StmtEd', 'StmtEdHidden':
                Page.RunModal(Page::"FGP List Ed", Hdr);
            'StmtWs':
                Page.RunModal(Page::"FGP Worksheet", Hdr);
            'StmtCardOK':
                Page.RunModal(Page::"FGP Card", Hdr);
            'TrapEd':
                begin
                    EdTP.Trap();
                    Page.Run(Page::"FGP List Ed", Hdr);
                    Log.Add(StrSubstNo('H(%1/%2,%3)', EdTP."Doc Type".Value, EdTP."No.".Value, EdTP.First()));
                    EdTP.Close();
                end;
        end;
        Got := StrSubstNo('%1|%2|%3', Format(Result), Log.Value(), After);
        // Group 1 belongs to the session: take the filter back.
        if Mode > 0 then begin
            Hdr.FilterGroup(1);
            Hdr.SetRange("No.");
            Hdr.FilterGroup(0);
        end;
        if Got <> Expected(Cell) then
            Error('GOT %1', Got);
    end;

    procedure OtherVariableReads()
    var
        Setter: Record "FGP Other";
        Reader: Record "FGP Other";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Kind, 1);
        if Reader.FindFirst() then;
        Setter.SetRange(Kind);
    end;

    // BC 28.5 gives the same result in all three modes. Of the Hidden cells IdEdHidden, IdCardHidden and StmtEdHidden fail in
    // every mode, on main as well: another cause.
    local procedure Expected(Cell: Text): Text
    begin
        case Cell of
            'Zero', 'ZeroHidden', 'Id', 'IdHidden', 'Var', 'VarHidden':
                exit('LookupCancel|' + Trace(1, '/') + '|Quote/ORD-X');
            'ZeroClose', 'IdClose', 'VarClose':
                exit('None|' + Trace(1, '/') + '|The RunModal procedure could not close the page 50100 as it has already been closed.');
            'IdEd', 'IdEdHidden', 'IdNoIns', 'IdTemp':
                exit('LookupCancel|' + Trace(1, '/') + '|');
            'IdCard', 'IdCardHidden':
                exit('LookupCancel|' + Trace(2, '/') + '|');
            'IdWsOK':
                exit('LookupOK|' + Trace(2, 'Quote/ORD-X') + '|');
            'IdWsCancel':
                exit('LookupCancel|' + Trace(2, 'Quote/ORD-X') + '|');
            'StmtEd', 'StmtEdHidden', 'StmtWs', 'TrapEd':
                exit('None|' + Trace(2, 'Quote/ORD-X') + '|');
            'StmtCardOK':
                exit('None|' + Trace(2, '/') + '|');
        end;
    end;

    local procedure Trace(NewRows: Integer; InHandler: Text) Result: Text
    var
        i: Integer;
    begin
        Result := 'Open(Quote/);';
        for i := 1 to NewRows do
            Result += 'T.VNo(ORD-X,x=);New(Quote/ORD-X);AGCR(Quote/ORD-X);';
        Result += StrSubstNo('H(%1,No);Close(Quote/ORD-X);', InHandler);
    end;
}
