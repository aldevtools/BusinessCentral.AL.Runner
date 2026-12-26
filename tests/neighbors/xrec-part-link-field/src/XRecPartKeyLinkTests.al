// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160); objects of XRecPartKeyLinkObjects.al; Base Application tables Comment Line (rows with Table Name = Nonstock Item only)
//   and Country/Region (rows XPJ and XPK).
// Probe (al-runner issue 6924): what xRec holds in the insert and modify triggers of a table extension when a list part writes the row, and the page fills the
//   link field on the new row. The "A list part as the caller" cells of XRecMsTablesTests.al (corpus pull request 2745) have a link field that stays blank on the new row.
// Area (one test per cell):
//   link: "No.", in the primary key of Comment Line (Key); Code, not in the primary key, with PopulateAllFields = true (All);
//   part: no triggers; DelayedInsert; AutoSplitKey; AutoSplitKey with DelayedInsert; CurrPage.Update(true) and CurrPage.SaveRecord() in the OnValidate of a
//   control; page variables with CurrPage.Update(true) and an OnInsertRecord that sets the line number (the shape of a partner's quick entry part on Sales Line);
//   rows in the part: 0; 2, with New() called on the last one, or on the first one (key link only); 0 after the host showed another country with one row (key link only);
//   typed: one control, two controls, or one control in two new rows after each other; the host opened by the test (OpenEdit, GoToKey) or by
//   Page.RunModal (key link only).
//   The parts Update and Save have the cells that type Comment only: without it they are the part Delayed.
// Observed: the log lines (l1, l2, ...) with a line #new, #line, #comment, #date, #close after each step. IB, I, IA, MB, M, MA are the triggers OnBeforeInsert, OnInsert,
//   OnAfterInsert, OnBeforeModify, OnModify, OnAfterModify; NR and IR are OnNewRecord and OnInsertRecord of the page; r= is Rec, x= is xRec
//   (No.|Line No.|Code|Comment, and |Date when it is filled), p= is xRec in a table extension procedure when it differs. stored: the rows in the table.
// Not measured: a part without SubPageLink, a list, worksheet or document host, a temporary part, Rec.Insert called by code of the part, Rename and Delete from a part.
// Results (BC 27.5, 28.5 and 29.0 gave the same values):
//   - Within one insert or modify every trigger reads the same xRec, and a table extension procedure reads the same one (no line has p=).
//   - Insert when the test leaves the row or, without DelayedInsert, the control (parts without code): xRec is the row the part stood on before New() (ONE after
//     First(), TWO after Last(); the first new row for the second one). With no row in the part it is a record with only the link field filled, or, after the host
//     showed another country, the row of that country (OTHER of XPJ).
//   - Insert by CurrPage.Update(true) or CurrPage.SaveRecord() in the OnValidate of a control: xRec is the new row as it was before that control was typed, whatever
//     row the part stood on. In the parts Update and Save it has the line number and no Comment; in the part Var it has only the link field, also for the second new row.
//   - Modify: xRec is the row as the insert stored it.
//   - OnInsertRecord (IR, part Var) reads the same xRec as the insert triggers, and Rec has no line number yet. OnNewRecord (NR) reads the last row of the part (TWO, also
//     after First()), the row of the other country, or a blank record without the link value when the part had no row.
//   - The link field in the primary key and the one filled by PopulateAllFields give the same xRec.
//   - AutoSplitKey gives line number 20000 with no row in the part, 15000 after First() and 30000 after Last(). CurrPage.Update(true) in the part Var stores the row
//     before SetValue returns.
// BC versions: 27, 28, 29

