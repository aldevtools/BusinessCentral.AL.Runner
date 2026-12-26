codeunit 79902 "PN NoRow Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Steps: Text; Log: Codeunit "PN Log";
    local procedure Setup(var Head: Record "PN Head")
    var I: Integer;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        for I := 1 to 3 do AddLine('S3', I, 1);
        for I := 1 to 19 do AddLine('S4', I, 1);
        for I := 1 to 50 do AddLine('S5', I, 1);
        Head.Id := 1; Head.Insert();
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "PN Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [MessageHandler] procedure Said(M: Text[1024]) begin Log.Add('msg'); end;
    [ModalPageHandler] procedure H_Logged(var Lookup: TestPage "PN Host Logged")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_Logged(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host Logged"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_GetOnly(var Lookup: TestPage "PN Host GetOnly")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_GetOnly(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host GetOnly"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_Silent(var Lookup: TestPage "PN Host Silent")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_Silent(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host Silent"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_NextWrites(var Lookup: TestPage "PN Host NextWrites")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_NextWrites(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host NextWrites"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_GetWrites(var Lookup: TestPage "PN Host GetWrites")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_GetWrites(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host GetWrites"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_GetSays(var Lookup: TestPage "PN Host GetSays")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_GetSays(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host GetSays"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_ProcView(var Lookup: TestPage "PN Host ProcView")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_ProcView(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host ProcView"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_HostClose(var Lookup: TestPage "PN Host HostClose")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_HostClose(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host HostClose"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [ModalPageHandler] procedure H_HostCurr(var Lookup: TestPage "PN Host HostCurr")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_HostCurr(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host HostCurr"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_NoRow_OK() begin Run_H_Logged('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_GetOnly')] procedure GetOnly_NoRow_OK() begin Run_H_GetOnly('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_NoRow_OK() begin Run_H_Silent('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_NextWrites')] procedure NextWrites_NoRow_OK() begin Run_H_NextWrites('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_GetWrites')] procedure GetWrites_NoRow_OK() begin Run_H_GetWrites('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_GetSays,Said')] procedure GetSays_NoRow_OK() begin Run_H_GetSays('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_ProcView')] procedure ProcView_NoRow_OK() begin Run_H_ProcView('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_HostCurr')] procedure HostCurr_NoRow_OK() begin Run_H_HostCurr('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_NoRow_Cancel() begin Run_H_Logged('S9', 'Cancel'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_NoRow_HandlerEnd() begin Run_H_Logged('S9', ''); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_NoRow_HandlerError() begin Run_H_Logged('S9', 'Error'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_NoRow_FirstBefore() begin Run_H_Logged('S9', 'FirstBefore'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_OneRow_SecondFilter() begin Run_H_Logged('S2', 'SecondFilter'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_OneRow_SecondFilter() begin Run_H_Silent('S2', 'SecondFilter'); end;
    [Test] [HandlerFunctions('H_GetOnly')] procedure GetOnly_NoRow_Cancel() begin Run_H_GetOnly('S9', 'Cancel'); end;
    [Test] [HandlerFunctions('H_HostClose')] procedure HostClose_NoRow_OK() begin Run_H_HostClose('S9', 'OK'); end;
    [ModalPageHandler] procedure H_Stale(var Lookup: TestPage "PN Host Stale")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_Stale(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host Stale"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [Test] [HandlerFunctions('H_Stale')] procedure Stale_NoRow_OK() begin Run_H_Stale('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_Stale')] procedure Stale_OneRow_OK() begin Run_H_Stale('S2', 'OK'); end;
    [ModalPageHandler] procedure H_Reads(var Lookup: TestPage "PN Host Reads")
    begin
        Log.Take();
        case CloseBy of
            'FirstBefore': Lookup.Lines.First();
        end;
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        case CloseBy of
            'SecondFilter': Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
            'Read': Log.Add('read ' + Lookup.Lines.DocCtl.Value);
        end;
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK', 'FirstBefore', 'SecondFilter', 'Read': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
            'Error': Error('stop %1', Steps);
        end;
    end;
    local procedure Run_H_Reads(NewFilter: Text; NewClose: Text)
    var Head: Record "PN Head"; Lookup: Page "PN Host Reads"; Result: Action;
    begin
        Setup(Head);
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    [Test] [HandlerFunctions('H_Reads')] procedure Reads_NoRow_OK() begin Run_H_Reads('S9', 'OK'); end;
    [Test] [HandlerFunctions('H_Reads')] procedure Reads_OneRow_OK() begin Run_H_Reads('S2', 'OK'); end;
}
