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
    procedure Target_TwoTargets()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(TwoTargets);
        Same('t1', A);
    end;

    [Test]
    procedure Target_EmptyThenTarget()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(EmptyThenTarget);
        Same('EmptyThenTarget source', A);
    end;

    [Test]
    procedure Target_SelfClosedThenTarget()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(SelfClosedThenTarget);
        Same('SelfClosedThenTarget source', A);
    end;

    [Test]
    procedure Target_TargetThenEmpty()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(TargetThenEmpty);
        Same('t1', A);
    end;

    [Test]
    procedure Target_AltAfter()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltAfter);
        Same('own', A);
    end;

    [Test]
    procedure Target_AltBefore()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltBefore);
        Same('own', A);
    end;

    [Test]
    procedure Target_AltOnly()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltOnly);
        Same('AltOnly source', A);
    end;

    [Test]
    procedure Target_AltAfterEmpty()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltAfterEmpty);
        Same('AltAfterEmpty source', A);
    end;

    [Test]
    procedure Target_AltBeforeEmpty()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltBeforeEmpty);
        Same('AltBeforeEmpty source', A);
    end;

    [Test]
    procedure Target_AltAfterSelfClosed()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltAfterSelfClosed);
        Same('AltAfterSelfClosed source', A);
    end;

    [Test]
    procedure Target_AltWithSource()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(AltWithSource);
        Same('own', A);
    end;

    [Test]
    procedure SelfClosedFile_SameLanguage()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1030);
        A := R.FieldCaption(AfterSelfClosedFile);
        Same('AfterSelfClosedFile source', A);
    end;

    [Test]
    procedure SelfClosedFile_OtherLanguage()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1053);
        A := R.FieldCaption(AfterSelfClosedFile);
        Same('AfterSelfClosedFile source', A);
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

// The en-US file repeats an id. In a codeunit of its own, so that no refused test before it leaves a mark.
codeunit 52183 "TIB Enu File"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Enum_NoUnit_1033()
    var
        E: Enum "TIB Enum";
    begin
        GlobalLanguage(1033);
        Same('Plain source', Format(E::Plain));
    end;

    [Test]
    procedure Enum_Unit_1033()
    var
        E: Enum "TIB Enum";
    begin
        GlobalLanguage(1033);
        Same('Enu US', Format(E::Enu));
    end;

    [Test]
    procedure Enum_NoUnit_1031()
    var
        E: Enum "TIB Enu Body";
    begin
        GlobalLanguage(1031);
        Same('Plain source', Format(E::Plain));
    end;

    [Test]
    procedure Evaluate_NoUnit_IrregularEnUsFile()
    var
        E: Enum "TIB Enu Body";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        E := E::Enu;
        Ok := Evaluate(E, 'Plain source');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'nonsense');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true0|false0|', A);
    end;

    [Test]
    procedure Evaluate_SecondFile_SourceCaption()
    var
        E: Enum "TIB Choice";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'Choice one');
        Same('true0', Format(Ok, 0, 9) + Format(E.AsInteger()));
    end;

    [Test]
    procedure Evaluate_SecondFile_SkippedUnit()
    var
        E: Enum "TIB Choice";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'Choice one DE');
        Same('false1', Format(Ok, 0, 9) + Format(E.AsInteger()));
    end;

    [Test]
    procedure Evaluate_SecondFile_OrdinalAndName()
    var
        E: Enum "TIB Choice";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '1');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'Ma');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true1|true0|', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;
}
