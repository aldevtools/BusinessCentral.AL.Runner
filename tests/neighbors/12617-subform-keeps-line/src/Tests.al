// Trace: R/C host OnAfterGetRecord/OnAfterGetCurrRecord (+ header), r/c part (+ line), A/E action start and end, =n shown line.
// The expected traces of the served shapes are those of corpus PR 3123. The Main_* shapes are not measured: their expected
// trace is what main answers.
codeunit 80840 "NB SL Line Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT SL View Log";

    [Test]
    procedure DescView_Action_KeepsLine()
    var
        Host: TestPage "LT SL View Desc Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.Nop.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=40 RD1 A E RD1 RD1 CD1 r40 r40 r10 r50 r30 r40 r20 r60 r40 r40 r40 c40 =40 |');
    end;

    [Test]
    procedure DescView_DeletedLine()
    var
        Host: TestPage "LT SL View Desc Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.Del.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=40 RD1 A E RD1 r20 r20 r20 c20 RD1 CD1 r20 r20 r10 r50 r30 r20 r60 r20 r20 r20 c20 =20 |');
    end;

    [Test]
    procedure DescView_RenamedOutOfView()
    var
        Host: TestPage "LT SL View Desc Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.ToQuote.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=40 RD1 A E RD1 RD1 CD1 r20 r10 r50 r30 r20 r60 r20 r20 r20 c20 =20 |');
    end;

    [Test]
    procedure DescView_HostMove()
    var
        Host: TestPage "LT SL View Desc Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.GoToKey('D2');
        Shown(Host.Lines."Line No.".Value());
        Host.GoToKey('D1');
        Shown(Host.Lines."Line No.".Value());
        Check('on=40 RD1 CD1 RD2 CD2 r25 r35 r15 r25 r25 r25 c25 =25 | RD1 CD1 r60 r20 r40 r10 r50 r30 r60 r60 r60 c60 =60 |');
    end;

    [Test]
    procedure SubPageView_HostMove()
    var
        Host: TestPage "LT SL View Part Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.GoToKey('D2');
        Shown(Host.Lines."Line No.".Value());
        Host.GoToKey('D1');
        Shown(Host.Lines."Line No.".Value());
        Check('on=40 RD1 CD1 RD2 CD2 r25 r35 r15 r25 r25 r25 c25 =25 | RD1 CD1 r60 r20 r40 r10 r50 r30 r60 r60 r60 c60 =60 |');
    end;

    [Test]
    procedure WhereView_RenamedOutOfView()
    var
        Host: TestPage "LT SL View Where Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.ToQuote.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=30 RD1 A E RD1 RD1 CD1 r40 r50 r60 r40 r20 r10 r40 r40 c40 =40 |');
    end;

    [Test]
    procedure OpenPageFilter_LineFilteredOut()
    var
        Host: TestPage "LT SL View Open2 Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.LeaveGroup.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=20 RD1 A E RD1 RD1 CD1 r30 r50 r60 r30 r10 r30 r30 c30 =30 |');
    end;

    [Test]
    procedure Main_DeleteWithCommit()
    var
        Host: TestPage "LT SL View Where Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.DelCommit.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=30 RD1 A E RD1 RD1 CD1 r10 r20 r40 r50 r60 r10 r10 c10 =10 |');
    end;

    [Test]
    procedure Main_RenameWithCommit()
    var
        Host: TestPage "LT SL View Where Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.QuoteCommit.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=30 RD1 A E RD1 RD1 CD1 r10 r20 r40 r50 r60 r10 r10 c10 =10 |');
    end;

    [Test]
    procedure Main_SetCurrentKeyInOpenPage()
    var
        Host: TestPage "LT SL View SetKey Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.Del.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=10 RD1 A E RD1 RD1 CD1 r30 r50 r40 r20 r60 r30 r30 c30 =30 |');
    end;

    [Test]
    procedure Main_AgrAloneInOtherKey()
    var
        Host: TestPage "LT SL View Agr Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Mark(Host.Lines."Line No.".Value());
        Host.Del.Invoke();
        Shown(Host.Lines."Line No.".Value());
        Check('on=10 RD1 A E RD1 RD1 CD1 r30 r50 r40 r20 r60 r30 =30 |');
    end;

    // Main refuses the Update here, and so does the head.
    [Test]
    procedure Main_UpdateWithAgrAloneInOtherKey()
    var
        Host: TestPage "LT SL View Agr Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Upd.Invoke();
    end;

    local procedure Check(Expected: Text)
    begin
        if Expected <> Log.Get() then
            Error('OBS:%1;END', Log.Get());
    end;

    local procedure Mark(LineNo: Text)
    var
        No: Integer;
    begin
        Evaluate(No, LineNo);
        Log.SetTarget(No);
        Log.Reset();
        Log.Add('on=' + LineNo);
    end;

    local procedure Shown(LineNo: Text)
    begin
        Log.Add('=' + LineNo);
        Log.Add('|');
    end;

    local procedure Initialize()
    var
        Doc: Record "LT SL Doc";
        Line: Record "LT SL View Line";
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        AddLine('D1', 10, 3, 0);
        AddLine('D1', 20, 5, 0);
        AddLine('D1', 30, 1, 0);
        AddLine('D1', 40, 4, 9);
        AddLine('D1', 50, 2, 0);
        AddLine('D1', 60, 7, 0);
        AddLine('D2', 15, 4, 0);
        AddLine('D2', 25, 0, 0);
        AddLine('D2', 35, 2, 0);
        Commit();
        Log.Reset();
    end;

    local procedure AddLine(DocNo: Code[10]; LineNo: Integer; SortNo: Integer; Grp: Integer)
    var
        Line: Record "LT SL View Line";
    begin
        Line."Doc Type" := Line."Doc Type"::Order;
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line."Sort No." := SortNo;
        Line.Grp := Grp;
        Line.Insert();
    end;
}
