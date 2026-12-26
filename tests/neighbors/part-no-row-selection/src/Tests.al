codeunit 79901 "PN Rows Tests"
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
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_OneRow_OK() begin Run_H_Logged('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_TwoRows_OK() begin Run_H_Logged('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_GetOnly')] procedure GetOnly_OneRow_OK() begin Run_H_GetOnly('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_GetOnly')] procedure GetOnly_TwoRows_OK() begin Run_H_GetOnly('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_OneRow_OK() begin Run_H_Silent('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_TwoRows_OK() begin Run_H_Silent('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_NextWrites')] procedure NextWrites_OneRow_OK() begin Run_H_NextWrites('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_NextWrites')] procedure NextWrites_TwoRows_OK() begin Run_H_NextWrites('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_GetWrites')] procedure GetWrites_OneRow_OK() begin Run_H_GetWrites('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_GetWrites')] procedure GetWrites_TwoRows_OK() begin Run_H_GetWrites('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_GetSays,Said')] procedure GetSays_OneRow_OK() begin Run_H_GetSays('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_GetSays,Said')] procedure GetSays_TwoRows_OK() begin Run_H_GetSays('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_ProcView')] procedure ProcView_OneRow_OK() begin Run_H_ProcView('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_ProcView')] procedure ProcView_TwoRows_OK() begin Run_H_ProcView('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_HostClose')] procedure HostClose_OneRow_OK() begin Run_H_HostClose('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_HostClose')] procedure HostClose_TwoRows_OK() begin Run_H_HostClose('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_HostCurr')] procedure HostCurr_OneRow_OK() begin Run_H_HostCurr('S2', 'OK'); end;
    [Test] [HandlerFunctions('H_HostCurr')] procedure HostCurr_TwoRows_OK() begin Run_H_HostCurr('S1', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_OneRow_HandlerError() begin Run_H_Logged('S2', 'Error'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_ThreeRows_OK() begin Run_H_Logged('S3', 'OK'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_ThreeRows_OK() begin Run_H_Silent('S3', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_Rows19_OK() begin Run_H_Logged('S4', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_Rows50_OK() begin Run_H_Logged('S5', 'OK'); end;
    [Test] [HandlerFunctions('H_Logged')] procedure Logged_OneRow_Read() begin Run_H_Logged('S2', 'Read'); end;
    [Test] [HandlerFunctions('H_Silent')] procedure Silent_OneRow_Read() begin Run_H_Silent('S2', 'Read'); end;
}