codeunit 82778 "TBL XPK Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        XpkLog: Codeunit "TBL XPK Log";

    local procedure Initialize(TwoRows: Boolean; OtherHostRow: Boolean; LinkInKey: Boolean)
    var
        Com: Record "Comment Line";
    begin
        Com.SetRange("Table Name", Com."Table Name"::"Nonstock Item");
        Com.DeleteAll(false);
        SeedCountry('XPJ');
        SeedCountry('XPK');
        if TwoRows then begin
            Seed('XPK', 10000, 'ONE', LinkInKey);
            Seed('XPK', 20000, 'TWO', LinkInKey);
        end;
        if OtherHostRow then
            Seed('XPJ', 10000, 'OTHER', LinkInKey);
        XpkLog.Reset();
    end;

    local procedure SeedCountry(CodeValue: Code[10])
    var
        Country: Record "Country/Region";
    begin
        if Country.Get(CodeValue) then
            exit;
        Country.Init();
        Country.Code := CodeValue;
        Country.Insert(false);
    end;

    local procedure Seed(CountryCode: Code[10]; LineNo: Integer; CommentText: Text[80]; LinkInKey: Boolean)
    var
        Com: Record "Comment Line";
    begin
        Com.Init();
        Com."Table Name" := Com."Table Name"::"Nonstock Item";
        if LinkInKey then
            Com."No." := CountryCode
        else
            Com.Code := CountryCode;
        Com."Line No." := LineNo;
        Com.Comment := CommentText;
        Com.Insert(false);
    end;

    local procedure ObserveAll(var Observer: Codeunit "Probe Observer")
    var
        Com: Record "Comment Line";
        Stored: Text;
        i: Integer;
    begin
        XpkLog.Step('close');
        for i := 1 to XpkLog.Count() do
            Observer.Observe('l' + Format(i), XpkLog.Line(i));
        Com.SetRange("Table Name", Com."Table Name"::"Nonstock Item");
        if Com.FindSet() then
            repeat
                Stored += XpkLog.Row(Com) + ' ';
            until Com.Next() = 0;
        Observer.Observe('stored', Stored.TrimEnd());
    end;

    local procedure StepsKeyPlain(var Host: TestPage "TBL XPK Key Plain Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunKeyPlain(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Plain Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeyPlain(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeyPlain(var Host: TestPage "TBL XPK Key Plain Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeyPlain(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeyPlain(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Plain Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeyDelayed(var Host: TestPage "TBL XPK Key Delayed Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunKeyDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Delayed Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeyDelayed(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeyDelayed(var Host: TestPage "TBL XPK Key Delayed Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeyDelayed(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeyDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Delayed Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeySplit(var Host: TestPage "TBL XPK Key Split Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunKeySplit(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Split Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeySplit(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeySplit(var Host: TestPage "TBL XPK Key Split Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeySplit(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeySplit(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Split Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeySplitDelayed(var Host: TestPage "TBL XPK Key SplitDelayed Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunKeySplitDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key SplitDelayed Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeySplitDelayed(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeySplitDelayed(var Host: TestPage "TBL XPK Key SplitDelayed Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeySplitDelayed(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeySplitDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key SplitDelayed Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeyUpdate(var Host: TestPage "TBL XPK Key Update Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunKeyUpdate(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Update Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeyUpdate(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeyUpdate(var Host: TestPage "TBL XPK Key Update Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeyUpdate(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeyUpdate(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Update Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeySave(var Host: TestPage "TBL XPK Key Save Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunKeySave(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Save Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeySave(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeySave(var Host: TestPage "TBL XPK Key Save Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeySave(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeySave(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Save Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsKeyVar(var Host: TestPage "TBL XPK Key Var Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunKeyVar(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK Key Var Host";
    begin
        Initialize(TwoRows, OtherHostRow, true);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsKeyVar(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleKeyVar(var Host: TestPage "TBL XPK Key Var Host")
    var
        Com: Record "Comment Line";
    begin
        StepsKeyVar(Host, Com.Get(Com."Table Name"::"Nonstock Item", 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalKeyVar(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Country: Record "Country/Region";
    begin
        Initialize(TwoRows, false, true);
        Country.Get('XPK');
        Page.RunModal(Page::"TBL XPK Key Var Host", Country);
        ObserveAll(Observer);
    end;

    local procedure StepsAllPlain(var Host: TestPage "TBL XPK All Plain Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunAllPlain(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Plain Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllPlain(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllDelayed(var Host: TestPage "TBL XPK All Delayed Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunAllDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Delayed Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllDelayed(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllSplit(var Host: TestPage "TBL XPK All Split Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunAllSplit(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Split Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllSplit(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllSplitDelayed(var Host: TestPage "TBL XPK All SplitDelayed Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunAllSplitDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All SplitDelayed Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllSplitDelayed(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllUpdate(var Host: TestPage "TBL XPK All Update Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunAllUpdate(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Update Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllUpdate(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllSave(var Host: TestPage "TBL XPK All Save Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        XpkLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            XpkLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            XpkLog.Step('line');
        end;
    end;

    local procedure RunAllSave(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Save Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllSave(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    local procedure StepsAllVar(var Host: TestPage "TBL XPK All Var Host"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        XpkLog.Reset();
        Host.Lines.New();
        XpkLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        XpkLog.Step('comment');
        if SecondControl then begin
            Host.Lines.DateF.SetValue(20270102D);
            XpkLog.Step('date');
        end;
        if SecondRow then begin
            Host.Lines.New();
            XpkLog.Step('new');
            Host.Lines.CommentF.SetValue('NEXT');
            XpkLog.Step('comment');
        end;
    end;

    local procedure RunAllVar(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL XPK All Var Host";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsAllVar(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        ObserveAll(Observer);
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_0Rows_LineOnly_xRecLinkOnly()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; no row in the part; the line number typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_0Rows_LineAndComment_xRecLinkOnly()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; no row in the part; the line number and Comment typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_First_LineOnly_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; New() on the first of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|10000||ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_First_LineAndComment_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (ONE). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|10000||ONE');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_Last_LineOnly_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; New() on the last of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|20000||TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_Last_LineAndComment_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|20000||TWO');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; no row in the part; the line number typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=XPK|60000|| x=XPK|50000||');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|50000|| XPK|60000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Plain_OtherHostRow_LineAndComment_xRecOtherHostRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; no row in the part, after the host showed another country with one row; the line number and Comment typed: in the insert triggers xRec is the row of the other country that the host showed before. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyPlain(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPJ|10000||OTHER');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyPlain')]
    procedure PartXRec_KeyLink_Plain_0Rows_LineAndComment_RunModal_xRecLinkOnly()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; no row in the part; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyPlain(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyPlain')]
    procedure PartXRec_KeyLink_Plain_First_LineAndComment_RunModal_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the row the part stood on before New() (ONE). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyPlain(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|10000||ONE');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_0Rows_LineOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; no row in the part; the line number typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_0Rows_LineAndComment_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; no row in the part; the line number and Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_First_LineOnly_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|10000||ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_First_LineAndComment_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_Last_LineOnly_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; New() on the last of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|20000||TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_Last_LineAndComment_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPK|20000||TWO');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; no row in the part; the line number typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000|| x=XPK|0||');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=XPK|60000|| x=XPK|50000||');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|50000|| XPK|60000||');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Delayed_OtherHostRow_LineAndComment_xRecOtherHostRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; no row in the part, after the host showed another country with one row; the line number and Comment typed: in the insert triggers xRec is the row of the other country that the host showed before.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyDelayed(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPJ|10000||OTHER');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyDelayed')]
    procedure PartXRec_KeyLink_Delayed_0Rows_LineAndComment_RunModal_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; no row in the part; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyDelayed(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyDelayed')]
    procedure PartXRec_KeyLink_Delayed_First_LineAndComment_RunModal_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyDelayed(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|20000||PAGE|2027-01-02 x=XPK|20000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_First_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; New() on the first of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|15000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_First_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (ONE). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|15000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|15000||PAGE|2027-01-02 x=XPK|15000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE|2027-01-02 XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_Last_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000||PAGE x=XPK|20000||TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_Last_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (TWO). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000||PAGE x=XPK|20000||TWO');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|30000||PAGE|2027-01-02 x=XPK|30000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'IB,I,IA r=XPK|30000||NEXT x=XPK|20000||PAGE');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE XPK|30000||NEXT');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Split_OtherHostRow_CommentAndDate_xRecOtherHostRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; no row in the part, after the host showed another country with one row; Comment and Date typed: in the insert triggers xRec is the row of the other country that the host showed before. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplit(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPJ|10000||OTHER');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|20000||PAGE|2027-01-02 x=XPK|20000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySplit')]
    procedure PartXRec_KeyLink_Split_0Rows_CommentAndDate_RunModal_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; no row in the part; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySplit(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|20000||PAGE|2027-01-02 x=XPK|20000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySplit')]
    procedure PartXRec_KeyLink_Split_First_CommentAndDate_RunModal_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is the row the part stood on before New() (ONE). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySplit(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|15000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=XPK|15000||PAGE|2027-01-02 x=XPK|15000||PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE|2027-01-02 XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|20000||PAGE|2027-01-02 x=XPK|0||');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_First_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|15000||PAGE x=XPK|10000||ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_First_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|15000||PAGE|2027-01-02 x=XPK|10000||ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE|2027-01-02 XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_Last_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000||PAGE x=XPK|20000||TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_Last_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE|2027-01-02 x=XPK|20000||TWO');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=XPK|20000||PAGE x=XPK|0||');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'IB,I,IA r=XPK|30000||NEXT x=XPK|20000||PAGE');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE XPK|30000||NEXT');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_SplitDelayed_OtherHostRow_CommentAndDate_xRecOtherHostRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; no row in the part, after the host showed another country with one row; Comment and Date typed: in the insert triggers xRec is the row of the other country that the host showed before.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySplitDelayed(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|20000||PAGE|2027-01-02 x=XPJ|10000||OTHER');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySplitDelayed')]
    procedure PartXRec_KeyLink_SplitDelayed_0Rows_CommentAndDate_RunModal_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; no row in the part; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySplitDelayed(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|20000||PAGE|2027-01-02 x=XPK|0||');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|20000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySplitDelayed')]
    procedure PartXRec_KeyLink_SplitDelayed_First_CommentAndDate_RunModal_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is the row the part stood on before New() (ONE).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySplitDelayed(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=XPK|15000||PAGE|2027-01-02 x=XPK|10000||ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|15000||PAGE|2027-01-02 XPK|20000||TWO');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Update_0Rows_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; no row in the part; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyUpdate(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Update_First_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyUpdate(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Update_Last_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyUpdate(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Update_OtherHostRow_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; no row in the part, after the host showed another country with one row; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyUpdate(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyUpdate')]
    procedure PartXRec_KeyLink_Update_0Rows_LineAndComment_RunModal_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; no row in the part; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyUpdate(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyUpdate')]
    procedure PartXRec_KeyLink_Update_First_LineAndComment_RunModal_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyUpdate(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Save_0Rows_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; no row in the part; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySave(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Save_First_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySave(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Save_Last_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySave(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Save_OtherHostRow_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; no row in the part, after the host showed another country with one row; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeySave(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySave')]
    procedure PartXRec_KeyLink_Save_0Rows_LineAndComment_RunModal_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; no row in the part; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySave(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeySave')]
    procedure PartXRec_KeyLink_Save_First_LineAndComment_RunModal_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is in the primary key; New() on the first of 2 rows; the line number and Comment typed; opened by Page.RunModal: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeySave(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000||PAGE x=XPK|50000||');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|50000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, false, false, false, false, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|10000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, false, false, false, true, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|10000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000||PAGE|2027-01-02 x=XPK|10000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_First_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; New() on the first of 2 rows; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, true, false, false, false, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPK|20000||TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_First_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, true, false, false, true, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPK|20000||TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000||PAGE|2027-01-02 x=XPK|30000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_Last_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, true, true, false, false, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPK|20000||TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_Last_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, true, true, false, true, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPK|20000||TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000||PAGE|2027-01-02 x=XPK|30000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_0Rows_TwoNewRows_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for both rows.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, false, false, false, false, true);
        Observer.Expect('l1', 'NR r=XPK|0|| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|10000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'NR r=XPK|0|| x=XPK|10000||PAGE');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', 'IR r=XPK|0||NEXT x=XPK|0||');
        Observer.Expect('l9', 'IB,I,IA r=XPK|20000||NEXT x=XPK|0||');
        Observer.Expect('l10', '#comment');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'XPK|10000||PAGE XPK|20000||NEXT');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_KeyLink_Var_OtherHostRow_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; no row in the part, after the host showed another country with one row; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunKeyVar(Observer, false, false, true, true, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPJ|10000||OTHER');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|10000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000||PAGE|2027-01-02 x=XPK|10000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPJ|10000||OTHER XPK|10000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyVar')]
    procedure PartXRec_KeyLink_Var_0Rows_CommentAndDate_RunModal_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; no row in the part; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyVar(Observer, false);
        Observer.Expect('l1', 'NR r=XPK|0|| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|10000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000||PAGE|2027-01-02 x=XPK|10000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleKeyVar')]
    procedure PartXRec_KeyLink_Var_First_CommentAndDate_RunModal_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is in the primary key; New() on the first of 2 rows; Comment and Date typed; opened by Page.RunModal: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalKeyVar(Observer, true);
        Observer.Expect('l1', 'NR r=XPK|0|| x=XPK|20000||TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=XPK|0||PAGE x=XPK|0||');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000||PAGE x=XPK|0||');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000||PAGE|2027-01-02 x=XPK|30000||PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000||ONE XPK|20000||TWO XPK|30000||PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Plain_0Rows_LineOnly_xRecLinkOnly()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllPlain(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|0|XPK|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|50000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Plain_0Rows_LineAndComment_xRecLinkOnly()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number and Comment typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllPlain(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|0|XPK|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Plain_Last_LineOnly_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllPlain(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|20000|XPK|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Plain_Last_LineAndComment_xRecCursorRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllPlain(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|20000|XPK|TWO');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Plain_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part without triggers (no DelayedInsert); the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllPlain(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|0|XPK|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=|60000|XPK| x=|50000|XPK|');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', '|50000|XPK| |60000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Delayed_0Rows_LineOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllDelayed(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|0|XPK|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|50000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Delayed_0Rows_LineAndComment_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number and Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllDelayed(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=|50000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Delayed_Last_LineOnly_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllDelayed(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|20000|XPK|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Delayed_Last_LineAndComment_xRecCursorRow()
    // CLAIM: a part with DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllDelayed(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=|50000|XPK|PAGE x=|20000|XPK|TWO');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Delayed_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllDelayed(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK| x=|0|XPK|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=|60000|XPK| x=|50000|XPK|');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', '|50000|XPK| |60000|XPK|');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Split_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplit(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|20000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Split_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplit(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|20000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=|20000|XPK|PAGE|2027-01-02 x=|20000|XPK|PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Split_Last_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplit(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|30000|XPK|PAGE x=|20000|XPK|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Split_Last_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (TWO). In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplit(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|30000|XPK|PAGE x=|20000|XPK|TWO');
        Observer.Expect('l4', '#date');
        Observer.Expect('l5', 'MB,M,MA r=|30000|XPK|PAGE|2027-01-02 x=|30000|XPK|PAGE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Split_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with AutoSplitKey = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplit(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|20000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'IB,I,IA r=|30000|XPK|NEXT x=|20000|XPK|PAGE');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE |30000|XPK|NEXT');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_SplitDelayed_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplitDelayed(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|20000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_SplitDelayed_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplitDelayed(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=|20000|XPK|PAGE|2027-01-02 x=|0|XPK|');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_SplitDelayed_Last_CommentOnly_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplitDelayed(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|30000|XPK|PAGE x=|20000|XPK|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_SplitDelayed_Last_CommentAndDate_xRecCursorRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is the row the part stood on before New() (TWO).
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplitDelayed(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#date');
        Observer.Expect('l4', 'IB,I,IA r=|30000|XPK|PAGE|2027-01-02 x=|20000|XPK|TWO');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_SplitDelayed_0Rows_TwoNewRows_xRecLinkOnlyThenFirstNewRow()
    // CLAIM: a part with AutoSplitKey = true and DelayedInsert = true; the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for the first new row, and the first new row for the second.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSplitDelayed(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', 'IB,I,IA r=|20000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'IB,I,IA r=|30000|XPK|NEXT x=|20000|XPK|PAGE');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', '|20000|XPK|PAGE |30000|XPK|NEXT');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Update_0Rows_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllUpdate(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Update_Last_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.Update(true) in OnValidate; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllUpdate(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Save_0Rows_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is not in the primary key, PopulateAllFields = true; no row in the part; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSave(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Save_Last_LineAndComment_xRecNewRowBeforeComment()
    // CLAIM: a part with DelayedInsert = true whose Comment control calls CurrPage.SaveRecord() in OnValidate; the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; the line number and Comment typed: in the insert triggers xRec is the new row before Comment was typed.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllSave(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=|50000|XPK|PAGE x=|50000|XPK|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |50000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Var_0Rows_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllVar(Observer, false, false, false, false, false);
        Observer.Expect('l1', 'NR r=|0|XPK| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=|0|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', 'IB,I,IA r=|10000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|10000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Var_0Rows_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllVar(Observer, false, false, false, true, false);
        Observer.Expect('l1', 'NR r=|0|XPK| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=|0|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', 'IB,I,IA r=|10000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=|10000|XPK|PAGE|2027-01-02 x=|10000|XPK|PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', '|10000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Var_Last_CommentOnly_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment typed: in the insert triggers xRec is a record with only the link field filled.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllVar(Observer, true, true, false, false, false);
        Observer.Expect('l1', 'NR r=|0|XPK| x=|20000|XPK|TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=|0|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', 'IB,I,IA r=|30000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Var_Last_CommentAndDate_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is not in the primary key, PopulateAllFields = true; New() on the last of 2 rows; Comment and Date typed: in the insert triggers xRec is a record with only the link field filled. In the modify triggers it is the row as inserted.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllVar(Observer, true, true, false, true, false);
        Observer.Expect('l1', 'NR r=|0|XPK| x=|20000|XPK|TWO');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=|0|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', 'IB,I,IA r=|30000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MB,M,MA r=|30000|XPK|PAGE|2027-01-02 x=|30000|XPK|PAGE');
        Observer.Expect('l7', '#date');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', '|10000|XPK|ONE |20000|XPK|TWO |30000|XPK|PAGE|2027-01-02');
        Observer.Verify();
    end;

    [Test]
    procedure PartXRec_AllLink_Var_0Rows_TwoNewRows_xRecLinkOnly()
    // CLAIM: a part with DelayedInsert = true whose controls are page variables and call CurrPage.Update(true) in OnValidate, whose OnInsertRecord sets the line number and calls CurrPage.Update(false); the link field is not in the primary key, PopulateAllFields = true; no row in the part; Comment typed in two new rows after each other: in the insert triggers xRec is a record with only the link field filled for both rows.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunAllVar(Observer, false, false, false, false, true);
        Observer.Expect('l1', 'NR r=|0|XPK| x=|0||');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'IR r=|0|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l4', 'IB,I,IA r=|10000|XPK|PAGE x=|0|XPK|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'NR r=|0|XPK| x=|10000|XPK|PAGE');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', 'IR r=|0|XPK|NEXT x=|0|XPK|');
        Observer.Expect('l9', 'IB,I,IA r=|20000|XPK|NEXT x=|0|XPK|');
        Observer.Expect('l10', '#comment');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', '|10000|XPK|PAGE |20000|XPK|NEXT');
        Observer.Verify();
    end;
}
