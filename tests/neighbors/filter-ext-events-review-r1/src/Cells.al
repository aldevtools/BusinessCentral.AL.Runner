// Writes to controls of a page extension between the Invoke and a '=' filter. Observed on a local BC of the 28 series,
// minor 5. open = the calls before the filter (id and log), set = the SetFilter, ids = a walk over the filtered page.

codeunit 80150 "XA HXW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXW Log";
        Pairs: Text;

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

    [Test]
    procedure NoneBeforeKey_Bool()
    begin
        Run('NoneBeforeKey', false, '');
    end;

    [Test]
    procedure NoneBeforeKey_Enum()
    begin
        Run('NoneBeforeKey', true, '');
    end;

    [Test]
    procedure NoneAfterFirst_Bool()
    begin
        Run('NoneAfterFirst', false, '');
    end;

    [Test]
    procedure NoneAfterFirst_Enum()
    begin
        Run('NoneAfterFirst', true, '');
    end;

    [Test]
    procedure NoneBetweenReads_Bool()
    begin
        Run('NoneBetweenReads', false, '');
    end;

    [Test]
    procedure NoneBetweenReads_Enum()
    begin
        Run('NoneBetweenReads', true, '');
    end;

    [Test]
    procedure NoneTwice_Bool()
    begin
        Run('NoneTwice', false, '');
    end;

    [Test]
    procedure NoneTwice_Enum()
    begin
        Run('NoneTwice', true, '');
    end;

    [Test]
    procedure Empty_Bool()
    begin
        Run('Empty', false, '');
    end;

    [Test]
    procedure Empty_Enum()
    begin
        Run('Empty', true, '');
    end;

    [Test]
    procedure Raise_Bool()
    begin
        Run('Raise', false, '');
    end;

    [Test]
    procedure Raise_Enum()
    begin
        Run('Raise', true, '');
    end;

    [Test]
    procedure Move_Bool()
    begin
        Run('Move', false, '');
    end;

    [Test]
    procedure Move_Enum()
    begin
        Run('Move', true, '');
    end;

    [Test]
    procedure Modify_Bool()
    begin
        Run('Modify', false, '');
    end;

    [Test]
    procedure Modify_Enum()
    begin
        Run('Modify', true, '');
    end;

    [Test]
    procedure Range_Bool()
    begin
        Run('Range', false, '');
    end;

    [Test]
    procedure Range_Enum()
    begin
        Run('Range', true, '');
    end;

    [Test]
    procedure RangeAfterFirst_Bool()
    begin
        Run('RangeAfterFirst', false, '');
    end;

    [Test]
    procedure RangeAfterFirst_Enum()
    begin
        Run('RangeAfterFirst', true, '');
    end;

    [Test]
    procedure Update_Bool()
    begin
        Run('Update', false, '');
    end;

    [Test]
    procedure Update_Enum()
    begin
        Run('Update', true, '');
    end;

    [Test]
    procedure BoolTrue_Bool()
    begin
        Run('BoolTrue', false, '');
    end;

    [Test]
    procedure BoolTrue_Enum()
    begin
        Run('BoolTrue', true, '');
    end;

    [Test]
    procedure BoolBack_Bool()
    begin
        Run('BoolBack', false, '');
    end;

    [Test]
    procedure BoolBack_Enum()
    begin
        Run('BoolBack', true, '');
    end;

    [Test]
    procedure BoolBeforeKey_Bool()
    begin
        Run('BoolBeforeKey', false, '');
    end;

    [Test]
    procedure BoolBeforeKey_Enum()
    begin
        Run('BoolBeforeKey', true, '');
    end;
}
