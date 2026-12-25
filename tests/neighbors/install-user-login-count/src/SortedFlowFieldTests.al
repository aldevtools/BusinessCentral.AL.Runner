codeunit 50302 "LT NC Sorted Tests"
{
    Subtype = Test;

    local procedure Check(Shape: Code[50]; Expected: Text)
    var
        R: Record "LT NC Result";
    begin
        if not R.Get(Shape) then
            Error('no row');
        if R.Answer <> Expected then
            Error('%1', R.Answer);
    end;

    [Test]
    procedure SortLineFindFirst()
    begin
        Check('SORTLINEFINDFIRST', 'B 0/0/No');
    end;

    [Test]
    procedure SortLineFindLast()
    begin
        Check('SORTLINEFINDLAST', 'A 2/0/No');
    end;

    [Test]
    procedure SortLineFindMinus()
    begin
        Check('SORTLINEFINDMINUS', 'B 0/0/No');
    end;

    [Test]
    procedure SortLineFindPlus()
    begin
        Check('SORTLINEFINDPLUS', 'A 2/0/No');
    end;

    [Test]
    procedure SortLineWalk()
    begin
        Check('SORTLINEWALK', 'BCA');
    end;

    [Test]
    procedure SortLineWalkDown()
    begin
        Check('SORTLINEWALKDOWN', 'ACB');
    end;

    [Test]
    procedure SortLineRecordRef()
    begin
        Check('SORTLINERECORDREF', 'A 2/0/No');
    end;

    [Test]
    procedure SortViewFindLast()
    begin
        Check('SORTVIEWFINDLAST', 'A 2/0/No');
    end;

    [Test]
    procedure SortGlobalFindLast()
    begin
        Check('SORTGLOBALFINDLAST', 'A 0/2/No');
    end;

    [Test]
    procedure SortGlobalWalk()
    begin
        Check('SORTGLOBALWALK', 'BCA');
    end;

    [Test]
    procedure SortNoneFindPlus()
    begin
        Check('SORTNONEFINDPLUS', 'C 0/0/No');
    end;

    [Test]
    procedure SortPeriodFindFirst()
    begin
        Check('SORTPERIODFINDFIRST', 'B 0/0/No');
    end;

    [Test]
    procedure SortPeriodWalk()
    begin
        Check('SORTPERIODWALK', 'BCA');
    end;

    [Test]
    procedure SharedByOwnCalcFields()
    begin
        Check('SHAREDBYOWNCALCFIELDS', 'error: You must choose a company before you can access the "LT NC Line Words" table.');
    end;

    [Test]
    procedure SharedByOwnFieldRef()
    begin
        Check('SHAREDBYOWNFIELDREF', 'error: You must choose a company before you can access the "LT NC Line Words" table.');
    end;

    [Test]
    procedure MidByOwnCalcFields()
    begin
        Check('MIDBYOWNCALCFIELDS', 'error: You must choose a company before you can access the "LT NC Leaf Words" table.');
    end;

    [Test]
    procedure MidByOwnFieldRef()
    begin
        Check('MIDBYOWNFIELDREF', 'error: You must choose a company before you can access the "LT NC Leaf Words" table.');
    end;

    [Test]
    procedure MidWithLeafCalcFields()
    begin
        Check('MIDWITHLEAFCALCFIELDS', 'error: You must choose a company before you can access the "LT NC Mid Words" table.');
    end;

    [Test]
    procedure MidWithLeafFieldRef()
    begin
        Check('MIDWITHLEAFFIELDREF', 'error: You must choose a company before you can access the "LT NC Mid Words" table.');
    end;

    [Test]
    procedure SharedAllCalcFields()
    begin
        Check('SHAREDALLCALCFIELDS', '3');
    end;

    [Test]
    procedure SharedAllFieldRef()
    begin
        Check('SHAREDALLFIELDREF', '3');
    end;

    [Test]
    procedure SharedWithLineCalcFields()
    begin
        Check('SHAREDWITHLINECALCFIELDS', 'the install fails');
    end;

    [Test]
    procedure SharedWithLineFieldRef()
    begin
        Check('SHAREDWITHLINEFIELDREF', 'the install fails');
    end;

    [Test]
    procedure TwoOwnCalcFields()
    begin
        Check('TWOOWNCALCFIELDS', '0');
    end;

    [Test]
    procedure TwoOwnFieldRef()
    begin
        Check('TWOOWNFIELDREF', '0');
    end;
}
