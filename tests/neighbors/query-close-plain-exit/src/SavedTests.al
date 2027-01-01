// A SaveValues report gets the view of a data item back at each start, as every report does (al-vm/src/reports/item_restart.rs).
codeunit 61097 "QPS Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPS Log";
        Narrow: Boolean;

    [Test]
    procedure SavedNew_Earlier_NoPage()
    var
        Rep: Report "QPS Earlier New";
    begin
        Fill();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Check('pre[|Entry No.];1;2;3;4;');
    end;

    [Test]
    [HandlerFunctions('EarlierNewHandler')]
    procedure SavedNew_Earlier_Page()
    var
        Rep: Report "QPS Earlier New";
    begin
        Fill();
        Rep.RunModal();
        Check('pre[|Entry No.];1;2;3;4;');
    end;

    [Test]
    [HandlerFunctions('EarlierKeptHandler')]
    procedure SavedKept_Earlier_NoPage()
    var
        Rep: Report "QPS Earlier Kept";
    begin
        Fill();
        StoreEarlier();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Check('pre[Entry No.: 2..4|Entry No.];2;3;4;');
    end;

    [Test]
    [HandlerFunctions('EarlierKeptHandler')]
    procedure SavedKept_Earlier_Page()
    var
        Rep: Report "QPS Earlier Kept";
    begin
        Fill();
        StoreEarlier();
        Rep.RunModal();
        Check('pre[Entry No.: 2..4|Entry No.];2;3;4;');
    end;

    [Test]
    procedure SavedNew_Nested_NoPage()
    var
        Rep: Report "QPS Nested New";
    begin
        Fill();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Check('pre1[|Entry No.];3;1;pre2[|Entry No.];1;2;3;4;');
    end;

    [Test]
    [HandlerFunctions('NestedNewHandler')]
    procedure SavedNew_Nested_Page()
    var
        Rep: Report "QPS Nested New";
    begin
        Fill();
        Rep.RunModal();
        Check('pre1[|Entry No.];3;1;pre2[|Entry No.];1;2;3;4;');
    end;

    [Test]
    [HandlerFunctions('NestedKeptHandler')]
    procedure SavedKept_Nested_NoPage()
    var
        Rep: Report "QPS Nested Kept";
    begin
        Fill();
        StoreNested();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Check('pre1[Entry No.: 2..4|Entry No.];3;pre2[Entry No.: 2..4|Entry No.];2;3;4;');
    end;

    [Test]
    [HandlerFunctions('NestedKeptHandler')]
    procedure SavedKept_Nested_Page()
    var
        Rep: Report "QPS Nested Kept";
    begin
        Fill();
        StoreNested();
        Rep.RunModal();
        Check('pre1[Entry No.: 2..4|Entry No.];3;pre2[Entry No.: 2..4|Entry No.];2;3;4;');
    end;

    local procedure Fill()
    var
        Row: Record "QPS Row";
        i: Integer;
    begin
        State.Clear();
        Row.DeleteAll();
        for i := 1 to 4 do begin
            Row."Entry No." := i;
            if i mod 2 = 1 then
                Row.Grp := 'X'
            else
                Row.Grp := 'Y';
            Row.Amount := 10 - i;
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Check(Expected: Text)
    begin
        if State.GetTrace() <> Expected then
            Error('trace %1', State.GetTrace());
    end;

    // One run whose handler sets a filter and presses OK: it stores the view.
    local procedure StoreEarlier()
    var
        Rep: Report "QPS Earlier Kept";
    begin
        Narrow := true;
        Rep.RunModal();
        Narrow := false;
        State.Clear();
        Commit();
    end;

    local procedure StoreNested()
    var
        Rep: Report "QPS Nested Kept";
    begin
        Narrow := true;
        Rep.RunModal();
        Narrow := false;
        State.Clear();
        Commit();
    end;

    [RequestPageHandler]
    procedure EarlierNewHandler(var Page: TestRequestPage "QPS Earlier New")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure EarlierKeptHandler(var Page: TestRequestPage "QPS Earlier Kept")
    begin
        if Narrow then
            Page.Later.SetFilter("Entry No.", '2..4');
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NestedNewHandler(var Page: TestRequestPage "QPS Nested New")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NestedKeptHandler(var Page: TestRequestPage "QPS Nested Kept")
    begin
        if Narrow then
            Page.Child.SetFilter("Entry No.", '2..4');
        Page.OK().Invoke();
    end;
}
