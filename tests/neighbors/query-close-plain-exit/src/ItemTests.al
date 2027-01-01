// The view a data item starts with (al-vm/src/reports/item_restart.rs).
codeunit 61094 "QPI Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPE State";

    [Test]
    procedure Item_RangeOnTheNext()
    var
        Rep: Report "QPI Items";
    begin
        Start('item');
        Rep.RunModal();
        Check('VERSION(1) SORTING(Field1)');
    end;

    [Test]
    procedure Init_Key()
    var
        Rep: Report "QPI Items";
    begin
        Start('init');
        Rep.RunModal();
        Check('VERSION(1) SORTING(Field1)');
    end;

    // The filters a procedure sets are lost on main too, without an assumption.
    [Test]
    procedure Caller_Range()
    var
        Rep: Report "QPI Items";
    begin
        Start('');
        Rep.Change(false);
        Rep.RunModal();
        Check('VERSION(1) SORTING(Field1)');
    end;

    [Test]
    procedure Caller_Key()
    var
        Rep: Report "QPI Items";
    begin
        Start('');
        Rep.Change(true);
        Rep.RunModal();
        Check('VERSION(1) SORTING(Field1)');
    end;

    [Test]
    procedure View_ThenRange()
    var
        Row: Record "QPR Row";
        Rep: Report "QPI Items";
    begin
        Start('');
        Row.SetRange(Id, 1);
        Rep.SetTableView(Row);
        Rep.Change(false);
        Rep.RunModal();
        Check('VERSION(1) SORTING(Field1) WHERE(Field1=1(1))');
    end;

    local procedure Start(Form: Text)
    var
        Row: Record "QPR Row";
    begin
        State.Start(Form, '');
        Row.DeleteAll();
        State.AddRow(1);
        State.AddRow(2);
        Commit();
    end;

    local procedure Check(First: Text)
    var
        Expected: Text;
    begin
        Expected := 'first ' + First + ';second VERSION(1) SORTING(Field1);';
        if State.GetTrace() <> Expected then
            Error('trace %1', State.GetTrace());
    end;
}
