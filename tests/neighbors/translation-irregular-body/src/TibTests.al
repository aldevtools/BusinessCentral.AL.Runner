// Forms in a translation file that a generated file lacks, and the reads beside them.
codeunit 52181 "TIB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatedId_NoTarget()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(NoTarget);
        Same('NoTarget SECOND', A);
    end;

    [Test]
    procedure RepeatedId_SelfClosed()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SelfClosed);
        Same('SelfClosed SECOND', A);
    end;

    [Test]
    procedure RepeatedId_EmptyTg()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(EmptyTg);
        Same('EmptyTg SECOND', A);
    end;

    [Test]
    procedure RepeatedId_TransNo()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(TransNo);
        Same('TransNo SECOND', A);
    end;

    [Test]
    procedure RepeatedId_SecondNone()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SecondNone);
        Same('SecondNone FIRST', A);
    end;

    [Test]
    procedure Markup_EndEl()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(EndEl);
        Same('eA ', A);
    end;

    [Test]
    procedure Markup_StartEl()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(StartEl);
        Same(' sC', A);
    end;

    [Test]
    procedure Markup_OnlyEl()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(OnlyEl);
        Same('OnlyEl source', A);
    end;

    [Test]
    procedure Markup_SelfMid()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SelfMid);
        Same(' mC', A);
    end;

    [Test]
    procedure Markup_SelfEnd()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SelfEnd);
        Same('nA ', A);
    end;

    [Test]
    procedure Markup_TwoEl()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(TwoEl);
        Same('tE', A);
    end;

    [Test]
    procedure Markup_Nested()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Nested);
        Same(' nE', A);
    end;

    [Test]
    procedure Markup_Comment()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Comment);
        Same(' cB', A);
    end;

    [Test]
    procedure Markup_Cdata()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Cdata);
        Same('dA dB dC', A);
    end;

    [Test]
    procedure Markup_Space()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Space);
        Same('pA', A);
    end;

    [Test]
    procedure SecondFile_FirstFile()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(FirstFile);
        Same('FirstFile translated', A);
    end;

    [Test]
    procedure SecondFile_SameLanguage()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SecondFile);
        Same('SecondFile source', A);
    end;

    [Test]
    procedure SecondFile_NoLanguage()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(NoLanguageFile);
        Same('NoLanguageFile source', A);
    end;

    [Test]
    procedure NoFileOfTheLanguage()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1043);
        A := R.FieldCaption(EndEl);
        Same('EndEl source', A);
    end;

    [Test]
    procedure InnerElement_Unit()
    var
        R: Record "TIB Inner Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Marked);
        Same('Marked source', A);
    end;

    [Test]
    procedure InnerElement_OtherUnit()
    var
        R: Record "TIB Inner Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Beside);
        Same('Beside translated', A);
    end;

    [Test]
    procedure RegularFile()
    var
        R: Record "TIB Regular Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Marked);
        Same('Marked translated', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;
}
