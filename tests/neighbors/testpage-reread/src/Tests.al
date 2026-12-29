// Each test compares what BC 28.5 showed for a shape next to the measured rule with what the runner shows: the page's
// values, and after `e=` the row triggers that ran since the event.
codeunit 50210 "RN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Held: TestPage "RN Card";
        Log: Codeunit "RN Log";
        Change: Codeunit "RN Change";

    local procedure Init()
    var
        Row: Record "RN Row";
        Line: Record "RN Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row."No." := 'X';
        Row.Txt := 'old';
        Row.Kind := 'A';
        Row.Insert();
        Row."No." := 'Y';
        Row.Txt := 'yold';
        Row.Insert();
        Line.Owner := 'W';
        Line."Line No." := 1;
        Line.Insert();
        Commit();
        Log.Take();
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got:%1', Got);
    end;

    local procedure Card(var P: TestPage "RN Card"): Text
    begin
        exit(StrSubstNo('%1,%2,%3', P."No.".Value(), P.Txt.Value(), P.Fn.Value()));
    end;

    local procedure OpenCard(var P: TestPage "RN Card"; var W: TestPage "RN Writer")
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
    end;

    [Test]
    procedure RecordRefWrite()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Ref.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure RowRenamed()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Ren.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure RowDeleted()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Del.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure OtherRowInserted()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Ins.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure ActionFailsAfterCommit()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        asserterror W.Fail.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure TrappedPageShows()
    var
        Row: Record "RN Row";
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        Init();
        Row.Get('X');
        P.Trap();
        Page.Run(Page::"RN Card", Row);
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure TrappedPageWrites()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.Trap();
        Page.Run(Page::"RN Writer");
        Log.Take();
        W.PutX.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure TableOnValidateWrites()
    var
        P: TestPage "RN Card";
        Q: TestPage "RN Card";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Q.OpenEdit();
        Q.Last();
        Log.Take();
        Q.Note.SetValue('table');
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure LookupWrites()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Hit.Lookup();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure DrillDownWrites()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Hit.Drilldown();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure AssistEditWrites()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Hit.AssistEdit();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    local procedure LeaveCardOpen()
    var
        P: TestPage "RN Card";
    begin
        P.OpenEdit();
        P.First();
    end;

    [Test]
    procedure VariableOutOfScope()
    var
        W: TestPage "RN Writer";
    begin
        Init();
        LeaveCardOpen();
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check('e=' + Log.Take(), '?');
    end;

    [Test]
    procedure GlobalPageA_Opens()
    begin
        Init();
        Held.OpenEdit();
        Held.First();
    end;

    [Test]
    procedure GlobalPageB_OtherMethodWrites()
    var
        W: TestPage "RN Writer";
    begin
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(Card(Held) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure RowLeavesTableView()
    var
        P: TestPage "RN Filtered";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.Out.Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure RowLeavesTestFilter()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        P.Filter.SetFilter(Txt, 'old');
        P.First();
        Log.Take();
        W.PutX.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure View_RowLeftTableView()
    var
        P: TestPage "RN Filtered";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Kind('X', 'B');
        Log.Take();
        P.View().Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure View_RowDeleted()
    var
        Row: Record "RN Row";
        P: TestPage "RN Card";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Row.Get('X');
        Row.Delete();
        Log.Take();
        P.View().Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure View_OnFindRecordMoves()
    var
        P: TestPage "RN Jump";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure OnFindRecordMoves()
    var
        P: TestPage "RN Jump";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure PageOnNewRecord()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        P.New();
        Log.Take();
        W.PutX.Invoke();
        Check(P."No.".Value() + ',' + P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure ModalPageOfActionWrites()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Modal.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;

    [ModalPageHandler]
    procedure DialogHandler(var D: TestPage "RN Dialog")
    var
        Row: Record "RN Row";
    begin
        D.Pick.SetValue('x');
        Row.Get('X');
        Log.Add('in:' + Row.Txt);
        D.OK().Invoke();
    end;

    [Test]
    procedure ListPlus_View()
    var
        P: TestPage "RN ListPlus";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure ListPlus_OtherPageWrites()
    var
        P: TestPage "RN ListPlus";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure Worksheet_View()
    var
        P: TestPage "RN Worksheet";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure Worksheet_OtherPageWrites()
    var
        P: TestPage "RN Worksheet";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure Typed_OnModifyRecord_View()
    var
        P: TestPage "RN Modify Card";
    begin
        Init();
        P.OpenEdit();
        P.First();
        P.Note.SetValue('typed');
        Log.Take();
        P.View().Invoke();
        Check(P.Note.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure Typed_OnModifyRecord_OtherAction()
    var
        P: TestPage "RN Modify Card";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        P.Note.SetValue('typed');
        Log.Take();
        W.Ins.Invoke();
        Check(P.Note.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure DocWithoutLines_View()
    var
        P: TestPage "RN Doc";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure ExtensionTriggers_View_RowUnchanged()
    var
        P: TestPage "RN Extended";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Log.Take();
        P.View().Invoke();
        Check(P.Txt.Value() + ' e=' + Log.Take(), '?');
    end;

    [Test]
    procedure WriterTwice()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        OpenCard(P, W);
        W.Ref.Invoke();
        W.PutX.Invoke();
        W.PutX.Invoke();
        Check(Card(P) + ' e=' + Log.Take(), '?');
    end;
}
