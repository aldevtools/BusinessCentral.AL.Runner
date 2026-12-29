// The 4 cells of corpus PR 2919 (codeunit "XA HXS Tests", `ExtSnd_*`) with the values a local BC of the 28 series, minor 5, gave.
codeunit 80032 "XA HXS Snd Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXS Log";
        Observer: Codeunit "Probe Observer";

    local procedure Initialize()
    var
        Info: Record "XA HXS Line";
    begin
        Info.DeleteAll();
        Log.Take();
        ClearLastError();
        Clear(Observer);
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    [TryFunction]
    local procedure TrySet(var P: TestPage "XA HXS ExtSnd"; FieldName: Text; FilterText: Text)
    begin
        if FieldName = 'IsHist' then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    [Test]
    procedure ExtSnd_EqZero()
    // CLAIM: OpenEdit, host ExtSnd (a page extension declares events with IncludeSender, raises them in its OnOpenPage and in the OnValidate of its control; a subscriber calls a procedure of the extension on the sender, which raises a third one), SetFilter with =0 on the Boolean field.
    var
        P: TestPage "XA HXS ExtSnd";
        Ids: Text;
        Guard: Integer;
        Ok: Boolean;
    begin
        Initialize();
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
        Ok := TrySet(P, 'IsHist', '=0');
        Observer.Observe('set1', YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err1');
        Observer.Observe('get1', P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id1', P.IdCtl.Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
        Observer.Finish('open=3:XOpen;XClear;P:0;P:1;P:1;P:2;P:3;|set1=Y:P:1;|get1=&|id1=1:|ids=1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;|');
    end;

    [Test]
    procedure ExtSnd_EqOrder()
    // CLAIM: OpenEdit, host ExtSnd (a page extension declares events with IncludeSender, raises them in its OnOpenPage and in the OnValidate of its control; a subscriber calls a procedure of the extension on the sender, which raises a third one), SetFilter with =Order on the Enum field.
    var
        P: TestPage "XA HXS ExtSnd";
        Ids: Text;
        Guard: Integer;
        Ok: Boolean;
    begin
        Initialize();
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
        Ok := TrySet(P, 'DocType', '=Order');
        Observer.Observe('set1', YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err1');
        Observer.Observe('get1', P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id1', P.IdCtl.Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
        Observer.Finish('open=3:XOpen;XClear;P:0;P:1;P:1;P:2;P:3;|set1=Y:P:1;|get1=&|id1=1:|ids=1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;|');
    end;

    [Test]
    procedure ExtSnd_Validate_EqZero()
    // CLAIM: OpenEdit, host ExtSnd (a page extension declares events with IncludeSender, raises them in its OnOpenPage and in the OnValidate of its control; a subscriber calls a procedure of the extension on the sender, which raises a third one), SetValue on the extension control, then SetFilter with =0 on the Boolean field.
    var
        P: TestPage "XA HXS ExtSnd";
        Ids: Text;
        Guard: Integer;
        Ok: Boolean;
    begin
        Initialize();
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
        P."XB HXS ExtCtl".SetValue('abc');
        Observer.Observe('val', P.IdCtl.Value() + ':' + Log.Take());
        Ok := TrySet(P, 'IsHist', '=0');
        Observer.Observe('set1', YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err1');
        Observer.Observe('get1', P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id1', P.IdCtl.Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
        Observer.Finish('open=3:XOpen;XClear;P:0;P:1;P:1;P:2;P:3;|val=3:XVal;XClear;|set1=Y:P:1;|get1=&|id1=1:|ids=1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;|');
    end;

    [Test]
    procedure ExtSnd_Validate_EqOrder()
    // CLAIM: OpenEdit, host ExtSnd (a page extension declares events with IncludeSender, raises them in its OnOpenPage and in the OnValidate of its control; a subscriber calls a procedure of the extension on the sender, which raises a third one), SetValue on the extension control, then SetFilter with =Order on the Enum field.
    var
        P: TestPage "XA HXS ExtSnd";
        Ids: Text;
        Guard: Integer;
        Ok: Boolean;
    begin
        Initialize();
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
        P."XB HXS ExtCtl".SetValue('abc');
        Observer.Observe('val', P.IdCtl.Value() + ':' + Log.Take());
        Ok := TrySet(P, 'DocType', '=Order');
        Observer.Observe('set1', YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err1');
        Observer.Observe('get1', P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id1', P.IdCtl.Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
        Observer.Finish('open=3:XOpen;XClear;P:0;P:1;P:1;P:2;P:3;|val=3:XVal;XClear;|set1=Y:P:1;|get1=&|id1=1:|ids=1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;|');
    end;
}
