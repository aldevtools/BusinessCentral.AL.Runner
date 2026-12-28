// Writes to controls of a page extension between the Invoke and a '=' filter. Observed on a local BC of the 28 series,
// minor 5. pre = the row before the filter (id and log), set = the SetFilter, id = the row after it, ids = a walk over the
// filtered page. MoveOnly reads the row after the validate without a filter: its value is the pre step of Move.

codeunit 80150 "XA HXW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXW Log";
        Pairs: Text;
        Row3Lbl: Label 'pre=3:|set=Y:|get=&|id=1:|ids=1,2,3,4,5,6,:|', Locked = true;
        Row1Lbl: Label 'pre=1:|set=Y:|get=&|id=1:|ids=1,2,3,4,5,6,:|', Locked = true;
        ReadsLbl: Label 'g1=|g2=|pre=3:|set=Y:|get=&|id=1:|ids=1,2,3,4,5,6,:|', Locked = true;
        RaisedLbl: Label 'pre=3:X3;|set=Y:|get=&|id=1:|ids=1,2,3,4,5,6,:|', Locked = true;
        Range3Lbl: Label 'pre=3:|set=Y:|get=&|id=2:|ids=2,3,4,5,:|', Locked = true;
        Range1Lbl: Label 'pre=1:|set=Y:|get=&|id=2:|ids=2,3,4,5,:|', Locked = true;

    local procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Pairs += ObservedName + '=' + ObservedValue + '|';
    end;

    local procedure Finish(Expected: Text)
    begin
        if Pairs <> Expected then
            Error('OBS[%1]', Pairs);
    end;

    local procedure Note(var P: TestPage "XA HXW Host"; StepNo: Text)
    begin
        Observe(StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure Steps(var P: TestPage "XA HXW Host"; Shape: Text)
    begin
        case Shape of
            'NoneBeforeKey':
                begin
                    P.NoneCtl.SetValue('abc');
                    P.GoToKey(3);
                end;
            'NoneAfterFirst':
                begin
                    P.First();
                    P.NoneCtl.SetValue('abc');
                end;
            'NoneBetweenReads':
                begin
                    P.GoToKey(3);
                    Observe('g1', P.Filter.GetFilter(IsHist));
                    P.NoneCtl.SetValue('abc');
                    Observe('g2', P.Filter.GetFilter(IsHist));
                end;
            'NoneTwice':
                begin
                    P.NoneCtl.SetValue('abc');
                    P.GoToKey(3);
                    P.NoneCtl.SetValue('def');
                    P.First();
                end;
            'Empty':
                begin
                    P.GoToKey(3);
                    P.EmptyCtl.SetValue('abc');
                end;
            'Raise':
                begin
                    P.GoToKey(3);
                    P.RaiseCtl.SetValue('abc');
                end;
            'Move':
                begin
                    P.GoToKey(3);
                    P.MoveCtl.SetValue('abc');
                end;
            'Modify':
                begin
                    P.GoToKey(3);
                    P.ModifyCtl.SetValue('abc');
                end;
            'Range':
                begin
                    P.GoToKey(3);
                    P.RangeCtl.SetValue('abc');
                end;
            'RangeAfterFirst':
                begin
                    P.First();
                    P.RangeCtl.SetValue('abc');
                end;
            'Update':
                begin
                    P.GoToKey(3);
                    P.UpdateCtl.SetValue('abc');
                end;
            'Code':
                begin
                    P.GoToKey(3);
                    P.CodeCtl.SetValue('abc');
                end;
            'Integer':
                begin
                    P.GoToKey(3);
                    P.IntCtl.SetValue(5);
                end;
            'Decimal':
                begin
                    P.GoToKey(3);
                    P.DecCtl.SetValue(1.5);
                end;
            'Date':
                begin
                    P.GoToKey(3);
                    P.DateCtl.SetValue(DMY2Date(1, 2, 2026));
                end;
            'Option':
                begin
                    P.GoToKey(3);
                    P.OptCtl.SetValue('Second');
                end;
            'EnumVar':
                begin
                    P.GoToKey(3);
                    P.EnumCtl.SetValue('Order');
                end;
            'Array':
                begin
                    P.GoToKey(3);
                    P.ArrCtl.SetValue('abc');
                end;
            'BoolTrue':
                begin
                    P.GoToKey(3);
                    P.ShowCtl.SetValue(true);
                end;
            'BoolBack':
                begin
                    P.GoToKey(3);
                    P.ShowCtl.SetValue(true);
                    P.ShowCtl.SetValue(false);
                end;
            'BoolBeforeKey':
                begin
                    P.ShowCtl.SetValue(true);
                    P.GoToKey(3);
                end;
        end;
    end;

    [TryFunction]
    local procedure SetOne(var P: TestPage "XA HXW Host"; OnEnum: Boolean)
    begin
        if OnEnum then
            P.Filter.SetFilter(DocType, '=Order')
        else
            P.Filter.SetFilter(IsHist, '=1');
    end;

    local procedure Run(Shape: Text; OnEnum: Boolean; Expected: Text)
    var
        P: TestPage "XA HXW Host";
        Ids: Text;
        Guard: Integer;
    begin
        Log.Take();
        Pairs := '';
        P.OpenEdit();
        P.Fill.Invoke();
        Steps(P, Shape);
        Note(P, 'pre');
        if SetOne(P, OnEnum) then
            Observe('set', 'Y:' + Log.Take())
        else
            Observe('set', 'N:' + GetLastErrorText());
        Observe('get', P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Note(P, 'id');
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observe('ids', Ids + ':' + Log.Take());
        P.Close();
        Finish(Expected);
    end;

    // First in the codeunit: no refused test runs before it.
    [Test]
    procedure MoveOnly()
    var
        P: TestPage "XA HXW Host";
    begin
        Log.Take();
        Pairs := '';
        P.OpenEdit();
        P.Fill.Invoke();
        Steps(P, 'Move');
        Note(P, 'pre');
        P.Close();
        Finish('pre=3:|');
    end;

    [Test]
    procedure NoneBeforeKey_Bool()
    begin
        Run('NoneBeforeKey', false, Row3Lbl);
    end;

    [Test]
    procedure NoneBeforeKey_Enum()
    begin
        Run('NoneBeforeKey', true, Row3Lbl);
    end;

    [Test]
    procedure NoneAfterFirst_Bool()
    begin
        Run('NoneAfterFirst', false, Row1Lbl);
    end;

    [Test]
    procedure NoneAfterFirst_Enum()
    begin
        Run('NoneAfterFirst', true, Row1Lbl);
    end;

    [Test]
    procedure NoneBetweenReads_Bool()
    begin
        Run('NoneBetweenReads', false, ReadsLbl);
    end;

    [Test]
    procedure NoneBetweenReads_Enum()
    begin
        Run('NoneBetweenReads', true, ReadsLbl);
    end;

    [Test]
    procedure NoneTwice_Bool()
    begin
        Run('NoneTwice', false, Row1Lbl);
    end;

    [Test]
    procedure NoneTwice_Enum()
    begin
        Run('NoneTwice', true, Row1Lbl);
    end;

    [Test]
    procedure Empty_Bool()
    begin
        Run('Empty', false, Row3Lbl);
    end;

    [Test]
    procedure Empty_Enum()
    begin
        Run('Empty', true, Row3Lbl);
    end;

    [Test]
    procedure Raise_Bool()
    begin
        Run('Raise', false, RaisedLbl);
    end;

    [Test]
    procedure Raise_Enum()
    begin
        Run('Raise', true, RaisedLbl);
    end;

    [Test]
    procedure Modify_Bool()
    begin
        Run('Modify', false, Row3Lbl);
    end;

    [Test]
    procedure Modify_Enum()
    begin
        Run('Modify', true, Row3Lbl);
    end;

    [Test]
    procedure Range_Bool()
    begin
        Run('Range', false, Range3Lbl);
    end;

    [Test]
    procedure Range_Enum()
    begin
        Run('Range', true, Range3Lbl);
    end;

    [Test]
    procedure RangeAfterFirst_Bool()
    begin
        Run('RangeAfterFirst', false, Range1Lbl);
    end;

    [Test]
    procedure RangeAfterFirst_Enum()
    begin
        Run('RangeAfterFirst', true, Range1Lbl);
    end;

    [Test]
    procedure Update_Bool()
    begin
        Run('Update', false, Row3Lbl);
    end;

    [Test]
    procedure Update_Enum()
    begin
        Run('Update', true, Row3Lbl);
    end;

    [Test]
    procedure BoolTrue_Bool()
    begin
        Run('BoolTrue', false, Row3Lbl);
    end;

    [Test]
    procedure BoolTrue_Enum()
    begin
        Run('BoolTrue', true, Row3Lbl);
    end;

    [Test]
    procedure BoolBack_Bool()
    begin
        Run('BoolBack', false, Row3Lbl);
    end;

    [Test]
    procedure BoolBack_Enum()
    begin
        Run('BoolBack', true, Row3Lbl);
    end;

    [Test]
    procedure BoolBeforeKey_Bool()
    begin
        Run('BoolBeforeKey', false, Row3Lbl);
    end;

    [Test]
    procedure BoolBeforeKey_Enum()
    begin
        Run('BoolBeforeKey', true, Row3Lbl);
    end;

    [Test]
    procedure Code_Bool()
    begin
        Run('Code', false, Row3Lbl);
    end;

    [Test]
    procedure Code_Enum()
    begin
        Run('Code', true, Row3Lbl);
    end;

    [Test]
    procedure Integer_Bool()
    begin
        Run('Integer', false, Row3Lbl);
    end;

    [Test]
    procedure Integer_Enum()
    begin
        Run('Integer', true, Row3Lbl);
    end;

    [Test]
    procedure Decimal_Bool()
    begin
        Run('Decimal', false, Row3Lbl);
    end;

    [Test]
    procedure Decimal_Enum()
    begin
        Run('Decimal', true, Row3Lbl);
    end;

    [Test]
    procedure Date_Bool()
    begin
        Run('Date', false, Row3Lbl);
    end;

    [Test]
    procedure Date_Enum()
    begin
        Run('Date', true, Row3Lbl);
    end;

    [Test]
    procedure Option_Bool()
    begin
        Run('Option', false, Row3Lbl);
    end;

    [Test]
    procedure Option_Enum()
    begin
        Run('Option', true, Row3Lbl);
    end;

    [Test]
    procedure EnumVar_Bool()
    begin
        Run('EnumVar', false, Row3Lbl);
    end;

    [Test]
    procedure EnumVar_Enum()
    begin
        Run('EnumVar', true, Row3Lbl);
    end;

    [Test]
    procedure Array_Bool()
    begin
        Run('Array', false, Row3Lbl);
    end;

    [Test]
    procedure Array_Enum()
    begin
        Run('Array', true, Row3Lbl);
    end;

    // Last: the head refuses them, and a refused test marks every later one of the codeunit.
    [Test]
    procedure Move_Bool()
    begin
        Run('Move', false, Row3Lbl);
    end;

    [Test]
    procedure Move_Enum()
    begin
        Run('Move', true, Row3Lbl);
    end;
}
